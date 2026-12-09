#include "aether.h"
#include <string.h>

typedef struct AetherMapEntry {
    char*                 key;
    void*                 value;
    struct AetherMapEntry* next;
} AetherMapEntry;

struct AetherMap {
    AetherMapEntry** buckets;
    size_t           bucket_count;
    size_t           size;
};

#define AETHER_MAP_INITIAL_BUCKETS 16
#define AETHER_MAP_LOAD_FACTOR_NUM 3
#define AETHER_MAP_LOAD_FACTOR_DEN 4

static uint64_t fnv1a(const char* s) {
    uint64_t h = 1469598103934665603ULL;
    while (*s) {
        h ^= (uint8_t)*s++;
        h *= 1099511628211ULL;
    }
    return h;
}

AetherMap* aether_map_new(void) {
    AetherMap* map = aether_alloc(sizeof(AetherMap));
    if (!map) return NULL;
    map->bucket_count = AETHER_MAP_INITIAL_BUCKETS;
    map->size = 0;
    map->buckets = aether_alloc(sizeof(AetherMapEntry*) * map->bucket_count);
    if (!map->buckets) {
        aether_free(map);
        return NULL;
    }
    return map;
}

size_t aether_map_len(const AetherMap* map) {
    return map ? map->size : 0;
}

static AetherMapEntry* map_find(const AetherMap* map, const char* key) {
    uint64_t h = fnv1a(key);
    size_t idx = h % map->bucket_count;
    AetherMapEntry* e = map->buckets[idx];
    while (e) {
        if (strcmp(e->key, key) == 0) return e;
        e = e->next;
    }
    return NULL;
}

static int map_resize(AetherMap* map, size_t new_count) {
    AetherMapEntry** new_buckets = aether_alloc(sizeof(AetherMapEntry*) * new_count);
    if (!new_buckets) return 0;
    for (size_t i = 0; i < map->bucket_count; i++) {
        AetherMapEntry* e = map->buckets[i];
        while (e) {
            AetherMapEntry* next = e->next;
            size_t idx = fnv1a(e->key) % new_count;
            e->next = new_buckets[idx];
            new_buckets[idx] = e;
            e = next;
        }
    }
    aether_free(map->buckets);
    map->buckets = new_buckets;
    map->bucket_count = new_count;
    return 1;
}

AetherStatus aether_map_put(AetherMap* map, const char* key, void* value) {
    if (!map || !key) return AETHER_ERR_NULL;

    AetherMapEntry* existing = map_find(map, key);
    if (existing) {
        existing->value = value;
        return AETHER_OK;
    }

    if ((map->size + 1) * AETHER_MAP_LOAD_FACTOR_DEN >
        map->bucket_count * AETHER_MAP_LOAD_FACTOR_NUM) {
        if (!map_resize(map, map->bucket_count * 2)) {
            return AETHER_ERR_MEMORY;
        }
    }

    AetherMapEntry* e = aether_alloc(sizeof(AetherMapEntry));
    if (!e) return AETHER_ERR_MEMORY;

    size_t klen = strlen(key);
    e->key = aether_alloc(klen + 1);
    if (!e->key) {
        aether_free(e);
        return AETHER_ERR_MEMORY;
    }
    memcpy(e->key, key, klen + 1);
    e->value = value;

    size_t idx = fnv1a(key) % map->bucket_count;
    e->next = map->buckets[idx];
    map->buckets[idx] = e;
    map->size++;
    return AETHER_OK;
}

void* aether_map_get(const AetherMap* map, const char* key) {
    if (!map || !key) return NULL;
    AetherMapEntry* e = map_find(map, key);
    return e ? e->value : NULL;
}

int aether_map_has(const AetherMap* map, const char* key) {
    if (!map || !key) return 0;
    return map_find(map, key) != NULL;
}

AetherStatus aether_map_remove(AetherMap* map, const char* key) {
    if (!map || !key) return AETHER_ERR_NULL;
    size_t idx = fnv1a(key) % map->bucket_count;
    AetherMapEntry* e = map->buckets[idx];
    AetherMapEntry* prev = NULL;
    while (e) {
        if (strcmp(e->key, key) == 0) {
            if (prev) prev->next = e->next;
            else      map->buckets[idx] = e->next;
            aether_free(e->key);
            aether_free(e);
            map->size--;
            return AETHER_OK;
        }
        prev = e;
        e = e->next;
    }
    return AETHER_ERR_NOT_FOUND;
}

void aether_map_free(AetherMap* map) {
    if (!map) return;
    for (size_t i = 0; i < map->bucket_count; i++) {
        AetherMapEntry* e = map->buckets[i];
        while (e) {
            AetherMapEntry* next = e->next;
            aether_free(e->key);
            aether_free(e);
            e = next;
        }
    }
    aether_free(map->buckets);
    aether_free(map);
}
