package auth

import (
	"errors"
	"os"
	"path/filepath"
	"strings"
	"testing"
)

func TestDurableSessionsAndFailedCommit(t *testing.T) {
	dir := t.TempDir()
	s, e := Open(dir)
	if e != nil {
		t.Fatal(e)
	}
	p := "fixture-only-password-123"
	if _, e = s.Register("test@example.test", p); e != nil {
		t.Fatal(e)
	}
	l, e := s.Login("test@example.test", p)
	if e != nil {
		t.Fatal(e)
	}
	b, e := os.ReadFile(filepath.Join(dir, "sessions-v1.json"))
	if e != nil || strings.Contains(string(b), l.Token) || strings.Contains(string(b), p) {
		t.Fatal("plaintext session")
	}
	s, e = Open(dir)
	if e != nil {
		t.Fatal(e)
	}
	if _, e = s.Me(l.Token); e != nil {
		t.Fatal(e)
	}
	r, e := s.CreateCharacter(l.Token, CharacterInput{1, "Fixture", Appearance{Body: "standard", Outfit: "earth"}})
	if e != nil {
		t.Fatal(e)
	}
	id := r.Slots[0].ID
	if _, e = s.ChangeCharacter(l.Token, id, "select"); e != nil {
		t.Fatal(e)
	}
	if e = s.SaveWorld([]byte(`{"version":1}`)); e != nil {
		t.Fatal(e)
	}
	// Replace only the temporary fixture path with a directory to exercise failed rename.
	path := s.charPath()
	if e = os.Rename(path, path+".fixture-backup"); e != nil {
		t.Fatal(e)
	}
	if e = os.Mkdir(path, 0700); e != nil {
		t.Fatal(e)
	}
	if _, e = s.AwardKillLoot(l.Token, id, 1, "slime", []byte(`{"version":2}`)); e == nil {
		t.Fatal("expected failed commit")
	}
	ch, e := s.Selected(l.Token)
	if e != nil || ch.Quantity("slime_essence") != 0 || string(s.WorldCheckpoint()) != `{"version":1}` {
		t.Fatal("partial commit", e)
	}
	if e = os.Remove(path); e != nil {
		t.Fatal(e)
	}
	if e = os.Rename(path+".fixture-backup", path); e != nil {
		t.Fatal(e)
	}
	if e = s.Logout(l.Token); e != nil {
		t.Fatal(e)
	}
	s, e = Open(dir)
	if e != nil {
		t.Fatal(e)
	}
	if _, e = s.Me(l.Token); !errors.Is(e, ErrUnauthorized) {
		t.Fatal("logout resurrected", e)
	}
}
