#include "aether.h"
#include <stdlib.h>
#include <string.h>

void* aether_alloc(size_t size) {
    if (size == 0) return NULL;
    return calloc(1, size);
}

void* aether_realloc(void* ptr, size_t size) {
    if (size == 0) {
        free(ptr);
        return NULL;
    }
    return realloc(ptr, size);
}

void aether_free(void* ptr) {
    free(ptr);
}

void* aether_memdup(const void* src, size_t size) {
    if (!src || size == 0) return NULL;
    void* dst = aether_alloc(size);
    if (!dst) return NULL;
    memcpy(dst, src, size);
    return dst;
}
