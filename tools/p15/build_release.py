"""Build the P0.15 local Windows x64 demonstration (Godot executable supplied separately)."""
import argparse, hashlib, json, os, pathlib, shutil, subprocess, tempfile, zipfile

ROOT=pathlib.Path(__file__).resolve().parents[2]
PHASE="P0.15"
GODOT_VERSION="4.7.2"
def digest(path):
    return hashlib.file_digest(path.open("rb"),"sha256").hexdigest()
def run(*argv, cwd=ROOT, env=None):
    subprocess.run(list(map(str,argv)), cwd=cwd, check=True, env=env)
def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--go",default="go")
    parser.add_argument("--godot",default="godot")
    parser.add_argument("--output",type=pathlib.Path,required=True)
    args=parser.parse_args()
    output=args.output.resolve()
    if output.exists():raise SystemExit(f"Refusing to overwrite existing output: {output}")
    output.parent.mkdir(parents=True,exist_ok=True)
    version=subprocess.check_output([args.godot,"--version"],text=True).strip()
    if not version.startswith(GODOT_VERSION+"."):raise SystemExit(f"Expected Godot {GODOT_VERSION}; got {version}")
    with tempfile.TemporaryDirectory(prefix="colony-p015-") as tmp:
        staging=pathlib.Path(tmp);build=staging/"build";build.mkdir()
        (staging/"tools").mkdir()
        (staging/"tools/godot").mkdir()
        shutil.copy2(ROOT/"jogar.bat",staging/"jogar.bat")
        shutil.copy2(ROOT/"tools/launch.ps1",staging/"tools/launch.ps1")
        shutil.copy2(ROOT/"docs/p0/DEMONSTRACAO.md",staging/"LEIA-ME.md")
        (staging/"CREDITOS").mkdir()
        for file in sorted((ROOT/"client").rglob("PROVENANCE.md")):
            name="-".join(file.relative_to(ROOT/"client").parts[:-1])+".md"
            shutil.copy2(file,staging/"CREDITOS"/name)
        # Explicit build target; no Go compiler or source project required on user's machine.
        server=build/"colony-server-p015.exe"
        env=dict(os.environ,GOOS="windows",GOARCH="amd64",CGO_ENABLED="0")
        run(args.go,"build","-buildvcs=false","-trimpath","-ldflags=-s -w","-o",server,"./cmd/colony",cwd=ROOT/"server",env=env)
        run(args.godot,"--headless","--editor","--import","--path",ROOT/"client")
        pack=build/"colony-client-p015.pck"
        run(args.godot,"--headless","--path",ROOT/"client","--export-pack","Windows Local Pack",pack)
        if not server.is_file() or not pack.is_file():raise RuntimeError("Missing release output")
        files={p.name:digest(p) for p in (server,pack)}
        manifest={"phase":PHASE,"godot":GODOT_VERSION,"platform":"windows-amd64","files":files}
        (build/"release-p015.json").write_text(json.dumps(manifest,indent=2)+"\n",encoding="utf-8")
        (staging/"tools/godot/COLOQUE-GODOT-AQUI.txt").write_text("Godot 4.7.2 Windows x64: coloque o executavel como GODOT_EXE.exe.\n",encoding="utf-8")
        with zipfile.ZipFile(output,"x",compression=zipfile.ZIP_DEFLATED,compresslevel=6) as bundle:
            for file in sorted(staging.rglob("*")):
                if file.is_file():bundle.write(file,file.relative_to(staging))
        with zipfile.ZipFile(output) as bundle:
            if bundle.testzip():raise RuntimeError("ZIP integrity check failed")
        print(f"CW_P15_RELEASE_OK {output} sha256={digest(output)} size={output.stat().st_size}")
if __name__=="__main__":main()
