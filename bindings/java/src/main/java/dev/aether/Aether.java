package dev.aether;

import com.sun.jna.Library;
import com.sun.jna.Native;
import com.sun.jna.Pointer;

public final class Aether {
    public interface Lib extends Library {
        Lib INSTANCE = Native.load("aether", Lib.class);

        String aether_version();

        Pointer aether_string_new(String utf8);
        String aether_string_cstr(Pointer s);
        long aether_string_len(Pointer s);
        Pointer aether_string_concat(Pointer a, Pointer b);
        int aether_string_equals(Pointer a, Pointer b);
        void aether_string_free(Pointer s);

        Pointer aether_array_new(long elemSize);
        long aether_array_len(Pointer arr);
        long aether_array_capacity(Pointer arr);
        Pointer aether_array_get(Pointer arr, long index);
        int aether_array_push(Pointer arr, Pointer elem);
        void aether_array_free(Pointer arr);

        Pointer aether_map_new();
        long aether_map_len(Pointer map);
        int aether_map_put(Pointer map, String key, Pointer value);
        Pointer aether_map_get(Pointer map, String key);
        int aether_map_has(Pointer map, String key);
        int aether_map_remove(Pointer map, String key);
        void aether_map_free(Pointer map);
    }

    public static String version() {
        return Lib.INSTANCE.aether_version();
    }

    public static final class AetherString implements AutoCloseable {
        private Pointer ptr;

        public AetherString(String value) {
            ptr = Lib.INSTANCE.aether_string_new(value);
            if (ptr == null) throw new IllegalStateException("null string");
        }

        private AetherString(Pointer p) { this.ptr = p; }

        @Override public String toString() {
            return Lib.INSTANCE.aether_string_cstr(ptr);
        }

        public long length() {
            return Lib.INSTANCE.aether_string_len(ptr);
        }

        public AetherString concat(AetherString other) {
            Pointer p = Lib.INSTANCE.aether_string_concat(ptr, other.ptr);
            if (p == null) throw new IllegalStateException("concat failed");
            return new AetherString(p);
        }

        @Override public void close() {
            if (ptr != null) {
                Lib.INSTANCE.aether_string_free(ptr);
                ptr = null;
            }
        }
    }

    public static final class IntArray implements AutoCloseable {
        private Pointer ptr;

        public IntArray() {
            ptr = Lib.INSTANCE.aether_array_new(4);
            if (ptr == null) throw new IllegalStateException();
        }

        public long length() { return Lib.INSTANCE.aether_array_len(ptr); }
        public long capacity() { return Lib.INSTANCE.aether_array_capacity(ptr); }

        public void push(int v) {
            com.sun.jna.Memory m = new com.sun.jna.Memory(4);
            m.setInt(0, v);
            if (Lib.INSTANCE.aether_array_push(ptr, m) != 0)
                throw new IllegalStateException("push failed");
        }

        public int get(long i) {
            Pointer p = Lib.INSTANCE.aether_array_get(ptr, i);
            if (p == null) throw new IndexOutOfBoundsException();
            return p.getInt(0);
        }

        @Override public void close() {
            if (ptr != null) {
                Lib.INSTANCE.aether_array_free(ptr);
                ptr = null;
            }
        }
    }
}
