"""Build the V3 installer with a verified game snapshot for API outages."""
import argparse
import base64
import hashlib
import io
import json
from pathlib import Path
import subprocess
import textwrap
import zipfile

ROOT = Path(__file__).resolve().parents[2]
LAUNCHER = ROOT / "tools" / "launcher"


def git(*args):
    return subprocess.check_output(["git", *args], cwd=ROOT).decode("utf-8")


def write_recovery(ref):
    commit = git("rev-parse", "--verify", f"{ref}^{{commit}}").strip()
    ancestors = git("rev-list", f"{commit}^@").splitlines()
    tracked = git("ls-tree", "-rz", commit, "--", "client", "server", "shared", "migrations", "tools/launch.ps1")
    tree = []
    for entry in tracked.split("\0"):
        if not entry:
            continue
        metadata, path = entry.split("\t", 1)
        mode, kind, sha = metadata.split()
        if kind != "blob" or mode not in ("100644", "100755"):
            raise ValueError(f"Invalid recovery entry: {path}")
        source = ROOT / path
        data = source.read_bytes() if source.is_file() and not source.is_symlink() else b""
        actual = hashlib.sha1(f"blob {len(data)}\0".encode() + data).hexdigest()
        size = len(data) if actual == sha else int(git("cat-file", "-s", sha))
        tree.append(dict(path=path, mode=mode, type=kind, sha=sha, size=size))
    manifest = dict(commit=commit, ancestors=ancestors, tree=tree)
    (LAUNCHER / "recovery.json").write_text(
        json.dumps(manifest, separators=(",", ":")) + "\n", encoding="utf-8"
    )


def write_installer():
    installer = LAUNCHER / "Instalar-Launcher-V3.bat"
    lines = installer.read_text(encoding="ascii").splitlines()
    start = next(i for i, line in enumerate(lines) if line.startswith("::CW64 "))
    header = lines[:start]
    existing = base64.b64decode("".join(line[7:] for line in lines[start:]))
    with zipfile.ZipFile(io.BytesIO(existing)) as old:
        paths = old.namelist()
    recovery = "tools/launcher/recovery.json"
    if recovery not in paths:
        paths.append(recovery)
        header = [
            line.replace("'tools/launcher/process-runner.ps1');",
                         "'tools/launcher/process-runner.ps1','tools/launcher/recovery.json');")
            for line in header
        ]
    package = io.BytesIO()
    with zipfile.ZipFile(package, "w") as archive:
        for path in paths:
            archive.writestr(zipfile.ZipInfo(path), (ROOT / path).read_bytes(), compress_type=zipfile.ZIP_DEFLATED)
    encoded = base64.b64encode(package.getvalue()).decode("ascii")
    payload = [f"::CW64 {chunk}" for chunk in textwrap.wrap(encoded, 120)]
    installer.write_bytes(("\r\n".join(header + payload) + "\r\n").encode("ascii"))


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("ref", help="Tested game commit to embed")
    write_recovery(parser.parse_args().ref)
    write_installer()
