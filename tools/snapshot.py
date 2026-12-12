#!/usr/bin/env python3
"""The inputs of the pipeline as one archive, with hashes.

  python3 -I tools/snapshot.py --pack            .cache → dist/snapshot-<date>.tar.gz and
                                                  data/snapshot.json (sha256 of every file
                                                  and of the archive)
  python3 -I tools/snapshot.py --unpack FILE     check FILE against data/snapshot.json and
                                                  extract it into .cache
  python3 -I tools/snapshot.py --verify          check .cache against data/snapshot.json

The generators read only the cache: the Fedlex XML of every version and language
(.cache/fedlex), the SR index (.cache/sr-index.json), FINMA's circulars and their index
(.cache/finma) and the consultation drafts (.cache/proposed). The Basel Framework PDF
(.cache/bis) is read only when its registry is rebuilt (tools/basel_refs.py --fetch) and
is left out. With the snapshot unpacked, tools/pipeline.sh rebuilds every generated file
without the network, so CI can regenerate them and compare them with the committed ones.

The archive is reproducible: files in sorted order, owner and dates zeroed, gzip without
a timestamp. The same cache gives the same archive, byte for byte.
"""
import datetime, gzip, hashlib, io, json, pathlib, sys, tarfile

ROOT = pathlib.Path(__file__).resolve().parent.parent
CACHE = ROOT / ".cache"
MANIFEST = ROOT / "data" / "snapshot.json"
LEAVE_OUT = ("bis/",)


def sha(b):
    return hashlib.sha256(b).hexdigest()


def files():
    return [p for p in sorted(CACHE.rglob("*")) if p.is_file()
            and not str(p.relative_to(CACHE)).startswith(LEAVE_OUT)]


def pack():
    buf = io.BytesIO()
    listing = {}
    with tarfile.open(fileobj=buf, mode="w", format=tarfile.PAX_FORMAT) as tar:
        for p in files():
            rel = str(p.relative_to(CACHE))
            data = p.read_bytes()
            listing[rel] = sha(data)
            info = tarfile.TarInfo(rel)
            info.size, info.mtime, info.mode = len(data), 0, 0o644
            info.uid = info.gid = 0
            info.uname = info.gname = ""
            tar.addfile(info, io.BytesIO(data))
    raw = buf.getvalue()
    gz = io.BytesIO()
    with gzip.GzipFile(fileobj=gz, mode="wb", mtime=0, compresslevel=9) as z:
        z.write(raw)
    out = ROOT / "dist" / f"snapshot-{datetime.date.today().isoformat()}.tar.gz"
    out.parent.mkdir(exist_ok=True)
    out.write_bytes(gz.getvalue())
    old = json.loads(MANIFEST.read_text()) if MANIFEST.exists() else {}
    MANIFEST.write_text(json.dumps({
        "archive": out.name, "sha256": sha(gz.getvalue()), "bytes": len(gz.getvalue()),
        # Where the archive is published (a release asset); set when it is uploaded.
        "url": old.get("url", "") if old.get("sha256") == sha(gz.getvalue()) else "",
        "files": listing}, indent=1, sort_keys=True) + "\n")
    print(f"snapshot: {len(listing)} files, {sum(p.stat().st_size for p in files()) >> 20} MB → "
          f"{out.relative_to(ROOT)} ({len(gz.getvalue()) >> 20} MB, sha256 {sha(gz.getvalue())[:16]}…)")


def verify_dir():
    want = json.loads(MANIFEST.read_text())["files"]
    have = {str(p.relative_to(CACHE)): sha(p.read_bytes()) for p in files()}
    missing = sorted(k for k in want if k not in have)
    changed = sorted(k for k in want if k in have and have[k] != want[k])
    for k in missing[:20]:
        print(f"snapshot: missing {k}")
    for k in changed[:20]:
        print(f"snapshot: differs {k}")
    print(f"snapshot: {len(want)} files expected; {len(missing)} missing, {len(changed)} differ, "
          f"{len(set(have) - set(want))} not in the snapshot")
    return not missing and not changed


def unpack(path):
    m = json.loads(MANIFEST.read_text())
    data = pathlib.Path(path).read_bytes()
    if sha(data) != m["sha256"]:
        raise SystemExit(f"snapshot: {path} has sha256 {sha(data)}, data/snapshot.json says {m['sha256']}")
    CACHE.mkdir(exist_ok=True)
    with tarfile.open(fileobj=io.BytesIO(data), mode="r:gz") as tar:
        for info in tar.getmembers():
            target = (CACHE / info.name).resolve()
            if not info.isfile() or not target.is_relative_to(CACHE.resolve()):
                raise SystemExit(f"snapshot: refusing {info.name}")
            body = tar.extractfile(info).read()
            if sha(body) != m["files"].get(info.name):
                raise SystemExit(f"snapshot: {info.name} does not match its hash")
            target.parent.mkdir(parents=True, exist_ok=True)
            target.write_bytes(body)
    print(f"snapshot: {len(m['files'])} files unpacked into .cache")


def main(argv):
    if "--pack" in argv:
        pack()
    elif "--unpack" in argv:
        unpack(argv[argv.index("--unpack") + 1])
    elif "--verify" in argv:
        sys.exit(0 if verify_dir() else 1)
    else:
        print(__doc__)


if __name__ == "__main__":
    main(sys.argv[1:])
