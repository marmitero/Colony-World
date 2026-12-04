package main

import (
	"bytes"
	"crypto/sha1"
	"encoding/hex"
	"encoding/json"
	"fmt"
	"io"
	"net/http"
	"net/http/httptest"
	"os"
	"path/filepath"
	"strings"
	"testing"
)

func gitBlob(b []byte) string {
	h := sha1.New()
	fmt.Fprintf(h, "blob %d\x00", len(b))
	h.Write(b)
	return hex.EncodeToString(h.Sum(nil))
}
func put(t *testing.T, root, p, value string) {
	t.Helper()
	f := filepath.Join(root, filepath.FromSlash(p))
	if e := os.MkdirAll(filepath.Dir(f), 0755); e != nil {
		t.Fatal(e)
	}
	if e := os.WriteFile(f, []byte(value), 0644); e != nil {
		t.Fatal(e)
	}
}
func get(t *testing.T, root, p string) string {
	t.Helper()
	b, e := os.ReadFile(filepath.Join(root, filepath.FromSlash(p)))
	if e != nil {
		t.Fatal(e)
	}
	return string(b)
}
func TestIncrementalAndOffline(t *testing.T) {
	root := t.TempDir()
	original := map[string]string{"client/project.godot": "project", "server/go.mod": "module", "tools/launch.ps1": "launcher", "client/keep.txt": "unchanged", "client/old.txt": "removed"}
	for p, b := range original {
		put(t, root, p, b)
	}
	put(t, root, "tools/godot/GODOT_EXE.exe", "user godot")
	put(t, root, "build/user.log", "log")
	put(t, root, "assets/source/huge.zip", "original pack")
	put(t, root, "custom.txt", "user file")
	files := map[string]string{}
	for p, b := range original {
		files[p] = b
	}
	files["assets/source/huge.zip"] = "not part of runtime"
	head := strings.Repeat("a", 40)
	tree := strings.Repeat("1", 40)
	fail := false
	badHash := false
	downloads := map[string]int{}
	srv := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		switch {
		case strings.Contains(r.URL.Path, "/commits/main"):
			if fail {
				http.Error(w, "offline", 503)
				return
			}
			json.NewEncoder(w).Encode(map[string]any{"sha": head, "commit": map[string]any{"tree": map[string]any{"sha": tree}}})
		case strings.Contains(r.URL.Path, "/git/trees/"):
			tInfo := treeInfo{}
			for p, b := range files {
				tInfo.Tree = append(tInfo.Tree, entry{Path: p, Mode: "100644", Type: "blob", SHA: gitBlob([]byte(b)), Size: int64(len(b))})
			}
			json.NewEncoder(w).Encode(tInfo)
		default:
			prefix := "/" + repo + "/" + head + "/"
			p := strings.TrimPrefix(r.URL.Path, prefix)
			b, ok := files[p]
			if !ok {
				http.NotFound(w, r)
				return
			}
			downloads[p]++
			if badHash && p == "client/keep.txt" {
				io.WriteString(w, "corrupt")
				return
			}
			io.WriteString(w, b)
		}
	}))
	defer srv.Close()
	var log bytes.Buffer
	u := updater{root: root, api: srv.URL, raw: srv.URL, http: srv.Client(), out: &log}
	a, e := u.prepare(false, false)
	if e != nil || a == root {
		t.Fatal(a, e, log.String())
	}
	if len(downloads) != 0 {
		t.Fatalf("unchanged initial version downloaded: %v", downloads)
	}
	s := u.loadState()
	if s.Active.Commit != head {
		t.Fatal(s)
	}
	head = strings.Repeat("b", 40)
	tree = strings.Repeat("2", 40)
	files["client/project.godot"] = "project changed"
	files["client/new.txt"] = "new"
	delete(files, "client/old.txt")
	b, e := u.prepare(false, false)
	if e != nil || b == a {
		t.Fatal(b, e)
	}
	if len(downloads) != 2 || downloads["client/project.godot"] != 1 || downloads["client/new.txt"] != 1 {
		t.Fatal(downloads)
	}
	if get(t, b, "client/project.godot") != "project changed" || get(t, b, "client/keep.txt") != "unchanged" {
		t.Fatal("wrong files")
	}
	if _, e := os.Stat(filepath.Join(b, "client", "old.txt")); !os.IsNotExist(e) {
		t.Fatal("deleted tracked file still active")
	}
	if get(t, root, "client/old.txt") != "removed" || get(t, root, "tools/godot/GODOT_EXE.exe") != "user godot" || get(t, root, "build/user.log") != "log" || get(t, root, "custom.txt") != "user file" {
		t.Fatal("original files changed")
	}
	if u.loadState().Previous.Commit != strings.Repeat("a", 40) {
		t.Fatal("backup missing")
	}
	c, e := u.prepare(false, false)
	if e != nil || c != b || len(downloads) != 2 {
		t.Fatal("same version downloaded")
	}
	head = strings.Repeat("c", 40)
	tree = strings.Repeat("3", 40)
	files["client/keep.txt"] = "modified"
	badHash = true
	c, e = u.prepare(false, false)
	if e != nil || c != b || u.loadState().Active.Commit != strings.Repeat("b", 40) {
		t.Fatal("corrupt download activated", e, c)
	}
	fail = true
	c, e = u.prepare(false, false)
	if e != nil || c != b {
		t.Fatal("offline fallback", e, c)
	}
	c, e = u.prepare(false, true)
	if e != nil || c != b {
		t.Fatal("explicit offline fallback")
	}
	if !strings.Contains(log.String(), "integridade divergente") {
		t.Fatal(log.String())
	}
	// Successful third version removes only the old generated cache.
	fail = false
	badHash = false
	c, e = u.prepare(false, false)
	if e != nil || c == b || get(t, c, "client/keep.txt") != "modified" {
		t.Fatal(c, e)
	}
	if _, e := os.Stat(a); !os.IsNotExist(e) {
		t.Fatal("first generated cache not rotated")
	}
	if !ready(b) || get(t, root, "assets/source/huge.zip") != "original pack" {
		t.Fatal("old version or originals lost")
	}
}
func TestPathAndTreeValidation(t *testing.T) {
	for _, p := range []string{"client/../x", "client/CON.txt", "client/AUX", "client/a:stream", "client/x\\y", "client/.godot/a", "client/a.", "client/a ", "client//x", "/client/project.godot"} {
		if validPath(p) {
			t.Fatal("accepted", p)
		}
	}
	if _, e := selectEntries(treeInfo{Truncated: true}); e == nil {
		t.Fatal("truncated accepted")
	}
	entries := []entry{}
	for _, p := range []string{"client/project.godot", "server/go.mod", "tools/launch.ps1"} {
		entries = append(entries, entry{Path: p, Type: "blob", Mode: "100644", SHA: gitBlob([]byte("x")), Size: 1})
	}
	if _, e := selectEntries(treeInfo{Tree: entries}); e != nil {
		t.Fatal(e)
	}
	for _, x := range []entry{{Path: "client/PROJECT.GODOT", Type: "blob", Mode: "100644", SHA: gitBlob([]byte("x")), Size: 1}, {Path: "client/link", Type: "blob", Mode: "120000", SHA: gitBlob([]byte("x")), Size: 1}, {Path: "client/project.godot/inside", Type: "blob", Mode: "100644", SHA: gitBlob([]byte("x")), Size: 1}} {
		if _, e := selectEntries(treeInfo{Tree: append(append([]entry{}, entries...), x)}); e == nil {
			t.Fatal("accepted invalid entry", x)
		}
	}
}
func TestLocalFallbackWithoutState(t *testing.T) {
	root := t.TempDir()
	for _, p := range []string{"client/project.godot", "server/go.mod", "tools/launch.ps1"} {
		put(t, root, p, "x")
	}
	u := updater{root: root, out: io.Discard}
	got, e := u.prepare(false, true)
	if e != nil || got != root {
		t.Fatal(got, e)
	}
}

func TestMissingActiveNeverDowngrades(t *testing.T) {
	root := t.TempDir()
	for _, p := range []string{"client/project.godot", "server/go.mod", "tools/launch.ps1"} {
		put(t, root, p, "old")
	}
	u := updater{root: root, out: io.Discard}
	if e := os.MkdirAll(u.cache(), 0755); e != nil {
		t.Fatal(e)
	}
	if e := u.saveState(state{Active: version{strings.Repeat("a", 40), strings.Repeat("a", 40) + "-123"}}); e != nil {
		t.Fatal(e)
	}
	if got, e := u.prepare(false, true); e == nil {
		t.Fatal("silent downgrade", got)
	}
}

func TestRecoveryBypassesAPIAndPreservesNewerInstall(t *testing.T) {
	old := strings.Repeat("a", 40)
	recovery := strings.Repeat("b", 40)
	newer := strings.Repeat("c", 40)
	published := strings.Repeat("d", 40)
	files := map[string]string{"client/project.godot": "game with /barco", "server/go.mod": "module", "tools/launch.ps1": "launcher"}
	manifest := recoveryManifest{Commit: recovery, Ancestors: []string{old}}
	for path, data := range files {
		manifest.Tree = append(manifest.Tree, entry{Path: path, Type: "blob", Mode: "100644", SHA: gitBlob([]byte(data)), Size: int64(len(data))})
	}
	encoded, err := json.Marshal(manifest)
	if err != nil {
		t.Fatal(err)
	}
	latest := manifest
	latest.Commit = published
	latest.Ancestors = []string{old, recovery}
	var publish bool
	srv := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		if strings.HasSuffix(r.URL.Path, "/commits/main") {
			http.Error(w, "rate limited", http.StatusForbidden)
			return
		}
		if publish && r.URL.Path == "/"+repo+"/main/tools/launcher/recovery.json" {
			json.NewEncoder(w).Encode(latest)
			return
		}
		p := strings.TrimPrefix(r.URL.Path, "/"+repo+"/"+recovery+"/")
		p = strings.TrimPrefix(p, "/"+repo+"/"+published+"/")
		data, ok := files[p]
		if !ok {
			http.NotFound(w, r)
			return
		}
		io.WriteString(w, data)
	}))
	defer srv.Close()

	root := t.TempDir()
	output := &bytes.Buffer{}
	u := updater{root: root, api: srv.URL, raw: srv.URL, http: srv.Client(), out: output, recovery: encoded}
	for _, commit := range []string{old, newer} {
		initial := state{Active: version{Commit: commit, Folder: commit + "-123"}}
		for path, data := range files {
			put(t, u.versionPath(initial.Active), path, data+" "+commit[:1])
		}
		if err := u.saveState(initial); err != nil {
			t.Fatal(err)
		}
		path, err := u.prepare(false, false)
		if err != nil {
			t.Fatal(err, output.String())
		}
		want := recovery
		if commit == newer {
			want = newer
		} else if get(t, path, "client/project.godot") != files["client/project.godot"] ||
			!strings.Contains(output.String(), "Recuperacao verificada") ||
			u.loadState().Previous.Commit != old {
			t.Fatal("recovery files or previous cache missing", output.String())
		}
		if active := u.loadState().Active.Commit; active != want {
			t.Fatal("unexpected active commit", active, want, output.String())
		}
	}

	publish = true
	oldState := state{Active: version{Commit: recovery, Folder: recovery + "-123"}}
	if err := u.saveState(oldState); err != nil {
		t.Fatal(err)
	}
	path, err := u.prepare(false, false)
	if err != nil || u.loadState().Active.Commit != published {
		t.Fatal("published recovery did not advance the bundled version", path, err, output.String())
	}
}
