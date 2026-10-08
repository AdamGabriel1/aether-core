#include "aether.h"
#include <stdlib.h>

struct AetherContext {
    int reserved;
};

AetherContext* aether_context_new(void) {
    AetherContext* ctx = aether_alloc(sizeof(AetherContext));
    return ctx;
}

void aether_context_free(AetherContext* ctx) {
    aether_free(ctx);
}
