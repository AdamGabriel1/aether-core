#include "aether.h"
#include <string.h>

struct AetherError {
    AetherStatus status;
    char*        message;
};

const char* aether_status_name(AetherStatus status) {
    switch (status) {
        case AETHER_OK:              return "OK";
        case AETHER_ERR_NULL:        return "NULL";
        case AETHER_ERR_MEMORY:      return "MEMORY";
        case AETHER_ERR_INVALID:     return "INVALID";
        case AETHER_ERR_NOT_FOUND:   return "NOT_FOUND";
        case AETHER_ERR_IO:          return "IO";
        case AETHER_ERR_INTERNAL:    return "INTERNAL";
        case AETHER_ERR_UNSUPPORTED: return "UNSUPPORTED";
        default:                     return "UNKNOWN";
    }
}

AetherError* aether_error_new(AetherStatus status, const char* message) {
    AetherError* err = aether_alloc(sizeof(AetherError));
    if (!err) return NULL;
    err->status = status;
    if (message) {
        size_t len = strlen(message);
        err->message = aether_alloc(len + 1);
        if (err->message) {
            memcpy(err->message, message, len + 1);
        }
    }
    return err;
}

AetherStatus aether_error_status(const AetherError* err) {
    return err ? err->status : AETHER_ERR_NULL;
}

const char* aether_error_message(const AetherError* err) {
    if (!err) return NULL;
    return err->message ? err->message : aether_status_name(err->status);
}

void aether_error_free(AetherError* err) {
    if (!err) return;
    aether_free(err->message);
    aether_free(err);
}
