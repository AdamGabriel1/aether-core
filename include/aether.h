#ifndef AETHER_H
#define AETHER_H

#include <stddef.h>
#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

/* ============================================================
 * Export visibility
 * ============================================================ */

#if defined(_WIN32) || defined(__CYGWIN__)
  #ifdef AETHER_BUILD_SHARED
    #define AETHER_API __declspec(dllexport)
  #else
    #define AETHER_API __declspec(dllimport)
  #endif
#else
  #if defined(__GNUC__) && __GNUC__ >= 4
    #define AETHER_API __attribute__((visibility("default")))
  #else
    #define AETHER_API
  #endif
#endif

/* ============================================================
 * Versão
 * ============================================================ */

#define AETHER_VERSION_MAJOR 0
#define AETHER_VERSION_MINOR 1
#define AETHER_VERSION_PATCH 0
#define AETHER_VERSION_STRING "0.1.0"

/* ============================================================
 * Tipos opacos
 * ============================================================ */

typedef struct AetherContext AetherContext;
typedef struct AetherString  AetherString;
typedef struct AetherArray   AetherArray;
typedef struct AetherMap     AetherMap;
typedef struct AetherError   AetherError;

/* ============================================================
 * Status
 * ============================================================ */

typedef enum {
    AETHER_OK              = 0,
    AETHER_ERR_NULL        = 1,
    AETHER_ERR_MEMORY      = 2,
    AETHER_ERR_INVALID     = 3,
    AETHER_ERR_NOT_FOUND   = 4,
    AETHER_ERR_IO          = 5,
    AETHER_ERR_INTERNAL    = 6,
    AETHER_ERR_UNSUPPORTED = 7
} AetherStatus;

AETHER_API const char* aether_status_name(AetherStatus status);

/* ============================================================
 * Memória
 * ============================================================ */

AETHER_API void* aether_alloc(size_t size);
AETHER_API void* aether_realloc(void* ptr, size_t size);
AETHER_API void  aether_free(void* ptr);
AETHER_API void* aether_memdup(const void* src, size_t size);

/* ============================================================
 * Contexto
 * ============================================================ */

AETHER_API AetherContext* aether_context_new(void);
AETHER_API void           aether_context_free(AetherContext* ctx);

/* ============================================================
 * Erros
 * ============================================================ */

AETHER_API AetherError* aether_error_new(AetherStatus status, const char* message);
AETHER_API AetherStatus aether_error_status(const AetherError* err);
AETHER_API const char*  aether_error_message(const AetherError* err);
AETHER_API void         aether_error_free(AetherError* err);

/* ============================================================
 * Strings (UTF-8, null-terminated, length-aware)
 * ============================================================ */

AETHER_API AetherString* aether_string_new(const char* utf8);
AETHER_API AetherString* aether_string_from_bytes(const uint8_t* data, size_t len);
AETHER_API AetherString* aether_string_concat(const AetherString* a, const AetherString* b);
AETHER_API const char*   aether_string_cstr(const AetherString* s);
AETHER_API size_t        aether_string_len(const AetherString* s);
AETHER_API int           aether_string_equals(const AetherString* a, const AetherString* b);
AETHER_API void          aether_string_free(AetherString* s);

/* ============================================================
 * Arrays (dinâmicos, homogêneos por elem_size)
 * ============================================================ */

AETHER_API AetherArray* aether_array_new(size_t elem_size);
AETHER_API size_t       aether_array_len(const AetherArray* arr);
AETHER_API size_t       aether_array_capacity(const AetherArray* arr);
AETHER_API void*        aether_array_get(const AetherArray* arr, size_t index);
AETHER_API AetherStatus aether_array_set(AetherArray* arr, size_t index, const void* elem);
AETHER_API AetherStatus aether_array_push(AetherArray* arr, const void* elem);
AETHER_API AetherStatus aether_array_pop(AetherArray* arr, void* out);
AETHER_API void         aether_array_clear(AetherArray* arr);
AETHER_API void         aether_array_free(AetherArray* arr);

/* ============================================================
 * Mapas (string -> void*)
 * ============================================================ */

AETHER_API AetherMap*   aether_map_new(void);
AETHER_API size_t       aether_map_len(const AetherMap* map);
AETHER_API AetherStatus aether_map_put(AetherMap* map, const char* key, void* value);
AETHER_API void*        aether_map_get(const AetherMap* map, const char* key);
AETHER_API int          aether_map_has(const AetherMap* map, const char* key);
AETHER_API AetherStatus aether_map_remove(AetherMap* map, const char* key);
AETHER_API void         aether_map_free(AetherMap* map);

/* ============================================================
 * Versão
 * ============================================================ */

AETHER_API const char* aether_version(void);

#ifdef __cplusplus
}
#endif

#endif /* AETHER_H */
