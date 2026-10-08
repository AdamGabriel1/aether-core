#include "aether.h"
#include <string.h>

struct AetherString {
    char*  data;
    size_t len;
};

AetherString* aether_string_from_bytes(const uint8_t* data, size_t len) {
    if (!data && len > 0) return NULL;
    AetherString* s = aether_alloc(sizeof(AetherString));
    if (!s) return NULL;
    s->data = aether_alloc(len + 1);
    if (!s->data) {
        aether_free(s);
        return NULL;
    }
    if (len > 0) memcpy(s->data, data, len);
    s->data[len] = '\0';
    s->len = len;
    return s;
}

AetherString* aether_string_new(const char* utf8) {
    if (!utf8) return NULL;
    return aether_string_from_bytes((const uint8_t*)utf8, strlen(utf8));
}

AetherString* aether_string_concat(const AetherString* a, const AetherString* b) {
    if (!a || !b) return NULL;
    size_t total = a->len + b->len;
    AetherString* s = aether_alloc(sizeof(AetherString));
    if (!s) return NULL;
    s->data = aether_alloc(total + 1);
    if (!s->data) {
        aether_free(s);
        return NULL;
    }
    memcpy(s->data, a->data, a->len);
    memcpy(s->data + a->len, b->data, b->len);
    s->data[total] = '\0';
    s->len = total;
    return s;
}

const char* aether_string_cstr(const AetherString* s) {
    return s ? s->data : NULL;
}

size_t aether_string_len(const AetherString* s) {
    return s ? s->len : 0;
}

int aether_string_equals(const AetherString* a, const AetherString* b) {
    if (a == b) return 1;
    if (!a || !b) return 0;
    if (a->len != b->len) return 0;
    return memcmp(a->data, b->data, a->len) == 0;
}

void aether_string_free(AetherString* s) {
    if (!s) return;
    aether_free(s->data);
    aether_free(s);
}
