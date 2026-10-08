local Aether = require("aether")

assert(Aether.version() == "0.1.0", "version: " .. Aether.version())

local s = Aether.string("hello")
assert(tostring(s) == "hello", "tostring")
assert(s:len() == 5, "len: " .. tostring(s:len()))

local t = Aether.string(" world")
local u = Aether.concat(s, t)
assert(tostring(u) == "hello world", "concat")

local arr = Aether.int_array()
for i = 0, 99 do arr:push(i) end
assert(arr:len() == 100, "array len")
for i = 0, 99 do
    assert(arr:get(i) == i, "index " .. i)
end

local m = Aether.map()
m:put("one", 1)
m:put("two", 2)
assert(m:len() == 2, "map len")
assert(m:get("one") == 1, "map get")
assert(m:has("one"))
assert(not m:has("three"))

print("All Lua tests passed")
