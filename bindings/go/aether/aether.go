// Package aether provides Go bindings for libaether.
package aether

/*
#cgo CFLAGS: -I${SRCDIR}/../../../include
#cgo LDFLAGS: -L${SRCDIR}/../../../build -laether
#cgo linux LDFLAGS: -Wl,-rpath,${SRCDIR}/../../../build
#cgo darwin LDFLAGS: -Wl,-rpath,${SRCDIR}/../../../build

#include <stdlib.h>
#include "aether.h"
*/
import "C"

import (
	"errors"
	"runtime"
	"unsafe"
)

// Version retorna a versão da biblioteca.
func Version() string {
	return C.GoString(C.aether_version())
}

// ============================================================
// String
// ============================================================

type String struct {
	ptr *C.AetherString
}

func NewString(s string) (*String, error) {
	cs := C.CString(s)
	defer C.free(unsafe.Pointer(cs))
	ptr := C.aether_string_new(cs)
	if ptr == nil {
		return nil, errors.New("aether_string_new returned NULL")
	}
	obj := &String{ptr: ptr}
	runtime.SetFinalizer(obj, (*String).Free)
	return obj, nil
}

func (s *String) CStr() string {
	if s.ptr == nil {
		return ""
	}
	return C.GoString(C.aether_string_cstr(s.ptr))
}

func (s *String) Len() int {
	if s.ptr == nil {
		return 0
	}
	return int(C.aether_string_len(s.ptr))
}

func (s *String) Concat(other *String) (*String, error) {
	ptr := C.aether_string_concat(s.ptr, other.ptr)
	if ptr == nil {
		return nil, errors.New("aether_string_concat returned NULL")
	}
	obj := &String{ptr: ptr}
	runtime.SetFinalizer(obj, (*String).Free)
	return obj, nil
}

func (s *String) Equals(other *String) bool {
	return C.aether_string_equals(s.ptr, other.ptr) != 0
}

func (s *String) Free() {
	if s.ptr != nil {
		C.aether_string_free(s.ptr)
		s.ptr = nil
	}
}

// ============================================================
// Array (usando int32 como exemplo)
// ============================================================

type IntArray struct {
	ptr *C.AetherArray
}

func NewIntArray() (*IntArray, error) {
	ptr := C.aether_array_new(C.size_t(unsafe.Sizeof(C.int32_t(0))))
	if ptr == nil {
		return nil, errors.New("aether_array_new returned NULL")
	}
	obj := &IntArray{ptr: ptr}
	runtime.SetFinalizer(obj, (*IntArray).Free)
	return obj, nil
}

func (a *IntArray) Len() int {
	if a.ptr == nil {
		return 0
	}
	return int(C.aether_array_len(a.ptr))
}

func (a *IntArray) Capacity() int {
	if a.ptr == nil {
		return 0
	}
	return int(C.aether_array_capacity(a.ptr))
}

func (a *IntArray) Push(v int32) error {
	cv := C.int32_t(v)
	status := C.aether_array_push(a.ptr, unsafe.Pointer(&cv))
	if status != C.AETHER_OK {
		return errors.New("aether_array_push failed")
	}
	return nil
}

func (a *IntArray) Get(i int) (int32, error) {
	ptr := C.aether_array_get(a.ptr, C.size_t(i))
	if ptr == nil {
		return 0, errors.New("index out of range")
	}
	return int32(*(*C.int32_t)(ptr)), nil
}

func (a *IntArray) Set(i int, v int32) error {
	cv := C.int32_t(v)
	status := C.aether_array_set(a.ptr, C.size_t(i), unsafe.Pointer(&cv))
	if status != C.AETHER_OK {
		return errors.New("aether_array_set failed")
	}
	return nil
}

func (a *IntArray) Pop() (int32, error) {
	var out C.int32_t
	status := C.aether_array_pop(a.ptr, unsafe.Pointer(&out))
	if status != C.AETHER_OK {
		return 0, errors.New("pop from empty array")
	}
	return int32(out), nil
}

func (a *IntArray) Clear() {
	C.aether_array_clear(a.ptr)
}

func (a *IntArray) Free() {
	if a.ptr != nil {
		C.aether_array_free(a.ptr)
		a.ptr = nil
	}
}

// ============================================================
// Map
// ============================================================

type Map struct {
	ptr       *C.AetherMap
	keepAlive map[string]interface{}
}

func NewMap() (*Map, error) {
	ptr := C.aether_map_new()
	if ptr == nil {
		return nil, errors.New("aether_map_new returned NULL")
	}
	obj := &Map{ptr: ptr, keepAlive: map[string]interface{}{}}
	runtime.SetFinalizer(obj, (*Map).Free)
	return obj, nil
}

func (m *Map) Len() int {
	if m.ptr == nil {
		return 0
	}
	return int(C.aether_map_len(m.ptr))
}

func (m *Map) Put(key string, value interface{}) error {
	m.keepAlive[key] = value
	ck := C.CString(key)
	defer C.free(unsafe.Pointer(ck))
	status := C.aether_map_put(m.ptr, ck, nil)
	if status != C.AETHER_OK {
		return errors.New("aether_map_put failed")
	}
	return nil
}

func (m *Map) Get(key string) (interface{}, bool) {
	v, ok := m.keepAlive[key]
	return v, ok
}

func (m *Map) Has(key string) bool {
	ck := C.CString(key)
	defer C.free(unsafe.Pointer(ck))
	return C.aether_map_has(m.ptr, ck) != 0
}

func (m *Map) Remove(key string) error {
	ck := C.CString(key)
	defer C.free(unsafe.Pointer(ck))
	status := C.aether_map_remove(m.ptr, ck)
	if status != C.AETHER_OK {
		return errors.New("key not found")
	}
	delete(m.keepAlive, key)
	return nil
}

func (m *Map) Free() {
	if m.ptr != nil {
		C.aether_map_free(m.ptr)
		m.ptr = nil
	}
}
