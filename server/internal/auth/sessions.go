package auth

import (
	"encoding/hex"
	"encoding/json"
	"errors"
	"os"
	"path/filepath"
	"time"
)

type sessionRecord struct {
	AccountID string    `json:"account_id"`
	Expires   time.Time `json:"expires"`
	LastSeen  time.Time `json:"last_seen"`
}
type sessionDisk struct {
	Version  int                      `json:"version"`
	Sessions map[string]sessionRecord `json:"sessions"`
}

func (s *Service) copySessions() map[[32]byte]session {
	out := make(map[[32]byte]session, len(s.sessions))
	for k, v := range s.sessions {
		out[k] = v
	}
	return out
}
func (s *Service) sessionPath() string {
	return filepath.Join(filepath.Dir(s.path), "sessions-v1.json")
}
func (s *Service) persistSessions() error {
	d := sessionDisk{1, map[string]sessionRecord{}}
	now := s.now()
	for k, v := range s.sessions {
		if now.Before(v.Expires) && now.Sub(v.LastSeen) < idleTTL {
			d.Sessions[hex.EncodeToString(k[:])] = sessionRecord{v.Account.ID, v.Expires, v.LastSeen}
		}
	}
	b, err := json.Marshal(d)
	if err != nil {
		return err
	}
	f, err := os.CreateTemp(filepath.Dir(s.path), ".sessions-*.tmp")
	if err != nil {
		return err
	}
	name := f.Name()
	defer os.Remove(name)
	if _, err = f.Write(b); err == nil {
		err = f.Sync()
	}
	if e := f.Close(); err == nil {
		err = e
	}
	if err != nil {
		return err
	}
	if err = os.Rename(name, s.sessionPath()); err != nil {
		return err
	}
	s.sessionSaved = now
	return nil
}
func (s *Service) loadSessions() error {
	b, err := os.ReadFile(s.sessionPath())
	if errors.Is(err, os.ErrNotExist) {
		return nil
	}
	if err != nil {
		return err
	}
	var d sessionDisk
	if json.Unmarshal(b, &d) != nil || d.Version != 1 || d.Sessions == nil {
		return errors.New("invalid session store")
	}
	owners := map[string]Account{}
	for _, r := range s.accounts {
		owners[r.Account.ID] = r.Account
	}
	now := s.now()
	seen := map[string]bool{}
	for key, v := range d.Sessions {
		k, err := hex.DecodeString(key)
		a, ok := owners[v.AccountID]
		if err != nil || len(k) != 32 || !ok || v.LastSeen.IsZero() || v.Expires.Before(v.LastSeen) || seen[v.AccountID] {
			return errors.New("invalid session record")
		}
		seen[v.AccountID] = true
		if now.Before(v.Expires) && now.Sub(v.LastSeen) < idleTTL {
			s.sessions[[32]byte(k)] = session{a, v.Expires, v.LastSeen}
		}
	}
	s.sessionSaved = now
	return nil
}
