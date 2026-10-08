#include "aether.h"
#include <stdio.h>
#include <string.h>

static int g_tests = 0;
static int g_failures = 0;

#define TEST(cond) do { \
    g_tests++; \
    if (!(cond)) { \
        fprintf(stderr, "FAIL %s:%d: %s\n", __FILE__, __LINE__, #cond); \
        g_failures++; \
    } \
} while (0)

#define TEST_EQ_INT(a, b) do { \
    g_tests++; \
    long _a = (long)(a); \
    long _b = (long)(b); \
    if (_a != _b) { \
        fprintf(stderr, "FAIL %s:%d: %s == %s (%ld != %ld)\n", \
                __FILE__, __LINE__, #a, #b, _a, _b); \
        g_failures++; \
    } \
} while (0)

#define TEST_EQ_STR(a, b) do { \
    g_tests++; \
    const char* _a = (a); \
    const char* _b = (b); \
    if (!_a || !_b || strcmp(_a, _b) != 0) { \
        fprintf(stderr, "FAIL %s:%d: %s == %s (\"%s\" != \"%s\")\n", \
                __FILE__, __LINE__, #a, #b, \
                _a ? _a : "(null)", _b ? _b : "(null)"); \
        g_failures++; \
    } \
} while (0)

static void test_memory(void) {
    void* p = aether_alloc(16);
    TEST(p != NULL);
    aether_free(p);

    void* q = aether_alloc(4);
    TEST(q != NULL);
    int* ip = (int*)q;
    TEST_EQ_INT(ip[0], 0); /* calloc deve zerar */

    void* r = aether_realloc(q, 32);
    TEST(r != NULL);
    aether_free(r);

    aether_free(NULL); /* não deve crashar */
    TEST(1);
}

static void test_status(void) {
    TEST_EQ_STR(aether_status_name(AETHER_OK), "OK");
    TEST_EQ_STR(aether_status_name(AETHER_ERR_NULL), "NULL");
    TEST_EQ_STR(aether_status_name(AETHER_ERR_MEMORY), "MEMORY");
    TEST_EQ_STR(aether_status_name(AETHER_ERR_NOT_FOUND), "NOT_FOUND");
}

static void test_error(void) {
    AetherError* err = aether_error_new(AETHER_ERR_INVALID, "bad input");
    TEST(err != NULL);
    TEST_EQ_INT(aether_error_status(err), AETHER_ERR_INVALID);
    TEST_EQ_STR(aether_error_message(err), "bad input");
    aether_error_free(err);

    AetherError* bare = aether_error_new(AETHER_ERR_IO, NULL);
    TEST(bare != NULL);
    TEST_EQ_STR(aether_error_message(bare), "IO");
    aether_error_free(bare);

    TEST_EQ_INT(aether_error_status(NULL), AETHER_ERR_NULL);
    TEST(aether_error_message(NULL) == NULL);
    aether_error_free(NULL);
    TEST(1);
}

static void test_string(void) {
    AetherString* s = aether_string_new("hello");
    TEST(s != NULL);
    TEST_EQ_INT(aether_string_len(s), 5);
    TEST_EQ_STR(aether_string_cstr(s), "hello");

    AetherString* t = aether_string_new(" world");
    AetherString* u = aether_string_concat(s, t);
    TEST_EQ_INT(aether_string_len(u), 11);
    TEST_EQ_STR(aether_string_cstr(u), "hello world");

    AetherString* v = aether_string_new("hello world");
    TEST(aether_string_equals(u, v));
    TEST(!aether_string_equals(s, t));

    AetherString* empty = aether_string_new("");
    TEST(empty != NULL);
    TEST_EQ_INT(aether_string_len(empty), 0);
    TEST_EQ_STR(aether_string_cstr(empty), "");

    AetherString* bytes = aether_string_from_bytes((const uint8_t*)"abc", 3);
    TEST_EQ_INT(aether_string_len(bytes), 3);
    TEST_EQ_STR(aether_string_cstr(bytes), "abc");

    aether_string_free(s);
    aether_string_free(t);
    aether_string_free(u);
    aether_string_free(v);
    aether_string_free(empty);
    aether_string_free(bytes);
}

static void test_array(void) {
    AetherArray* arr = aether_array_new(sizeof(int));
    TEST(arr != NULL);
    TEST_EQ_INT(aether_array_len(arr), 0);

    for (int i = 0; i < 100; i++) {
        TEST_EQ_INT(aether_array_push(arr, &i), AETHER_OK);
    }
    TEST_EQ_INT(aether_array_len(arr), 100);
    TEST(aether_array_capacity(arr) >= 100);

    for (int i = 0; i < 100; i++) {
        int* p = (int*)aether_array_get(arr, (size_t)i);
        TEST(p != NULL);
        TEST_EQ_INT(*p, i);
    }

    int newval = 999;
    TEST_EQ_INT(aether_array_set(arr, 50, &newval), AETHER_OK);
    int* p50 = (int*)aether_array_get(arr, 50);
    TEST_EQ_INT(*p50, 999);

    /* índice inválido */
    TEST(aether_array_get(arr, 1000) == NULL);
    TEST_EQ_INT(aether_array_set(arr, 1000, &newval), AETHER_ERR_INVALID);

    int out = 0;
    TEST_EQ_INT(aether_array_pop(arr, &out), AETHER_OK);
    TEST_EQ_INT(out, 99);
    TEST_EQ_INT(aether_array_len(arr), 99);

    aether_array_clear(arr);
    TEST_EQ_INT(aether_array_len(arr), 0);

    aether_array_free(arr);
}

static void test_map(void) {
    AetherMap* map = aether_map_new();
    TEST(map != NULL);
    TEST_EQ_INT(aether_map_len(map), 0);

    int a = 1, b = 2, c = 3;

    TEST_EQ_INT(aether_map_put(map, "one", &a), AETHER_OK);
    TEST_EQ_INT(aether_map_put(map, "two", &b), AETHER_OK);
    TEST_EQ_INT(aether_map_put(map, "three", &c), AETHER_OK);
    TEST_EQ_INT(aether_map_len(map), 3);

    TEST(aether_map_get(map, "one") == &a);
    TEST(aether_map_get(map, "two") == &b);
    TEST(aether_map_get(map, "three") == &c);
    TEST(aether_map_get(map, "four") == NULL);
    TEST(aether_map_has(map, "one"));
    TEST(!aether_map_has(map, "four"));

    /* sobrescrever */
    int d = 42;
    TEST_EQ_INT(aether_map_put(map, "one", &d), AETHER_OK);
    TEST_EQ_INT(aether_map_len(map), 3);
    TEST(aether_map_get(map, "one") == &d);

    /* remover */
    TEST_EQ_INT(aether_map_remove(map, "two"), AETHER_OK);
    TEST_EQ_INT(aether_map_len(map), 2);
    TEST(!aether_map_has(map, "two"));
    TEST_EQ_INT(aether_map_remove(map, "two"), AETHER_ERR_NOT_FOUND);

    /* stress: muitas chaves para forçar resize */
    AetherMap* big = aether_map_new();
    char key[32];
    for (int i = 0; i < 1000; i++) {
        snprintf(key, sizeof(key), "key_%d", i);
        TEST_EQ_INT(aether_map_put(big, key, (void*)(intptr_t)(i + 1)), AETHER_OK);
    }
    TEST_EQ_INT(aether_map_len(big), 1000);
    for (int i = 0; i < 1000; i++) {
        snprintf(key, sizeof(key), "key_%d", i);
        void* v = aether_map_get(big, key);
        TEST_EQ_INT((int)(intptr_t)v, i + 1);
    }
    aether_map_free(big);

    aether_map_free(map);
}

static void test_context(void) {
    AetherContext* ctx = aether_context_new();
    TEST(ctx != NULL);
    aether_context_free(ctx);
}

static void test_version(void) {
    TEST_EQ_STR(aether_version(), AETHER_VERSION_STRING);
    TEST_EQ_STR(aether_version(), "0.1.0");
}

int main(void) {
    test_memory();
    test_status();
    test_error();
    test_string();
    test_array();
    test_map();
    test_context();
    test_version();

    printf("\n%d tests, %d failures\n", g_tests, g_failures);
    return g_failures == 0 ? 0 : 1;
}
