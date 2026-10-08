# frozen_string_literal: true

require 'fiddle'
require 'fiddle/import'

module Aether
  VERSION = '0.1.0'

  # Localizar libaether
  def self.lib_path
    return ENV['AETHER_LIB'] if ENV['AETHER_LIB']

    candidates = case RUBY_PLATFORM
                 when /darwin/ then ['libaether.dylib']
                 when /mingw|mswin/ then ['aether.dll']
                 else ['libaether.so']
                 end

    here = File.expand_path(File.dirname(__FILE__))
    bases = [here, File.join(here, '..'), File.join(here, '..', '..'), File.join(here, '..', '..', '..')]
    bases.each do |base|
      candidates.each do |name|
        p = File.join(base, 'build', name)
        return p if File.exist?(p)
        p = File.join(base, name)
        return p if File.exist?(p)
      end
    end

    candidates.first
  end

  LIB = Fiddle.dlopen(lib_path)

  def self.func(name, args, ret)
    Fiddle::Function.new(LIB[name], args, ret)
  end

  # Versão
  Version = func('aether_version', [], Fiddle::TYPE_VOIDP)

  # Strings
  StringNew = func('aether_string_new', [Fiddle::TYPE_VOIDP], Fiddle::TYPE_VOIDP)
  StringCstr = func('aether_string_cstr', [Fiddle::TYPE_VOIDP], Fiddle::TYPE_VOIDP)
  StringLen = func('aether_string_len', [Fiddle::TYPE_VOIDP], Fiddle::TYPE_SIZE_T)
  StringConcat = func('aether_string_concat', [Fiddle::TYPE_VOIDP, Fiddle::TYPE_VOIDP], Fiddle::TYPE_VOIDP)
  StringEquals = func('aether_string_equals', [Fiddle::TYPE_VOIDP, Fiddle::TYPE_VOIDP], Fiddle::TYPE_INT)
  StringFree = func('aether_string_free', [Fiddle::TYPE_VOIDP], Fiddle::TYPE_VOID)

  # Arrays
  ArrayNew = func('aether_array_new', [Fiddle::TYPE_SIZE_T], Fiddle::TYPE_VOIDP)
  ArrayLen = func('aether_array_len', [Fiddle::TYPE_VOIDP], Fiddle::TYPE_SIZE_T)
  ArrayCapacity = func('aether_array_capacity', [Fiddle::TYPE_VOIDP], Fiddle::TYPE_SIZE_T)
  ArrayGet = func('aether_array_get', [Fiddle::TYPE_VOIDP, Fiddle::TYPE_SIZE_T], Fiddle::TYPE_VOIDP)
  ArrayPush = func('aether_array_push', [Fiddle::TYPE_VOIDP, Fiddle::TYPE_VOIDP], Fiddle::TYPE_INT)
  ArrayFree = func('aether_array_free', [Fiddle::TYPE_VOIDP], Fiddle::TYPE_VOID)

  # Mapas
  MapNew = func('aether_map_new', [], Fiddle::TYPE_VOIDP)
  MapLen = func('aether_map_len', [Fiddle::TYPE_VOIDP], Fiddle::TYPE_SIZE_T)
  MapPut = func('aether_map_put', [Fiddle::TYPE_VOIDP, Fiddle::TYPE_VOIDP, Fiddle::TYPE_VOIDP], Fiddle::TYPE_INT)
  MapGet = func('aether_map_get', [Fiddle::TYPE_VOIDP, Fiddle::TYPE_VOIDP], Fiddle::TYPE_VOIDP)
  MapHas = func('aether_map_has', [Fiddle::TYPE_VOIDP, Fiddle::TYPE_VOIDP], Fiddle::TYPE_INT)
  MapRemove = func('aether_map_remove', [Fiddle::TYPE_VOIDP, Fiddle::TYPE_VOIDP], Fiddle::TYPE_INT)
  MapFree = func('aether_map_free', [Fiddle::TYPE_VOIDP], Fiddle::TYPE_VOID)

  class Error < StandardError; end

  # ============================================================
  # String
  # ============================================================

  class AetherString
    attr_reader :ptr

    def initialize(value)
      cs = Fiddle::Pointer["#{value}\0"]
      @ptr = Aether::StringNew.call(cs)
      raise Error, 'aether_string_new returned NULL' if @ptr.null?
    end

    def to_s
      p = Aether::StringCstr.call(@ptr)
      p.null? ? '' : p.to_s
    end

    def length
      Aether::StringLen.call(@ptr)
    end

    def +(other)
      other = AetherString.new(other.to_s) unless other.is_a?(AetherString)
      p = Aether::StringConcat.call(@ptr, other.ptr)
      raise Error, 'concat failed' if p.null?
      AetherString.from_ptr(p)
    end

    def ==(other)
      return false unless other.is_a?(AetherString)
      Aether::StringEquals.call(@ptr, other.ptr) != 0
    end

    def self.from_ptr(p)
      obj = allocate
      obj.instance_variable_set(:@ptr, p)
      obj
    end

    def close
      Aether::StringFree.call(@ptr) unless @ptr.null?
      @ptr = Fiddle::NULL
    end

    def inspect
      "#<Aether::AetherString #{to_s.inspect}>"
    end
  end

  # ============================================================
  # IntArray
  # ============================================================

  class IntArray
    ELEM_SIZE = 4 # int32

    def initialize
      @ptr = Aether::ArrayNew.call(ELEM_SIZE)
      raise Error, 'aether_array_new returned NULL' if @ptr.null?
    end

    def length
      Aether::ArrayLen.call(@ptr)
    end

    def capacity
      Aether::ArrayCapacity.call(@ptr)
    end

    def push(value)
      buf = [value].pack('l')
      status = Aether::ArrayPush.call(@ptr, Fiddle::Pointer[buf])
      raise Error, "push failed: #{status}" unless status.zero?
    end

    def get(index)
      p = Aether::ArrayGet.call(@ptr, index)
      return nil if p.null?
      p[0, 4].unpack1('l')
    end

    def close
      Aether::ArrayFree.call(@ptr) unless @ptr.null?
      @ptr = Fiddle::NULL
    end
  end

  # ============================================================
  # Map
  # ============================================================

  class Map
    def initialize
      @ptr = Aether::MapNew.call
      @keep = {}
    end

    def length
      Aether::MapLen.call(@ptr)
    end

    def put(key, value)
      @keep[key] = value
      ck = Fiddle::Pointer["#{key}\0"]
      Aether::MapPut.call(@ptr, ck, Fiddle::NULL)
    end

    def get(key)
      @keep[key]
    end

    def has?(key)
      ck = Fiddle::Pointer["#{key}\0"]
      Aether::MapHas.call(@ptr, ck) != 0
    end

    def remove(key)
      ck = Fiddle::Pointer["#{key}\0"]
      status = Aether::MapRemove.call(@ptr, ck)
      @keep.delete(key)
      status.zero?
    end

    def close
      Aether::MapFree.call(@ptr) unless @ptr.null?
      @ptr = Fiddle::NULL
    end
  end

  def self.version
    Version.call.to_s
  end
end
