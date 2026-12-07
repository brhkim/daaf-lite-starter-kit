#!/usr/bin/env bash
# build_release.sh: build the daaf-lite-starter-kit release archive from kit/.
#
# Usage:
#   bash dev/build_release.sh <version> [--out DIR] [--date YYYY-MM-DD] [--dry-run]
#
#   <version>   a tag such as v0.1.0 or v0.1.0-rc.1
#   --out DIR   where to write the archive (default: the project's out/ folder two levels above the repository,
#               when that project folder holds DECISIONS.md; otherwise --out is required)
#   --date      the date written into KIT_VERSION.txt and every archive timestamp (default: today, UTC).
#               Rebuilding with the same kit/, version and date gives the same archive on the same machine.
#   --dry-run   check kit/ and list what would be packed; write nothing
#
# Writes to the output folder:
#   daaf-lite-starter-kit-<version>.zip      one top folder daaf-lite-starter-kit/ holding kit/ plus
#                                            KIT_VERSION.txt and MANIFEST.sha256; entries sorted; LF only
#   SHA256SUMS.txt                           "<sha256>  daaf-lite-starter-kit-<version>.zip"
#   YYYY-MM-DD<letter>-daaf-lite-starter-kit-<version>.zip   a letter-versioned copy for the local record
# and prints the archive's SHA-256 and file count, the two values INSTALL_FOR_AGENTS.md and UPDATE_FOR_AGENTS.md
# need.
#
# Needs bash and python3 (3.8 or later, standard library only). Installs nothing. Nothing from dev/ is packed:
# the archive is built from kit/ alone. Exit codes: 0 built (or dry run passed), 1 a check failed, 2 bad usage.

# §§ PREAMBLE
set -euo pipefail

usage() {
  sed -n '2,23p' "$0" | sed 's/^# \{0,1\}//'
}

# §§ ARGUMENTS
version=""
out_dir=""
build_date=""
dry_run=0
while [ "$#" -gt 0 ]; do
  case "$1" in
    --out) [ "$#" -ge 2 ] || { echo "build_release: --out needs a folder" >&2; exit 2; }; out_dir="$2"; shift 2 ;;
    --date) [ "$#" -ge 2 ] || { echo "build_release: --date needs YYYY-MM-DD" >&2; exit 2; }; build_date="$2"; shift 2 ;;
    --dry-run) dry_run=1; shift ;;
    -h|--help) usage; exit 0 ;;
    -*) echo "build_release: unknown option $1" >&2; usage >&2; exit 2 ;;
    *) if [ -n "$version" ]; then echo "build_release: one version only" >&2; exit 2; fi; version="$1"; shift ;;
  esac
done

if [ -z "$version" ]; then
  usage >&2
  exit 2
fi
if ! printf '%s\n' "$version" | grep -Eq '^v[0-9]+\.[0-9]+\.[0-9]+(-rc\.[0-9]+)?$'; then
  echo "build_release: version must look like v0.1.0 or v0.1.0-rc.1 (got '$version')" >&2
  exit 2
fi
if [ -z "$build_date" ]; then
  build_date=$(date -u +%Y-%m-%d)
fi
if ! printf '%s\n' "$build_date" | grep -Eq '^[0-9]{4}-[0-9]{2}-[0-9]{2}$'; then
  echo "build_release: --date must be YYYY-MM-DD (got '$build_date')" >&2
  exit 2
fi

# §§ PATHS
script_dir=$(cd "$(dirname "$0")" && pwd -P)
repo_root=$(cd "$script_dir/.." && pwd -P)
kit_dir="$repo_root/kit"
if [ ! -d "$kit_dir" ]; then
  echo "build_release: no kit/ folder at $kit_dir" >&2
  exit 1
fi
if [ -z "$out_dir" ]; then
  project_dir=$(cd "$repo_root/../.." && pwd -P)
  if [ -f "$project_dir/DECISIONS.md" ]; then
    out_dir="$project_dir/out"
  else
    echo "build_release: pass --out DIR (no project folder with DECISIONS.md two levels above the repository)" >&2
    exit 2
  fi
fi
if ! command -v python3 >/dev/null 2>&1; then
  echo "build_release: python3 is needed (standard library only)" >&2
  exit 1
fi

# §§ BUILD (embedded Python, standard library only)
python3 - "$kit_dir" "$out_dir" "$version" "$build_date" "$dry_run" <<'PY'
import hashlib
import os
import stat
import sys
import zipfile

kit_dir, out_dir, version, build_date, dry_run = sys.argv[1:6]
dry_run = dry_run == "1"
TOP = "daaf-lite-starter-kit"
ZIP_NAME = f"{TOP}-{version}.zip"
GENERATED = ("KIT_VERSION.txt", "MANIFEST.sha256")
# Files that must never ship: personal settings, test leftovers, files the build generates.
REFUSED = {
    ".claude/settings.local.json", "CLAUDE.local.md", "AGENTS.md", ".mcp.json", ".gitignore",
    "KIT_VERSION.txt", "MANIFEST.sha256",
}
# Prefix matches: a kit folder that went through a test update (its temporary folder _daaf_lite_update/ and
# its _update_backup_YYYY-MM-DD/ folders) can never be packed.
REFUSED_DIRS = (".github/", ".claude/hooks/tests/fixture/", "_parked_skills/", ".git/", "_daaf_lite_update/",
                "_update_backup_")
# Operating-system clutter: skipped with a note, never packed.
JUNK_NAMES = {".DS_Store", "Thumbs.db", "desktop.ini"}
JUNK_SUFFIXES = (".pyc", ".swp", "~")
JUNK_DIRS = ("__pycache__",)

problems = []
skipped = []
files = []  # relative posix paths

# §§ COLLECT
for root, dirs, names in os.walk(kit_dir, followlinks=False):
    dirs.sort()
    rel_root = os.path.relpath(root, kit_dir)
    rel_root = "" if rel_root == "." else rel_root.replace(os.sep, "/") + "/"
    for d in list(dirs):
        full = os.path.join(root, d)
        if os.path.islink(full):
            problems.append(f"symbolic link (not allowed): {rel_root}{d}")
            dirs.remove(d)
        elif d in JUNK_DIRS:
            skipped.append(rel_root + d + "/")
            dirs.remove(d)
    for n in sorted(names):
        rel = rel_root + n
        full = os.path.join(root, n)
        if os.path.islink(full):
            problems.append(f"symbolic link (not allowed): {rel}")
            continue
        if n in JUNK_NAMES or n.endswith(JUNK_SUFFIXES):
            skipped.append(rel)
            continue
        if rel in REFUSED or any(rel.startswith(p) for p in REFUSED_DIRS):
            problems.append(f"must not ship (remove it from kit/): {rel}")
            continue
        if not stat.S_ISREG(os.lstat(full).st_mode):
            problems.append(f"not a regular file: {rel}")
            continue
        files.append(rel)

# §§ CHECKS
for required in ("CLAUDE.md", ".claude/settings.json"):
    if required not in files:
        problems.append(f"missing from kit/: {required}")

contents = {}
for rel in files:
    with open(os.path.join(kit_dir, rel), "rb") as fh:
        data = fh.read()
    contents[rel] = data
    if b"\0" not in data and b"\r" in data:
        problems.append(f"CR (Windows) line endings; convert to LF: {rel}")

if problems:
    print("build_release: kit/ is not ready:", file=sys.stderr)
    for p in problems:
        print("  - " + p, file=sys.stderr)
    sys.exit(1)

# §§ GENERATED_FILES
kit_version = f"{TOP} {version} ({build_date})\n".encode("ascii")
contents["KIT_VERSION.txt"] = kit_version
manifest_paths = sorted(list(contents.keys()))  # every file except MANIFEST.sha256 itself
manifest = "".join(
    f"{hashlib.sha256(contents[p]).hexdigest()}  {p}\n" for p in manifest_paths
).encode("utf-8")
contents["MANIFEST.sha256"] = manifest
all_files = sorted(contents.keys())
file_count = len(all_files)

dirs = set()
for rel in all_files:
    parts = rel.split("/")[:-1]
    for i in range(1, len(parts) + 1):
        dirs.add("/".join(parts[:i]) + "/")

if skipped:
    print("Skipped (operating-system clutter, not packed):")
    for s in skipped:
        print("  " + s)

if dry_run:
    print(f"Dry run: {ZIP_NAME} would hold {file_count} files under {TOP}/ "
          f"({len(files)} from kit/ plus KIT_VERSION.txt and MANIFEST.sha256):")
    for rel in all_files:
        print(f"  {len(contents[rel]):>8}  {TOP}/{rel}")
    print("Nothing was written.")
    sys.exit(0)

# §§ WRITE_ZIP
y, m, d = (int(x) for x in build_date.split("-"))
stamp = (y, m, d, 0, 0, 0)
os.makedirs(out_dir, exist_ok=True)
zip_path = os.path.join(out_dir, ZIP_NAME)
old_hash = None
if os.path.exists(zip_path):
    with open(zip_path, "rb") as fh:
        old_hash = hashlib.sha256(fh.read()).hexdigest()
tmp_path = zip_path + ".part"

entries = [TOP + "/"] + [TOP + "/" + p for p in sorted(dirs)] + [TOP + "/" + p for p in all_files]
entries = sorted(set(entries))
with zipfile.ZipFile(tmp_path, "w") as zf:
    for name in entries:
        info = zipfile.ZipInfo(name, date_time=stamp)
        info.create_system = 3  # Unix, so the mode bits below are read
        if name.endswith("/"):
            info.external_attr = (0o40755 << 16) | 0x10
            info.compress_type = zipfile.ZIP_STORED
            zf.writestr(info, b"")
        else:
            info.external_attr = 0o100644 << 16  # never executable: nothing relies on executable bits
            info.compress_type = zipfile.ZIP_DEFLATED
            zf.writestr(info, contents[name[len(TOP) + 1:]], compresslevel=9)
os.replace(tmp_path, zip_path)

with open(zip_path, "rb") as fh:
    zip_bytes = fh.read()
sha = hashlib.sha256(zip_bytes).hexdigest()
with open(os.path.join(out_dir, "SHA256SUMS.txt"), "w", encoding="ascii", newline="\n") as fh:
    fh.write(f"{sha}  {ZIP_NAME}\n")

# §§ LETTER_COPY (the local record; never overwrites an earlier copy)
def letters():
    alphabet = "abcdefghijklmnopqrstuvwxyz"
    for a in alphabet:
        yield a
    for a in alphabet:
        for b in alphabet:
            yield a + b

import datetime
today = datetime.date.today().isoformat()
for letter in letters():
    copy_name = f"{today}{letter}-{ZIP_NAME}"
    copy_path = os.path.join(out_dir, copy_name)
    if not os.path.exists(copy_path):
        with open(copy_path, "wb") as fh:
            fh.write(zip_bytes)
        break

# §§ REPORT
print(f"Built {zip_path}")
print(f"  local record copy: {copy_path}")
print(f"  SHA256SUMS.txt:    {os.path.join(out_dir, 'SHA256SUMS.txt')}")
print()
print(f"Version:        {version}")
print(f"SHA-256:        {sha}")
print(f"Files in kit:   {file_count}   (MANIFEST.sha256 lines {file_count - 1}, plus the manifest itself)")
print()
print("Put these two values into INSTALL_FOR_AGENTS.md and UPDATE_FOR_AGENTS.md (the 'Current release' blocks")
print("and every copy of the hash in their commands), add the release to dev/releases.tsv after publishing,")
print("then run: bash dev/check_kit.sh")
if old_hash and old_hash != sha:
    print()
    print(f"NOTE: {ZIP_NAME} already existed in the output folder with a different SHA-256 ({old_hash}).")
    print("If that earlier file was already published under this tag, do not upload this one: build a new version.")
PY
