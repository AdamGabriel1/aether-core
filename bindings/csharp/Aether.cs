using System;
using System.Runtime.InteropServices;

namespace Aether
{
    public static class Native
    {
        private const string Lib = "aether";

        [DllImport(Lib)] public static extern IntPtr aether_version();
        [DllImport(Lib)] public static extern IntPtr aether_string_new(string utf8);
        [DllImport(Lib)] public static extern IntPtr aether_string_cstr(IntPtr s);
        [DllImport(Lib)] public static extern UIntPtr aether_string_len(IntPtr s);
        [DllImport(Lib)] public static extern IntPtr aether_string_concat(IntPtr a, IntPtr b);
        [DllImport(Lib)] public static extern int aether_string_equals(IntPtr a, IntPtr b);
        [DllImport(Lib)] public static extern void aether_string_free(IntPtr s);

        [DllImport(Lib)] public static extern IntPtr aether_array_new(UIntPtr elemSize);
        [DllImport(Lib)] public static extern UIntPtr aether_array_len(IntPtr arr);
        [DllImport(Lib)] public static extern UIntPtr aether_array_capacity(IntPtr arr);
        [DllImport(Lib)] public static extern IntPtr aether_array_get(IntPtr arr, UIntPtr index);
        [DllImport(Lib)] public static extern int aether_array_push(IntPtr arr, IntPtr elem);
        [DllImport(Lib)] public static extern void aether_array_free(IntPtr arr);

        [DllImport(Lib)] public static extern IntPtr aether_map_new();
        [DllImport(Lib)] public static extern UIntPtr aether_map_len(IntPtr map);
        [DllImport(Lib)] public static extern int aether_map_put(IntPtr map, string key, IntPtr value);
        [DllImport(Lib)] public static extern IntPtr aether_map_get(IntPtr map, string key);
        [DllImport(Lib)] public static extern int aether_map_has(IntPtr map, string key);
        [DllImport(Lib)] public static extern int aether_map_remove(IntPtr map, string key);
        [DllImport(Lib)] public static extern void aether_map_free(IntPtr map);
    }

    public static class Aether
    {
        public static string Version() =>
            Marshal.PtrToStringAnsi(Native.aether_version());
    }

    public sealed class AetherString : IDisposable
    {
        internal IntPtr Ptr { get; private set; }

        public AetherString(string value)
        {
            Ptr = Native.aether_string_new(value);
            if (Ptr == IntPtr.Zero) throw new InvalidOperationException("null string");
        }

        public override string ToString() =>
            Marshal.PtrToStringAnsi(Native.aether_string_cstr(Ptr));

        public int Length => (int)Native.aether_string_len(Ptr);

        public AetherString Concat(AetherString other)
        {
            var p = Native.aether_string_concat(Ptr, other.Ptr);
            if (p == IntPtr.Zero) throw new InvalidOperationException("concat failed");
            return FromPtr(p);
        }

        internal static AetherString FromPtr(IntPtr p)
        {
            var s = (AetherString)Activator.CreateInstance(typeof(AetherString), true);
            typeof(AetherString).GetProperty("Ptr").SetValue(s, p);
            return s;
        }

        public void Dispose()
        {
            if (Ptr != IntPtr.Zero)
            {
                Native.aether_string_free(Ptr);
                Ptr = IntPtr.Zero;
            }
        }
    }

    public sealed class IntArray : IDisposable
    {
        private IntPtr _ptr;

        public IntArray()
        {
            _ptr = Native.aether_array_new((UIntPtr)sizeof(int));
            if (_ptr == IntPtr.Zero) throw new InvalidOperationException();
        }

        public int Length => (int)Native.aether_array_len(_ptr);
        public int Capacity => (int)Native.aether_array_capacity(_ptr);

        public void Push(int value)
        {
            var buf = Marshal.AllocHGlobal(sizeof(int));
            Marshal.WriteInt32(buf, value);
            var status = Native.aether_array_push(_ptr, buf);
            Marshal.FreeHGlobal(buf);
            if (status != 0) throw new InvalidOperationException("push failed");
        }

        public int Get(int index)
        {
            var p = Native.aether_array_get(_ptr, (UIntPtr)index);
            if (p == IntPtr.Zero) throw new IndexOutOfRangeException();
            return Marshal.ReadInt32(p);
        }

        public void Dispose()
        {
            if (_ptr != IntPtr.Zero)
            {
                Native.aether_array_free(_ptr);
                _ptr = IntPtr.Zero;
            }
        }
    }

    public sealed class AetherMap : IDisposable
    {
        private IntPtr _ptr;
        private readonly System.Collections.Generic.Dictionary<string, object> _keep = new();

        public AetherMap()
        {
            _ptr = Native.aether_map_new();
        }

        public int Length => (int)Native.aether_map_len(_ptr);

        public void Put(string key, object value)
        {
            _keep[key] = value;
            Native.aether_map_put(_ptr, key, IntPtr.Zero);
        }

        public object Get(string key) => _keep.TryGetValue(key, out var v) ? v : null;

        public bool Has(string key) => Native.aether_map_has(_ptr, key) != 0;

        public bool Remove(string key)
        {
            var ok = Native.aether_map_remove(_ptr, key) == 0;
            _keep.Remove(key);
            return ok;
        }

        public void Dispose()
        {
            if (_ptr != IntPtr.Zero)
            {
                Native.aether_map_free(_ptr);
                _ptr = IntPtr.Zero;
            }
        }
    }
}
