"""Inventory tracked client assets and verify duplicated world data."""
import argparse
import csv
import hashlib
import json
import subprocess
from collections import Counter
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
KINDS = {
    ".glb": "model", ".png": "texture", ".svg": "texture",
    ".ogg": "audio", ".mp3": "audio", ".wav": "audio", ".ttf": "font",
}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--csv", type=Path, help="Write the runtime asset inventory to this path")
    args = parser.parse_args()

    tracked = subprocess.check_output(["git", "ls-files", "-z", "client"], cwd=ROOT)
    rows = []
    counts, sizes = Counter(), Counter()
    for raw in tracked.decode().split("\0"):
        path = Path(raw)
        kind = KINDS.get(path.suffix.lower())
        if kind is None:
            continue
        content = (ROOT / path).read_bytes()
        rows.append((path.as_posix(), kind, len(content), hashlib.sha256(content).hexdigest()))
        counts[kind] += 1
        sizes[kind] += len(content)

    region_manifest = ROOT / "client/world/regions.json"
    districts = json.loads(region_manifest.read_text(encoding="utf-8"))["districts"]
    mirror_files = {
        "auth": ("buildings", "items", "recipes", "stations"),
        "world": ("collision", "forest_collision", "prado_collision", "rust_collision",
                  "npcs", "regions", "resources", "voyage", "shore_access", *(d["id"] + "_collision" for d in districts)),
    }
    mirrors = []
    for folder, names in mirror_files.items():
        for name in names:
            filename = name + ".json"
            server = ROOT / "server/internal" / folder / filename
            local = ROOT / "client/world" / filename
            if not server.is_file() or not local.is_file():
                raise SystemExit(f"Missing catalog copy: {server.relative_to(ROOT)} or {local.relative_to(ROOT)}")
            if json.loads(server.read_text(encoding="utf-8")) != json.loads(local.read_text(encoding="utf-8")):
                raise SystemExit(f"Catalog mismatch: {server.relative_to(ROOT)} and {local.relative_to(ROOT)}")
            mirrors.append(filename)
    if not rows:
        raise SystemExit("Incomplete checkout: client assets and server catalogs are required.")
    if args.csv:
        with args.csv.open("w", newline="", encoding="utf-8") as output:
            writer = csv.writer(output, lineterminator="\n")
            writer.writerow(("path", "kind", "bytes", "sha256"))
            writer.writerows(rows)
    print(json.dumps({"counts": counts, "bytes": sizes, "mirrors": mirrors}, ensure_ascii=False))


if __name__ == "__main__":
    main()
