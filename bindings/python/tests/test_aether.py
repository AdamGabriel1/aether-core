import unittest
import sys
import os

sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))

from aether import version, AetherError, AetherString, AetherArray, AetherMap
import ctypes


class TestVersion(unittest.TestCase):
    def test_version(self):
        self.assertEqual(version(), "0.1.0")


class TestString(unittest.TestCase):
    def test_basic(self):
        s = AetherString("hello")
        self.assertEqual(str(s), "hello")
        self.assertEqual(len(s), 5)

    def test_concat(self):
        a = AetherString("hello")
        b = AetherString(" world")
        c = a + b
        self.assertEqual(str(c), "hello world")
        self.assertEqual(len(c), 11)

    def test_equals(self):
        a = AetherString("abc")
        b = AetherString("abc")
        c = AetherString("abd")
        self.assertEqual(a, b)
        self.assertNotEqual(a, c)

    def test_bytes(self):
        s = AetherString(b"abc")
        self.assertEqual(str(s), "abc")


class TestArray(unittest.TestCase):
    def test_basic(self):
        arr = AetherArray(ctypes.c_int)
        self.assertEqual(len(arr), 0)
        for i in range(100):
            arr.push(i)
        self.assertEqual(len(arr), 100)
        self.assertGreaterEqual(arr.capacity(), 100)
        for i in range(100):
            self.assertEqual(arr.get(i), i)

    def test_set(self):
        arr = AetherArray(ctypes.c_int)
        arr.push(1)
        arr.push(2)
        arr.set(0, 999)
        self.assertEqual(arr.get(0), 999)

    def test_pop(self):
        arr = AetherArray(ctypes.c_int)
        arr.push(42)
        self.assertEqual(arr.pop(), 42)
        with self.assertRaises(IndexError):
            arr.pop()

    def test_clear(self):
        arr = AetherArray(ctypes.c_int)
        for i in range(10):
            arr.push(i)
        arr.clear()
        self.assertEqual(len(arr), 0)


class TestMap(unittest.TestCase):
    def test_basic(self):
        m = AetherMap()
        m.put("one", 1)
        m.put("two", 2)
        self.assertEqual(len(m), 2)
        self.assertEqual(m.get("one"), 1)
        self.assertTrue(m.has("one"))
        self.assertFalse(m.has("three"))

    def test_remove(self):
        m = AetherMap()
        m.put("a", 1)
        m.remove("a")
        self.assertFalse(m.has("a"))
        with self.assertRaises(KeyError):
            m.remove("a")


if __name__ == "__main__":
    unittest.main()
