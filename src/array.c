#include "aether.h"
#include <string.h>

struct AetherArray {
    uint8_t* data;
    size_t   len;
    size_t   capacity;
    size_t   elem_size;
};

#define AETHER_ARRAY_INITIAL_CAPACITY 8

AetherArray* aether_array_new(size_t elem_size) {
    if (elem_size == 0) return NULL;
    AetherArray* arr = aether_alloc(sizeof(AetherArray));
    if (!arr) return NULL;
    arr->elem_size = elem_size;
    arr->len = 0;
    arr->capacity = 0;
    arr->data = NULL;
    return arr;
}

size_t aether_array_len(const AetherArray* arr) {
    return arr ? arr->len : 0;
}

size_t aether_array_capacity(const AetherArray* arr) {
    return arr ? arr->capacity : 0;
}

static int array_grow(AetherArray* arr, size_t needed) {
    if (arr->capacity >= needed) return 1;
    size_t new_cap = arr->capacity == 0
        ? AETHER_ARRAY_INITIAL_CAPACITY
        : arr->capacity;
    while (new_cap < needed) new_cap *= 2;
    uint8_t* new_data = aether_realloc(arr->data, new_cap * arr->elem_size);
    if (!new_data) return 0;
    arr->data = new_data;
    arr->capacity = new_cap;
    return 1;
}

void* aether_array_get(const AetherArray* arr, size_t index) {
    if (!arr || index >= arr->len) return NULL;
    return arr->data + index * arr->elem_size;
}

AetherStatus aether_array_set(AetherArray* arr, size_t index, const void* elem) {
    if (!arr || !elem) return AETHER_ERR_NULL;
    if (index >= arr->len) return AETHER_ERR_INVALID;
    memcpy(arr->data + index * arr->elem_size, elem, arr->elem_size);
    return AETHER_OK;
}

AetherStatus aether_array_push(AetherArray* arr, const void* elem) {
    if (!arr || !elem) return AETHER_ERR_NULL;
    if (!array_grow(arr, arr->len + 1)) return AETHER_ERR_MEMORY;
    memcpy(arr->data + arr->len * arr->elem_size, elem, arr->elem_size);
    arr->len++;
    return AETHER_OK;
}

AetherStatus aether_array_pop(AetherArray* arr, void* out) {
    if (!arr) return AETHER_ERR_NULL;
    if (arr->len == 0) return AETHER_ERR_INVALID;
    arr->len--;
    if (out) {
        memcpy(out, arr->data + arr->len * arr->elem_size, arr->elem_size);
    }
    return AETHER_OK;
}

void aether_array_clear(AetherArray* arr) {
    if (!arr) return;
    arr->len = 0;
}

void aether_array_free(AetherArray* arr) {
    if (!arr) return;
    aether_free(arr->data);
    aether_free(arr);
}
