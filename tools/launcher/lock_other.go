//go:build !windows

package main

import (
	"errors"
	"os"
	"path/filepath"
	"syscall"
)

func acquireLock(root string) (func(), error) {
	if e := os.MkdirAll(filepath.Join(root, cacheName), 0755); e != nil {
		return nil, e
	}
	f, e := os.OpenFile(filepath.Join(root, cacheName, "launcher.lock"), os.O_CREATE|os.O_RDWR, 0600)
	if e != nil {
		return nil, e
	}
	if e = syscall.Flock(int(f.Fd()), syscall.LOCK_EX|syscall.LOCK_NB); e != nil {
		f.Close()
		return nil, errors.New("ja existe um launcher Colony World aberto")
	}
	return func() { syscall.Flock(int(f.Fd()), syscall.LOCK_UN); f.Close() }, nil
}
