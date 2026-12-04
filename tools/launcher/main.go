package main

import (
	"bytes"
	"crypto/sha1"
	_ "embed"
	"encoding/hex"
	"encoding/json"
	"errors"
	"flag"
	"fmt"
	"io"
	"net"
	"net/http"
	"net/url"
	"os"
	"os/exec"
	"path"
	"path/filepath"
	"regexp"
	"slices"
	"sort"
	"strings"
	"time"
)

const repo = "marmitero/Colony-World"
const branch = "main"
const cacheName = ".cw-launcher"
const maxBlob = 100 * 1024 * 1024

var shaPattern = regexp.MustCompile("^[0-9a-f]{40}$")
var folderPattern = regexp.MustCompile("^[0-9a-f]{40}-[0-9]+$")

type version struct {
	Commit string `json:"commit"`
	Folder string `json:"folder"`
}
type state struct {
	Active   version `json:"active"`
	Previous version `json:"previous"`
}
type entry struct {
	Path string `json:"path"`
	Mode string `json:"mode"`
	Type string `json:"type"`
	SHA  string `json:"sha"`
	Size int64  `json:"size"`
}
type commitInfo struct {
	SHA    string `json:"sha"`
	Commit struct {
		Tree struct {
			SHA string `json:"sha"`
		} `json:"tree"`
	} `json:"commit"`
}
type treeInfo struct {
	Truncated bool    `json:"truncated"`
	Tree      []entry `json:"tree"`
}
type recoveryManifest struct {
	Commit    string   `json:"commit"`
	Ancestors []string `json:"ancestors"`
	Tree      []entry  `json:"tree"`
}

//go:embed recovery.json
var embeddedRecovery []byte

type updater struct {
	root, api, raw string
	http           *http.Client
	out            io.Writer
	recovery       []byte
}

func allowed(p string) bool {
	return p == "tools/launch.ps1" || strings.HasPrefix(p, "client/") || strings.HasPrefix(p, "server/") || strings.HasPrefix(p, "shared/") || strings.HasPrefix(p, "migrations/")
}
func validPath(p string) bool {
	if p == "" || p != path.Clean(p) || strings.HasPrefix(p, "/") || strings.ContainsAny(p, "\\:\x00") {
		return false
	}
	for _, s := range strings.Split(p, "/") {
		if s == "" || s == "." || s == ".." || strings.HasSuffix(s, ".") || strings.HasSuffix(s, " ") || strings.ContainsAny(s, "<>?\"|*") {
			return false
		}
		for _, c := range s {
			if c < 32 {
				return false
			}
		}
		base := strings.ToUpper(strings.SplitN(s, ".", 2)[0])
		if base == "CON" || base == "PRN" || base == "AUX" || base == "NUL" || regexp.MustCompile("^(COM|LPT)[1-9]$").MatchString(base) {
			return false
		}
		if strings.EqualFold(s, ".godot") || strings.EqualFold(s, ".git") {
			return false
		}
	}
	return true
}
func selectEntries(t treeInfo) ([]entry, error) {
	if t.Truncated {
		return nil, errors.New("lista do GitHub incompleta")
	}
	files := []entry{}
	seen := map[string]bool{}
	for _, e := range t.Tree {
		if !allowed(e.Path) {
			continue
		}
		if !validPath(e.Path) {
			return nil, fmt.Errorf("caminho invalido: %s", e.Path)
		}
		if e.Type == "tree" {
			continue
		}
		key := strings.ToLower(e.Path)
		if e.Type != "blob" || (e.Mode != "100644" && e.Mode != "100755") || !shaPattern.MatchString(e.SHA) || e.Size < 0 || e.Size > maxBlob || seen[key] {
			return nil, fmt.Errorf("arquivo invalido: %s", e.Path)
		}
		seen[key] = true
		files = append(files, e)
	}
	for _, p := range []string{"client/project.godot", "server/go.mod", "tools/launch.ps1"} {
		if !seen[p] {
			return nil, fmt.Errorf("versao incompleta: %s", p)
		}
	}
	// Reject file/directory collisions, including case-insensitive Windows aliases.
	for k := range seen {
		for parent := path.Dir(k); parent != "."; parent = path.Dir(parent) {
			if seen[parent] {
				return nil, fmt.Errorf("conflito de caminho: %s", k)
			}
		}
	}
	sort.Slice(files, func(i, j int) bool { return files[i].Path < files[j].Path })
	return files, nil
}
func (u updater) log(f string, a ...any) { fmt.Fprintf(u.out, f+"\n", a...) }
func (u updater) get(address string) (*http.Response, error) {
	req, e := http.NewRequest(http.MethodGet, address, nil)
	if e != nil {
		return nil, e
	}
	req.Header.Set("User-Agent", "ColonyWorldLauncher/1.0")
	req.Header.Set("Accept", "application/vnd.github+json")
	req.Header.Set("Cache-Control", "no-cache")
	r, e := u.http.Do(req)
	if e != nil {
		return nil, e
	}
	if r.StatusCode != 200 {
		r.Body.Close()
		return nil, fmt.Errorf("GitHub HTTP %d", r.StatusCode)
	}
	return r, nil
}
func (u updater) json(address string, v any) error {
	r, e := u.get(address)
	if e != nil {
		return e
	}
	defer r.Body.Close()
	b, e := io.ReadAll(io.LimitReader(r.Body, 8*1024*1024+1))
	if e != nil {
		return e
	}
	if len(b) > 8*1024*1024 {
		return errors.New("resposta muito grande")
	}
	return json.Unmarshal(b, v)
}
func (u updater) metadata(address string, target any) error {
	client := *u.http
	if client.Timeout == 0 || client.Timeout > 15*time.Second {
		client.Timeout = 15 * time.Second
	}
	u.http = &client
	return u.json(address, target)
}

func (u updater) head() (commitInfo, error) {
	var c commitInfo
	e := u.metadata(u.api+"/repos/"+repo+"/commits/"+branch+fmt.Sprintf("?cw_check=%d", time.Now().UnixNano()), &c)
	if e == nil && (!shaPattern.MatchString(c.SHA) || !shaPattern.MatchString(c.Commit.Tree.SHA)) {
		e = errors.New("commit invalido")
	}
	return c, e
}
func (u updater) cache() string { return filepath.Join(u.root, cacheName) }
func validVersion(v version) bool {
	return shaPattern.MatchString(v.Commit) && folderPattern.MatchString(v.Folder) && strings.HasPrefix(v.Folder, v.Commit+"-")
}
func (u updater) versionPath(v version) string {
	if !validVersion(v) {
		return ""
	}
	return filepath.Join(u.cache(), "versions", v.Folder)
}
func ready(root string) bool {
	if root == "" {
		return false
	}
	for _, p := range []string{"client/project.godot", "server/go.mod", "tools/launch.ps1"} {
		s, e := os.Stat(filepath.Join(root, filepath.FromSlash(p)))
		if e != nil || !s.Mode().IsRegular() {
			return false
		}
	}
	return true
}
func (u updater) loadState() state {
	var s state
	b, e := os.ReadFile(filepath.Join(u.cache(), "state.json"))
	if e == nil {
		_ = json.Unmarshal(b, &s)
	}

	return s
}
func (u updater) saveState(s state) error {
	b, e := json.MarshalIndent(s, "", "  ")
	if e != nil {
		return e
	}
	f, e := os.CreateTemp(u.cache(), "state-*.tmp")
	if e != nil {
		return e
	}
	name := f.Name()
	defer os.Remove(name)
	if _, e = f.Write(b); e == nil {
		e = f.Sync()
	}
	if c := f.Close(); e == nil {
		e = c
	}
	if e != nil {
		return e
	}
	return os.Rename(name, filepath.Join(u.cache(), "state.json"))
}

// Git's blob ID hashes the object header and exact bytes, not just the bytes.
func writeVerified(dst string, src io.Reader, e entry) error {
	f, err := os.OpenFile(dst, os.O_CREATE|os.O_EXCL|os.O_WRONLY, 0644)
	if err != nil {
		return err
	}
	h := sha1.New()
	fmt.Fprintf(h, "blob %d\x00", e.Size)
	n, err := io.Copy(io.MultiWriter(f, h), io.LimitReader(src, e.Size+1))
	if c := f.Close(); err == nil {
		err = c
	}
	if err == nil && (n != e.Size || hex.EncodeToString(h.Sum(nil)) != e.SHA) {
		err = errors.New("integridade divergente")
	}
	if err != nil {
		_ = os.Remove(dst)
	}
	return err
}
func copyMatching(src, dst string, e entry) bool {
	if src == "" {
		return false
	}
	name := filepath.Join(src, filepath.FromSlash(e.Path))
	// Do not follow local symbolic links: the launcher never copies external targets.
	info, err := os.Lstat(name)
	if err != nil || !info.Mode().IsRegular() || info.Size() != e.Size {
		return false
	}
	f, err := os.Open(name)
	if err != nil {
		return false
	}
	defer f.Close()
	return writeVerified(dst, f, e) == nil
}
func encodePath(p string) string {
	parts := strings.Split(p, "/")
	for i := range parts {
		parts[i] = url.PathEscape(parts[i])
	}
	return strings.Join(parts, "/")
}
func (u updater) download(dst, commit string, e entry) error {
	address := u.raw + "/" + repo + "/" + commit + "/" + encodePath(e.Path)
	var last error
	for i := 0; i < 2; i++ {
		r, err := u.get(address)
		if err == nil {
			err = writeVerified(dst, r.Body, e)
			r.Body.Close()
		}
		if err == nil {
			return nil
		}
		last = err
	}
	return fmt.Errorf("%s: %w", e.Path, last)
}
func (u updater) update(s state, c commitInfo, repair bool) (state, error) {
	if s.Active.Commit == c.SHA && ready(u.versionPath(s.Active)) && !repair {
		u.log("Ja atualizado: %s", c.SHA[:8])
		return s, nil
	}
	var t treeInfo
	if e := u.json(u.api+"/repos/"+repo+"/git/trees/"+c.Commit.Tree.SHA+"?recursive=1", &t); e != nil {
		return s, e
	}
	return u.install(s, c.SHA, t)
}

func (u updater) recover(s state, repair bool) (state, error) {
	var m recoveryManifest
	if err := json.Unmarshal(u.recovery, &m); err != nil || !shaPattern.MatchString(m.Commit) {
		return s, errors.New("catalogo de recuperacao invalido")
	}
	// The raw catalogue can advance independently of the installed launcher.
	// Use it only when it succeeds the packaged snapshot.
	var published recoveryManifest
	address := u.raw + "/" + repo + "/" + branch + "/tools/launcher/recovery.json"
	if err := u.metadata(address, &published); err == nil &&
		shaPattern.MatchString(published.Commit) && slices.Contains(published.Ancestors, m.Commit) {
		if _, err := selectEntries(treeInfo{Tree: published.Tree}); err == nil {
			m = published
		}
	}
	if s.Active.Commit == m.Commit && ready(u.versionPath(s.Active)) && !repair {
		return s, nil
	}
	if s.Active.Commit != "" && s.Active.Commit != m.Commit && !slices.Contains(m.Ancestors, s.Active.Commit) {
		return s, errors.New("recuperacao nao se aplica a versao local")
	}
	return u.install(s, m.Commit, treeInfo{Tree: m.Tree})
}

func (u updater) install(s state, commit string, t treeInfo) (state, error) {
	files, e := selectEntries(t)
	if e != nil {
		return s, e
	}
	versions := filepath.Join(u.cache(), "versions")
	if e = os.MkdirAll(versions, 0755); e != nil {
		return s, e
	}
	stage, e := os.MkdirTemp(versions, "stage-")
	if e != nil {
		return s, e
	}
	defer os.RemoveAll(stage)
	var downloaded, reused int
	var bytes int64
	u.log("Preparando %s: %d arquivos do jogo.", commit[:8], len(files))
	for i, x := range files {
		dst := filepath.Join(stage, filepath.FromSlash(x.Path))
		if e = os.MkdirAll(filepath.Dir(dst), 0755); e != nil {
			return s, e
		}
		if copyMatching(u.versionPath(s.Active), dst, x) || copyMatching(u.versionPath(s.Previous), dst, x) || copyMatching(u.root, dst, x) {
			reused++
		} else {
			u.log("[%d/%d] Baixando %s", i+1, len(files), x.Path)
			if e = u.download(dst, commit, x); e != nil {
				return s, e
			}
			downloaded++
			bytes += x.Size
		}
		if os.Getenv("CW_LAUNCHER_GUI") == "1" {
			u.log("CW_PROGRESS %d %d", i+1, len(files))
		}
		if (i+1)%50 == 0 {
			u.log("[%d/%d] Verificados", i+1, len(files))
		}
	}
	folder := commit + "-" + strings.TrimPrefix(filepath.Base(stage), "stage-")
	if !folderPattern.MatchString(folder) {
		return s, errors.New("nome de cache invalido")
	}
	next := state{Active: version{commit, folder}, Previous: s.Active}
	target := u.versionPath(next.Active)
	if e = os.Rename(stage, target); e != nil {
		return s, e
	}
	if e = u.saveState(next); e != nil {
		return s, e
	}
	// Only remove the older cache created by this launcher, not original files,
	// settings, user data or anything outside the version cache.
	if old := u.versionPath(s.Previous); old != "" && old != u.versionPath(next.Previous) && old != target {
		if e = os.RemoveAll(old); e != nil {
			u.log("Cache antigo mantido: %v", e)
		}
	}
	u.log("Atualizacao concluida: %d baixados (%.2f MB), %d reaproveitados.", downloaded, float64(bytes)/1e6, reused)
	return next, nil
}
func (u updater) prepare(repair, offline bool) (string, error) {
	if e := os.MkdirAll(u.cache(), 0755); e != nil {
		return "", e
	}
	s := u.loadState()
	if !offline {
		u.log("Verificando atualizacoes no GitHub...")
		c, e := u.head()
		if e == nil {
			if os.Getenv("CW_LAUNCHER_GUI") == "1" {
				u.log("CW_REMOTE %s", c.SHA[:8])
			}
			s, e = u.update(s, c, repair)
		}
		if e != nil && len(u.recovery) != 0 {
			u.log("Consulta ou atualizacao pela API falhou: %v", e)
			var recoveryErr error
			s, recoveryErr = u.recover(s, repair)
			if recoveryErr == nil {
				u.log("Recuperacao verificada: %s", s.Active.Commit[:8])
				if os.Getenv("CW_LAUNCHER_GUI") == "1" {
					u.log("CW_RECOVERY %s", s.Active.Commit[:8])
				}
				e = nil
			} else {
				u.log("Recuperacao indisponivel: %v", recoveryErr)
			}
		}
		if e != nil {
			u.log("Atualizacao indisponivel: %v. Mantendo a versao local.", e)
		}
	} else {
		u.log("Modo local: sem consulta ao GitHub.")
	}
	if active := u.versionPath(s.Active); ready(active) {
		u.log("Versao ativa: %s", s.Active.Commit[:8])
		return active, nil
	}
	// Do not silently downgrade a known installed version if its cache is missing:
	// an older server could rewrite a newer account store.
	if _, err := os.Stat(filepath.Join(u.cache(), "state.json")); err == nil {
		return "", errors.New("cache da versao ativa incompleto; conecte-se e execute jogar.bat -repair")
	}
	if ready(u.root) {
		u.log("Usando a instalacao original.")
		return u.root, nil
	}
	return "", errors.New("nenhuma versao local completa; conecte-se ao GitHub e tente novamente")
}
func productionClient() *http.Client {
	transport := http.DefaultTransport.(*http.Transport).Clone()
	transport.DialContext = (&net.Dialer{Timeout: 8 * time.Second, KeepAlive: 30 * time.Second}).DialContext
	transport.ResponseHeaderTimeout = 15 * time.Second
	return &http.Client{Transport: transport, Timeout: 90 * time.Second, CheckRedirect: func(r *http.Request, via []*http.Request) error {
		if len(via) > 3 || r.URL.Scheme != "https" || (r.URL.Host != "api.github.com" && r.URL.Host != "raw.githubusercontent.com") {
			return errors.New("redirecionamento nao permitido")
		}
		return nil
	}}
}
func run() error {
	root := flag.String("root", ".", "pasta de instalacao")
	repair := flag.Bool("repair", false, "revalidar arquivos mesmo na mesma versao")
	offline := flag.Bool("offline", false, "iniciar sem consultar GitHub")
	updateOnly := flag.Bool("update-only", false, "atualizar sem iniciar jogo")
	prepareGame := flag.Bool("prepare-game", false, "atualizar e preparar o cliente e o servidor")
	playPrepared := flag.Bool("play-prepared", false, "iniciar a versao preparada sem consultar GitHub")
	flag.Parse()
	if (*prepareGame && *playPrepared) || (*updateOnly && (*prepareGame || *playPrepared)) || (*playPrepared && *repair) {
		return errors.New("opcoes de preparacao e execucao incompativeis")
	}
	abs, e := filepath.Abs(*root)
	if e != nil {
		return e
	}
	unlock, e := acquireLock(abs)
	if e != nil {
		return e
	}
	defer unlock()
	u := updater{root: abs, api: "https://api.github.com", raw: "https://raw.githubusercontent.com", http: productionClient(), out: os.Stdout, recovery: embeddedRecovery}
	active, e := u.prepare(*repair, *offline || *playPrepared)
	if e != nil {
		return e
	}
	if *updateOnly {
		return nil
	}
	// The original installation keeps Godot, logs and build output. Account and
	// character data remain in AppData; the game runs from the verified source.
	script := filepath.Join(active, "tools", "launch.ps1")
	args := []string{"-NoLogo", "-NoProfile", "-ExecutionPolicy", "Bypass", "-File", script}
	if *prepareGame || *playPrepared {
		content, err := os.ReadFile(script)
		if err != nil {
			return err
		}
		if bytes.Contains(content, []byte("# CW_FAST_LAUNCH_V1")) {
			if *prepareGame {
				args = append(args, "-PrepareOnly")
			} else {
				args = append(args, "-Prepared")
			}
		} else if *prepareGame {
			u.log("CW_PREP legacy")
			return nil
		}
	}
	cmd := exec.Command("powershell.exe", args...)
	cmd.Dir = abs
	cmd.Stdin = os.Stdin
	cmd.Stdout = os.Stdout
	cmd.Stderr = os.Stderr
	immutable := "0"
	if active != abs {
		immutable = "1"
	}
	cmd.Env = append(os.Environ(), "CW_INSTALL_ROOT="+abs, "CW_RUNTIME_IMMUTABLE="+immutable)
	return cmd.Run()
}
func main() {
	if e := run(); e != nil {
		fmt.Fprintln(os.Stderr, "Launcher:", e)
		os.Exit(1)
	}
}
