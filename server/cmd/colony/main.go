package main

import (
	"colony.world/server/internal/auth"
	"colony.world/server/internal/transport"
	"context"
	"errors"
	"flag"
	"log"
	"net"
	"net/http"
	"os"
	"os/signal"
	"path/filepath"
	"syscall"
	"time"
)

func main() {
	checkData := flag.String("check-data", "", "validate an offline backup of the local data directory and exit")
	flag.Parse()
	if *checkData != "" {
		for _, file := range []string{"accounts-v1.json", "characters-v1.json"} {
			if _, err := os.Stat(filepath.Join(*checkData, file)); err != nil {
				log.Fatalf("Cannot verify backup: %v", err)
			}
		}
		service, err := auth.Open(*checkData)
		if err != nil {
			log.Fatal(err)
		}
		if _, err = transport.OpenHandler(service); err != nil {
			log.Fatal(err)
		}
		log.Print("Data backup validated, including world checkpoint when present")
		return
	}
	addr := os.Getenv("CW_ADDR")
	if addr == "" {
		addr = "127.0.0.1:3000"
	}
	host, _, err := net.SplitHostPort(addr)
	if err != nil || (host != "127.0.0.1" && host != "localhost" && host != "::1") {
		log.Fatal("P2.4.2 only supports loopback CW_ADDR")
	}
	dir := os.Getenv("CW_DATA_DIR")
	if dir == "" {
		base, e := os.UserConfigDir()
		if e != nil {
			log.Fatal(e)
		}
		dir = filepath.Join(base, "ColonyWorld", "dev")
	}
	service, e := auth.Open(dir)
	if e != nil {
		log.Fatal(e)
	}
	handler, e := transport.OpenHandler(service, os.Getenv("CW_RESIDENCE_TEST") == "1")
	if e != nil {
		log.Fatal(e)
	}
	s := &http.Server{Addr: addr, Handler: handler, ReadHeaderTimeout: 5 * time.Second, ReadTimeout: 10 * time.Second, WriteTimeout: 10 * time.Second, IdleTimeout: 30 * time.Second, MaxHeaderBytes: 16384}
	ctx, stop := signal.NotifyContext(context.Background(), os.Interrupt, syscall.SIGTERM)
	defer stop()
	go func() {
		<-ctx.Done()
		c, cancel := context.WithTimeout(context.Background(), 5*time.Second)
		defer cancel()
		_ = s.Shutdown(c)
	}()
	log.Printf("Colony World %s listening on %s (local development account store)", transport.Phase, addr)
	if err := s.ListenAndServe(); err != nil && !errors.Is(err, http.ErrServerClosed) {
		log.Fatal(err)
	}
}
