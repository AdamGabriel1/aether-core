require_relative 'aether'

def assert(cond, msg = 'assertion failed')
  raise msg unless cond
end

# Versão
assert(Aether.version == '0.1.0', "expected 0.1.0, got #{Aether.version}")

# String
s = Aether::AetherString.new('hello')
assert(s.to_s == 'hello', "expected hello, got #{s}")
assert(s.length == 5)

t = Aether::AetherString.new(' world')
u = s + t
assert(u.to_s == 'hello world', "expected 'hello world', got #{u}")

a = Aether::AetherString.new('abc')
b = Aether::AetherString.new('abc')
c = Aether::AetherString.new('abd')
assert(a == b)
assert(!(a == c))

# IntArray
arr = Aether::IntArray.new
100.times { |i| arr.push(i) }
assert(arr.length == 100, "expected 100, got #{arr.length}")
100.times { |i| assert(arr.get(i) == i, "index #{i}: expected #{i}, got #{arr.get(i)}") }

# Map
m = Aether::Map.new
m.put('one', 1)
m.put('two', 2)
assert(m.length == 2, "expected 2, got #{m.length}")
assert(m.get('one') == 1)
assert(m.has?('one'))
assert(!m.has?('three'))

puts "All Ruby tests passed"
