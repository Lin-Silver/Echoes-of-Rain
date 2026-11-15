"""Verify the official Godot export templates archive and install ONLY the
Web templates for the matching editor version.

Usage: python -I tools/install_web_templates.py <templates.tpz> <SHA512-SUMS.txt>
Installs into %APPDATA%/Godot/export_templates/4.7.2.stable/
"""
import hashlib
import os
import sys
import zipfile
from pathlib import Path

VERSION_DIR = "4.7.2.stable"
NAME = "Godot_v4.7.2-stable_export_templates.tpz"
WANTED = {"web_nothreads_release.zip", "web_nothreads_debug.zip", "web_release.zip", "web_debug.zip", "version.txt"}


def main():
    tpz, sums = Path(sys.argv[1]), Path(sys.argv[2])
    expected = None
    for line in sums.read_text(encoding="utf-8").splitlines():
        parts = line.split()
        if len(parts) == 2 and parts[1].lstrip("*") == NAME:
            expected = parts[0].lower()
    if not expected:
        sys.exit("No checksum for %s in %s" % (NAME, sums))
    h = hashlib.sha512()
    with tpz.open("rb") as f:
        for chunk in iter(lambda: f.read(1 << 20), b""):
            h.update(chunk)
    actual = h.hexdigest()
    print("sha512 expected", expected[:16], "actual", actual[:16])
    if actual != expected:
        sys.exit("CHECKSUM MISMATCH - not installing")
    dest = Path(os.environ["APPDATA"]) / "Godot" / "export_templates" / VERSION_DIR
    dest.mkdir(parents=True, exist_ok=True)
    with zipfile.ZipFile(tpz) as z:
        for info in z.infolist():
            name = Path(info.filename).name
            if name in WANTED and not info.is_dir():
                target = dest / name
                with z.open(info) as src, target.open("wb") as out:
                    out.write(src.read())
                print("installed", target, target.stat().st_size)
    print("version.txt:", (dest / "version.txt").read_text().strip())


if __name__ == "__main__":
    main()
