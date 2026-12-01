//go:build windows

package main

import (
	"errors"
	"syscall"
	"unsafe"
)

func acquireLock(_ string) (func(), error) {
	k := syscall.NewLazyDLL("kernel32.dll")
	create := k.NewProc("CreateMutexW")
	name, _ := syscall.UTF16PtrFromString("Local\\ColonyWorldLauncher")
	handle, _, err := create.Call(0, 0, uintptr(unsafe.Pointer(name)))
	if handle == 0 {
		return nil, err
	}
	if err == syscall.Errno(183) {
		syscall.CloseHandle(syscall.Handle(handle))
		return nil, errors.New("ja existe um launcher Colony World aberto")
	}
	return func() { syscall.CloseHandle(syscall.Handle(handle)) }, nil
}
