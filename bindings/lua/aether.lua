-- Bindings Lua (LuaJIT FFI) para libaether.

local ffi = require("ffi")

ffi.cdef[[
    const char* aether_version(void);

    typedef struct AetherString AetherString;
    AetherString* aether_string_new(const char* utf8);
    AetherString* aether_string_concat(const AetherString* a, const AetherString* b);
    const char*   aether_string_cstr(const AetherString* s);
    size_t        aether_string_len(const AetherString* s);
    int           aether_string_equals(const AetherString* a, const AetherString* b);
    void          aether_string_free(AetherString* s);

    typedef struct AetherArray AetherArray;
    AetherArray* aether_array_new(size_t elem_size);
    size_t       aether_array_len(const AetherArray* arr);
    size_t       aether_array_capacity(const AetherArray* arr);
    void*        aether_array_get(const AetherArray* arr, size_t index);
    int          aether_array_push(AetherArray* arr, const void* elem);
    void         aether_array_free(AetherArray* arr);

    typedef struct AetherMap AetherMap;
    AetherMap* aether_map_new(void);
    size_t     aether_map_len(const AetherMap* map);
    int        aether_map_put(AetherMap* map, const char* key, void* value);
    void*      aether_map_get(const AetherMap* map, const char* key);
    int        aether_map_has(const AetherMap* map, const char* key);
    int        aether_map_remove(AetherMap* map, const char* key);
    void       aether_map_free(AetherMap* map);
]]

local function find_lib()
    if os.getenv("AETHER_LIB") then return os.getenv("AETHER_LIB") end
    local candidates = {
        "./build/libaether.so", "../../build/libaether.so", "../../../build/libaether.so",
        "./build/libaether.dylib", "../../build/libaether.dylib", "../../../build/libaether.dylib",
        "./build/aether.dll", "../../build/aether.dll", "../../../build/aether.dll",
    }
    for _, p in ipairs(candidates) do
        local f = io.open(p, "r")
        if f then f:close() return p end
    end
    return "libaether.so"
end

local lib = ffi.load(find_lib())

local Aether = {}

function Aether.version()
    return ffi.string(lib.aether_version())
end

-- String
local String_mt = {}
String_mt.__index = String_mt

function String_mt.__tostring(self)
    return ffi.string(lib.aether_string_cstr(self.ptr))
end

function String_mt:len()
    return tonumber(lib.aether_string_len(self.ptr))
end

function String_mt.__eq(a, b)
    return lib.aether_string_equals(a.ptr, b.ptr) ~= 0
end

function String_mt.__gc(self)
    if self.ptr ~= nil then
        lib.aether_string_free(self.ptr)
        self.ptr = nil
    end
end

function Aether.string(value)
    local ptr = lib.aether_string_new(value)
    if ptr == nil then error("aether_string_new returned NULL") end
    return setmetatable({ ptr = ptr }, String_mt)
end

function Aether.concat(a, b)
    local ptr = lib.aether_string_concat(a.ptr, b.ptr)
    if ptr == nil then error("aether_string_concat returned NULL") end
    return setmetatable({ ptr = ptr }, String_mt)
end

-- IntArray (int32)
local IntArray_mt = {}
IntArray_mt.__index = IntArray_mt

function IntArray_mt:len()
    return tonumber(lib.aether_array_len(self.ptr))
end

function IntArray_mt.__gc(self)
    if self.ptr ~= nil then
        lib.aether_array_free(self.ptr)
        self.ptr = nil
    end
end

function Aether.int_array()
    local ptr = lib.aether_array_new(4)
    if ptr == nil then error("aether_array_new returned NULL") end
    return setmetatable({ ptr = ptr }, IntArray_mt)
end

function IntArray_mt:push(v)
    local buf = ffi.new("int32_t[1]", v)
    local status = lib.aether_array_push(self.ptr, buf)
    if status ~= 0 then error("push failed") end
end

function IntArray_mt:get(i)
    local p = lib.aether_array_get(self.ptr, i)
    if p == nil then return nil end
    return ffi.cast("int32_t*", p)[0]
end

-- Map
local Map_mt = {}
Map_mt.__index = Map_mt

function Map_mt:len()
    return tonumber(lib.aether_map_len(self.ptr))
end

function Map_mt.__gc(self)
    if self.ptr ~= nil then
        lib.aether_map_free(self.ptr)
        self.ptr = nil
    end
end

function Aether.map()
    local ptr = lib.aether_map_new()
    if ptr == nil then error("aether_map_new returned NULL") end
    return setmetatable({ ptr = ptr, keep = {} }, Map_mt)
end

function Map_mt:put(key, value)
    self.keep[key] = value
    lib.aether_map_put(self.ptr, key, nil)
end

function Map_mt:get(key)
    return self.keep[key]
end

function Map_mt:has(key)
    return lib.aether_map_has(self.ptr, key) ~= 0
end

function Map_mt:remove(key)
    local status = lib.aether_map_remove(self.ptr, key)
    self.keep[key] = nil
    return status == 0
end

return Aether
