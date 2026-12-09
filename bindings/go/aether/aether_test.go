package aether

import "testing"

func TestVersion(t *testing.T) {
	if v := Version(); v != "0.1.0" {
		t.Fatalf("expected 0.1.0, got %s", v)
	}
}

func TestString(t *testing.T) {
	s, err := NewString("hello")
	if err != nil {
		t.Fatal(err)
	}
	if s.CStr() != "hello" {
		t.Fatalf("expected hello, got %s", s.CStr())
	}
	if s.Len() != 5 {
		t.Fatalf("expected 5, got %d", s.Len())
	}

	tt, _ := NewString(" world")
	u, _ := s.Concat(tt)
	if u.CStr() != "hello world" {
		t.Fatalf("expected 'hello world', got %s", u.CStr())
	}
}

func TestIntArray(t *testing.T) {
	arr, err := NewIntArray()
	if err != nil {
		t.Fatal(err)
	}
	for i := int32(0); i < 100; i++ {
		if err := arr.Push(i); err != nil {
			t.Fatal(err)
		}
	}
	if arr.Len() != 100 {
		t.Fatalf("expected 100, got %d", arr.Len())
	}
	for i := int32(0); i < 100; i++ {
		v, _ := arr.Get(int(i))
		if v != i {
			t.Fatalf("index %d: expected %d, got %d", i, i, v)
		}
	}
}

func TestMap(t *testing.T) {
	m, err := NewMap()
	if err != nil {
		t.Fatal(err)
	}
	m.Put("one", 1)
	m.Put("two", 2)
	if m.Len() != 2 {
		t.Fatalf("expected 2, got %d", m.Len())
	}
	if !m.Has("one") {
		t.Fatal("expected has one")
	}
}
