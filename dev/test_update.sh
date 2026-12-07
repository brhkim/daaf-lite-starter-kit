#!/usr/bin/env bash
# test_update.sh: the scripted test of UPDATE_FOR_AGENTS.md (update design, section 7.1).
#
# Usage:
#   bash dev/test_update.sh [--base-zip PATH] [--scenario A|B|all] [--keep] [--work DIR]
#                           [--emit-fixture DIR] [--bash PATH]
#
#   --base-zip PATH    the previous release's zip (default: the project's out/daaf-lite-starter-kit-<version>.zip,
#                      where <version> is the last row of dev/releases.tsv that is not the current release)
#   --scenario         A: a synthetic next release with exact expectations; B: the real kit/ built as the new
#                      release, checked for invariants only; all (default): both
#   --keep             keep the fixtures (by default they are deleted at the end)
#   --work DIR         where to build the fixtures (default: a new folder dev/.test_update_*; DIR must not exist)
#   --emit-fixture DIR also write DIR/update_fixture_A.zip, the scenario A fixture for dev/test_update.ps1 on
#                      Windows (the customized kit, both release zips, the expected groups, the decisions and the
#                      results of the simulated step 16)
#   --bash PATH        the bash that runs the document's commands and the guards (on a Mac: /bin/bash)
#
# How it works: it reads every command from UPDATE_FOR_AGENTS.md itself (each pair of blocks follows a
# "<!-- cmd: NAME -->" comment), fills in the placeholders, and runs the Bash commands in order on a fixture: the
# base release, installed and customized the way a real team would. Step 16 (Claude's Edit tool) is SIMULATED
# here by a small Python helper; the real Edit behavior is tested by an agent dry run and on the laptops. Before
# each command, the command is also sent, as Claude Code sends it, to the base release's guard.sh and to the new
# one in kit/: both must have no opinion, except that they must ask before step 21 deletes the temporary folder.
#
# Prints one line per check (PASS or FAIL, with the scenario), then a TOTAL line. Exit code: 0 when nothing
# failed, 1 when a check failed, 2 for bad usage or missing inputs. It writes only inside its work folder, which
# it deletes unless --keep is given. Needs bash, python3 (standard library), shasum, unzip (or ditto), cmp, diff.

# §§ PREAMBLE
set -uo pipefail
if ! command -v python3 >/dev/null 2>&1; then
  echo "test_update: python3 is needed (standard library only)" >&2
  exit 2
fi
script_dir=$(cd "$(dirname "$0")" && pwd -P)
repo_root=$(cd "$script_dir/.." && pwd -P)

# §§ HARNESS (embedded Python, standard library only)
python3 - "$repo_root" "$@" <<'PY'
import difflib
import hashlib
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
import time
import zipfile

# §§ ARGUMENTS
repo = sys.argv[1]
argv = sys.argv[2:]
opts = {"base_zip": "", "scenario": "all", "keep": False, "work": "", "emit": "", "bash": "bash"}
i = 0
while i < len(argv):
    a = argv[i]
    if a in ("--base-zip", "--scenario", "--work", "--emit-fixture", "--bash"):
        if i + 1 >= len(argv):
            print(f"test_update: {a} needs a value", file=sys.stderr); sys.exit(2)
        key = {"--base-zip": "base_zip", "--scenario": "scenario", "--work": "work",
               "--emit-fixture": "emit", "--bash": "bash"}[a]
        opts[key] = argv[i + 1]; i += 2
    elif a == "--keep":
        opts["keep"] = True; i += 1
    elif a in ("-h", "--help"):
        with open(os.path.join(repo, "dev", "test_update.sh")) as fh:
            for line in fh.read().splitlines()[1:28]:
                print(line[2:] if line.startswith("# ") else line.lstrip("#"))
        sys.exit(0)
    else:
        print(f"test_update: unknown argument {a}", file=sys.stderr); sys.exit(2)
if opts["scenario"] not in ("A", "B", "all"):
    print("test_update: --scenario must be A, B or all", file=sys.stderr); sys.exit(2)

DEV = os.path.join(repo, "dev")
KIT_SRC = os.path.join(repo, "kit")
DOC = os.path.join(repo, "UPDATE_FOR_AGENTS.md")
TOP = "daaf-lite-starter-kit"
BASH = opts["bash"]
R_PACK = ["tidyverse", "ggplot2", "fixest", "r-stats", "tidymodels"]
STAGE = "_daaf_lite_update"

results = []
def res(status, sid, msg):
    results.append(status)
    print(f"{status:<4} {sid}: {msg}", flush=True)

def check(cond, sid, msg, detail=""):
    if cond:
        res("PASS", sid, msg)
    else:
        res("FAIL", sid, msg + (("\n      " + detail.strip().replace("\n", "\n      ")) if detail else ""))
    return cond

# §§ FILE_HELPERS
def rb(p):
    with open(p, "rb") as fh:
        return fh.read()
def wb(p, data):
    os.makedirs(os.path.dirname(p) or ".", exist_ok=True)
    with open(p, "wb") as fh:
        fh.write(data)
def rt(p):
    return rb(p).decode("utf-8")
def wt(p, text):
    wb(p, text.encode("utf-8"))
def sha(data):
    return hashlib.sha256(data).hexdigest()

def snapshot(root, skip_prefixes=()):
    """rel path -> sha256 for every regular file; symbolic links -> 'LINK:<target>' (not followed)."""
    snap = {}
    for dirpath, dirs, files in os.walk(root, followlinks=False):
        rel_dir = os.path.relpath(dirpath, root).replace(os.sep, "/")
        rel_dir = "" if rel_dir == "." else rel_dir + "/"
        for d in list(dirs):
            full = os.path.join(dirpath, d)
            if os.path.islink(full):
                snap[rel_dir + d] = "LINK:" + os.readlink(full)
                dirs.remove(d)
            elif any((rel_dir + d + "/").startswith(s) for s in skip_prefixes):
                dirs.remove(d)
        for f in files:
            rel = rel_dir + f
            if any(rel.startswith(s) for s in skip_prefixes):
                continue
            full = os.path.join(dirpath, f)
            snap[rel] = ("LINK:" + os.readlink(full)) if os.path.islink(full) else sha(rb(full))
    return snap

def unzip(zp, dest):
    with zipfile.ZipFile(zp) as zf:
        zf.extractall(dest)

def manifest(path):
    out = {}
    for line in rt(path).splitlines():
        if len(line) > 66:
            out[line[66:]] = line[:64]
    return out

# §§ THE_DOCUMENT
if not os.path.isfile(DOC):
    print(f"test_update: no {DOC}", file=sys.stderr); sys.exit(2)
doc = rt(DOC)
CMDS = {}
for m in re.finditer(r"<!-- cmd: ([a-z0-9-]+) -->\s*((?:```(?:bash|powershell)\n.*?```\s*)+)", doc, re.S):
    for lang, body in re.findall(r"```(bash|powershell)\n(.*?)```", m.group(2), re.S):
        lines = [l for l in body.splitlines() if l.strip()]
        if len(lines) != 1:
            print(f"test_update: command {m.group(1)} ({lang}) is not one line", file=sys.stderr); sys.exit(2)
        CMDS.setdefault(m.group(1), {})["bash" if lang == "bash" else "ps"] = lines[0]
NEEDED = ["save", "save-local", "check-kit", "download", "download-local", "fingerprints", "unpack", "unpack-unzip",
          "check-releases", "hash-files", "classify", "claude-md", "compare", "backup", "copy-ordinary",
          "copy-protection", "settings-parse", "move-removed", "version-files", "check-update", "check-claude-md",
          "delete-temp", "restore", "check-protection", "restore-protection", "guard-parse", "undo-version-files"]
missing = [n for n in NEEDED if "bash" not in CMDS.get(n, {})]
if missing:
    print(f"test_update: UPDATE_FOR_AGENTS.md lacks the Bash command(s) {missing}", file=sys.stderr); sys.exit(2)
def doc_value(label):
    m = re.search(r"\*\*" + re.escape(label) + r":\*\* `([^`]*)`", doc)
    return m.group(1) if m else ""
CUR_VERSION = doc_value("Version")
CUR_SHA = doc_value("SHA-256")
def table_rows(heading):
    sec = doc.split("## " + heading, 1)
    if len(sec) < 2:
        return []
    rows = []
    for line in sec[1].split("\n## ", 1)[0].splitlines():
        if line.startswith("|") and not line.startswith("|---"):
            rows.append([c.strip().strip("`") for c in line.strip().strip("|").split("|")])
    return rows[1:]
EARLIER = {r[0]: r for r in table_rows("Earlier releases")}
TS_CHANGES = {r[0]: r for r in table_rows("Team settings changes since earlier versions")}

# §§ BASE_RELEASE
releases = []
rel_path = os.path.join(DEV, "releases.tsv")
if os.path.isfile(rel_path):
    for line in rt(rel_path).splitlines():
        if line.strip() and not line.startswith("#"):
            releases.append(line.split("\t"))
prev = [r for r in releases if r[0] != CUR_VERSION]
if not prev:
    print("test_update: dev/releases.tsv names no release before the current one", file=sys.stderr); sys.exit(2)
BASE_VERSION, _, BASE_SHA, BASE_COUNT = prev[-1][:4]
base_zip = opts["base_zip"]
if not base_zip:
    base_zip = os.path.join(os.path.dirname(os.path.dirname(repo)), "out", f"{TOP}-{BASE_VERSION}.zip")
if not os.path.isfile(base_zip):
    print(f"test_update: no base release zip at {base_zip} (pass --base-zip)", file=sys.stderr); sys.exit(2)
base_zip = os.path.realpath(base_zip)
check(sha(rb(base_zip)) == BASE_SHA, "setup", f"the base zip is the published {BASE_VERSION} (SHA-256 as in dev/releases.tsv)")
check(BASE_VERSION in EARLIER and EARLIER[BASE_VERSION][2] == BASE_SHA, "setup",
      f"UPDATE_FOR_AGENTS.md 'Earlier releases' lists {BASE_VERSION} with its SHA-256")

# §§ WORK_FOLDER
if opts["work"]:
    work = os.path.realpath(opts["work"])
    if os.path.exists(work):
        print(f"test_update: --work {work} already exists", file=sys.stderr); sys.exit(2)
    os.makedirs(work)
else:
    work = os.path.realpath(tempfile.mkdtemp(prefix=".test_update_", dir=DEV))

# §§ RUNNING_COMMANDS
GUARDS = {}  # name -> guard.sh path (with its guard.awk and protected-paths.txt beside it)
def make_guard_dir(name, hooks_dir, extra_lines):
    d = os.path.join(work, "guards", name)
    os.makedirs(d, exist_ok=True)
    for f in ("guard.sh", "guard.awk", "protected-paths.txt"):
        shutil.copyfile(os.path.join(hooks_dir, f), os.path.join(d, f))
    with open(os.path.join(d, "protected-paths.txt"), "ab") as fh:
        fh.write(("\n".join(extra_lines) + "\n").encode())
    GUARDS[name] = os.path.join(d, "guard.sh")

def guard_decision(guard, cmd, cwd):
    payload = json.dumps({"session_id": "test", "hook_event_name": "PreToolUse", "tool_name": "Bash",
                          "tool_input": {"command": cmd}, "cwd": cwd})
    r = subprocess.run([BASH, guard], input=payload, cwd=cwd, capture_output=True, text=True, timeout=60)
    if r.returncode == 2:
        return "deny"
    if r.returncode == 0 and not r.stdout.strip():
        return "none"
    if r.returncode == 0 and '"permissionDecision":"ask"' in r.stdout:
        return "ask"
    return f"error (exit {r.returncode}: {r.stdout.strip()[:120]} {r.stderr.strip()[:120]})"

guard_log = []  # (scenario, command name, guard name, decision, expected)
def fill(name, values):
    cmd = CMDS[name]["bash"]
    for k in ("PENDING_SHA256", "BASE_SHA256", "BASE_VERSION", "NEW_ZIP_PATH", "BASE_ZIP_PATH", "DOC_PATH",
              "BACKUP_FOLDER"):
        if k in values:
            cmd = cmd.replace(k, values[k])
    if CUR_SHA and re.fullmatch(r"[0-9a-f]{64}", CUR_SHA) and "NEW_SHA" in values:
        cmd = cmd.replace(CUR_SHA, values["NEW_SHA"])
    return cmd

def run(scn, name, cwd, values, guards=True, expect_guard="none"):
    cmd = fill(name, values)
    if guards:
        for g, path in GUARDS.items():
            guard_log.append((scn, name, g, guard_decision(path, cmd, cwd), expect_guard))
    r = subprocess.run([BASH, "-c", cmd], cwd=cwd, capture_output=True, text=True, timeout=600)
    return r.stdout + r.stderr

def run_split(scn, name, cwd, values, guards=False):
    """As run(), but returns (stdout, stderr) separately."""
    cmd = fill(name, values)
    if guards:
        for g, path in GUARDS.items():
            guard_log.append((scn, name, g, guard_decision(path, cmd, cwd), "none"))
    r = subprocess.run([BASH, "-c", cmd], cwd=cwd, capture_output=True, text=True, timeout=600)
    return r.stdout, r.stderr

def copy_kit(kit, name):
    """A copy of the kit folder (links kept as links) beside it, for a check that changes or breaks something."""
    d = os.path.join(os.path.dirname(kit), name)
    shutil.copytree(kit, d, symlinks=True)
    return d

def edit_settings(path, fn):
    st = json.loads(rt(path))
    fn(st)
    wt(path, json.dumps(st, indent=2) + "\n")

def lines_of(out):
    return [l for l in out.splitlines() if l.strip()]

# §§ TEAM_SETTINGS (the per-key merge of UPDATE_FOR_AGENTS.md, "Special files": a SIMULATION of Claude's Edit)
ENTRY = re.compile(r"^\s*- (\([a-z]\) )?\*\*")
END_MARK = '**If "Set up" says "not yet"**'
def split_claude(text):
    lines = text.replace("\r", "").split("\n")
    s, before, block, after = 0, [], [], []
    for l in lines:
        if s == 0 and l == "## Team settings":
            s = 1
        if s == 1 and l.startswith(END_MARK):
            s = 2
        (before if s == 0 else block if s == 1 else after).append(l)
    return before, block, after, s == 2

def units(block):
    out, cur = [], None
    for l in block:
        if l.strip() == "" or l.startswith("## "):
            if cur: out.append(cur); cur = None
            out.append([None, [l]]); continue
        if ENTRY.match(l):
            if cur: out.append(cur)
            cur = [re.search(r"\*\*(.+?)\*\*", l).group(1).strip(), [l]]; continue
        if cur: cur[1].append(l)
        else: cur = ["#paragraph", [l]]
    if cur: out.append(cur)
    return out

def keyed(us):
    return {k: v for k, v in us if k}

def merge_block(user, base, new, renamed=None, removed=()):
    renamed = renamed or {}
    U, B, N = keyed(units(user)), keyed(units(base)), keyed(units(new))
    back = {v: k for k, v in renamed.items()}
    extras, prev = {}, None  # the user's own entries, by the key they followed
    for k, v in units(user):
        if k and k not in B and k not in N and k not in back:
            extras.setdefault(prev, []).append(v)
        elif k:
            prev = k
    out, notes = [], []
    for k, v in units(new):
        if not k:
            out += v; continue
        ok = back.get(k, k)
        if ok in B:
            u = U.get(ok)
            if u is None or u == B[ok]:
                out += v
            elif ok != k:
                out += [u[0].replace("**" + ok + "**", "**" + k + "**", 1)] + u[1:]; notes.append(("renamed", k))
            else:
                out += u
                if N[k] != B[ok]: notes.append(("reworded", k))
        else:
            out += U.get(k, v); notes.append(("new", k))
        for e in extras.get(ok, []):
            out += e
    for k in B:
        if k not in N and k not in renamed and U.get(k) != B[k]:
            notes.append(("dropped", k))
    return out, notes

# §§ MERGES (UPDATE_FOR_AGENTS.md, "Putting a user's changes back": SIMULATED)
def find_unique(hay, needle):
    if not needle:
        return None
    hits = [i for i in range(len(hay) - len(needle) + 1) if hay[i:i + len(needle)] == needle]
    return hits[0] if len(hits) == 1 else None

def hunk_merge(base, user, new):
    """Put the user's changes (base -> user) into new, line by line. None when a change cannot be placed."""
    edits = []
    for tag, i1, i2, j1, j2 in difflib.SequenceMatcher(None, base, user, autojunk=False).get_opcodes():
        if tag == "equal":
            continue
        pre, target, post = base[max(i1 - 1, 0):i1], base[i1:i2], base[i2:i2 + 1]
        tries = [(pre + target + post, len(pre)), (pre + target, len(pre)), (target + post, 0)]
        if target:
            tries.append((target, 0))
        place = None
        for needle, off in tries:
            if not needle or (not target and needle in (pre + target, target + post) and pre and post):
                continue
            p = find_unique(new, needle)
            if p is not None:
                place = p + off; break
        if place is None:
            return None
        edits.append((place, place + len(target), user[j1:j2]))
    edits.sort()
    for a, b in zip(edits, edits[1:]):
        if a[1] > b[0]:
            return None
    out = list(new)
    for s, e, rep in sorted(edits, reverse=True):
        out[s:e] = rep
    return out

def text_lines(data):
    t = data.decode("utf-8", "replace").replace("\r", "")
    return t[1:] if t.startswith("﻿") else t

def settings_merge(user, base, live):
    for sect, key in (("permissions", "ask"), ("permissions", "deny"), ("permissions", "allow"),
                      ("permissions", "additionalDirectories")):
        added = [x for x in user.get(sect, {}).get(key, []) if x not in base.get(sect, {}).get(key, [])]
        if added:
            lst = live.setdefault(sect, {}).setdefault(key, [])
            lst += [x for x in added if x not in lst]
    for k, v in user.items():
        if k in ("defaultMode", "disableAutoMode", "autoMode"):
            continue
        if k not in base:
            live.setdefault(k, v)
        elif not isinstance(v, (dict, list)) and v != base[k]:
            live[k] = v
    return live

# §§ FIXTURE (the base release, installed and customized as a team would)
HOUSE_RULE = "**House rule (our team):** every brief names its data source in the first paragraph."
USER_ASK = ["Bash(git push *)", "PowerShell(git push *)", "Edit(**/legacy_code/**)"]
USER_PROTECTED = ["# added by /kit-setup 2026-12-01", "legacy_code/"]
TEAM_FILLED = {
    "Languages, most used first:": ["- **Languages, most used first:** Stata, R."],
    "Version control:": ["- **Version control:** git."],
    "Data agreement:": ["  - (a) **Data agreement:** yes: the de-identified case notes, under the 2026 data use "
                        "agreement with the state agency (confirmed by the privacy office, 2026-11-20)."],
}

def set_entries(block, repl):
    out = []
    for k, v in units(block):
        out += repl.get(k, v)
    return out

def build_fixture(scn_dir):
    """Returns (kit folder, shared folder, facts) for the customized base release."""
    os.makedirs(scn_dir)
    unzip(base_zip, scn_dir)
    kit = os.path.join(scn_dir, TOP)
    k = lambda rel: os.path.join(kit, rel)
    facts = {}
    # Team settings, as /kit-setup writes them
    before, block, after, ok = split_claude(rt(k("CLAUDE.md")))
    if not ok:
        raise SystemExit("test_update: the base CLAUDE.md has no Team settings markers")
    block = [l.replace("**Set up:** not yet.", "**Set up:** set up 2026-12-01 with /kit-setup.", 1) for l in block]
    block = set_entries(block, TEAM_FILLED)
    wt(k("CLAUDE.md"), "\n".join(before + block + after))
    # two push ask rules and a protected folder (settings.json and protected-paths.txt)
    st = json.loads(rt(k(".claude/settings.json")))
    st["permissions"]["ask"] += USER_ASK
    wt(k(".claude/settings.json"), json.dumps(st, indent=2) + "\n")
    with open(k(".claude/hooks/protected-paths.txt"), "ab") as fh:
        fh.write(("\n".join(USER_PROTECTED) + "\n").encode())
    # coding-standards "Program paths and environments" filled in
    cs = rt(k(".claude/skills/coding-standards/SKILL.md")).split("\n")
    cs = [l.replace("_not filled in._", "SAS runs on the server (hand-off).", 1)
          if l.startswith("- **Program paths and environments:**") else l for l in cs]
    wt(k(".claude/skills/coding-standards/SKILL.md"), "\n".join(cs))
    wt(k("CLAUDE.local.md"), "# This computer's programs\n\nRecorded with /kit-setup on 2026-12-01: Rscript on the PATH.\n")
    # the R pack parked, with both parking marks
    os.makedirs(k("_parked_skills"))
    for s in R_PACK:
        os.rename(k(f".claude/skills/{s}"), k(f"_parked_skills/{s}"))
    ro = rt(k(".claude/skills/research-orchestrator/SKILL.md")).split("\n")
    ro = [l.replace("(removable)", "(parked; move the folder back to `.claude/skills/` to restore)")
          if any(l.startswith(f"| `{s}`") for s in R_PACK) else l for l in ro]
    wt(k(".claude/skills/research-orchestrator/SKILL.md"), "\n".join(ro))
    gd = rt(k("DAAF_LITE_README.md")).split("\n")
    gd = [re.sub(r"\s*\|\s*$", " Parked by `/kit-setup` on 2026-12-01, in `_parked_skills/`. |", l)
          if l.startswith("| R pack:") else l for l in gd]
    wt(k("DAAF_LITE_README.md"), "\n".join(gd))
    # a house rule in science-communication, after its first heading
    sc = rt(k(".claude/skills/science-communication/SKILL.md")).split("\n")
    h1 = next(i for i, l in enumerate(sc) if l.startswith("# "))
    sc[h1 + 1:h1 + 1] = ["", HOUSE_RULE]
    wt(k(".claude/skills/science-communication/SKILL.md"), "\n".join(sc))
    # edits inside two parked skills
    with open(k("_parked_skills/ggplot2/SKILL.md"), "ab") as fh:
        fh.write(b"\nTeam note: we export figures at 300 dpi.\n")
    rs_ref = sorted(os.listdir(k("_parked_skills/r-stats/references")))[0]
    facts["rstats_ref"] = f"r-stats/references/{rs_ref}"
    with open(k(f"_parked_skills/r-stats/references/{rs_ref}"), "ab") as fh:
        fh.write(b"\nTeam note: we always cluster by school.\n")
    facts["tidymodels_ref"] = "tidymodels/references/" + sorted(os.listdir(k("_parked_skills/tidymodels/references")))[0]
    facts["ggplot_ref"] = "ggplot2/references/" + sorted(os.listdir(k("_parked_skills/ggplot2/references")))[0]
    # the user's own skill, a file where the next release adds one, a project, a tool, personal settings
    wt(k(".claude/skills/my-sas/SKILL.md"), "---\nname: my-sas\ndescription: Our SAS conventions.\n---\n\n# My SAS\n")
    wt(k(".claude/skills/survey-r/SKILL.md"), "---\nname: survey-r\ndescription: Our own survey notes.\n---\n\n# Ours\n")
    wt(k("research/2026-12-01_Caseload/scripts/01_load_a.R"), "# INTENT: load the case notes\n")
    wt(k("tools/clean_names.R"), "# OWNER: methods lead\n")
    wt(k(".claude/settings.local.json"), '{\n  "permissions": {\n    "allow": []\n  }\n}\n')
    # one agent and NOTICE.md deleted
    os.remove(k(".claude/agents/code-scout.md"))
    os.remove(k("NOTICE.md"))
    # Windows line endings: the Bash guard, and two Markdown files (one with a UTF-8 byte-order mark)
    for rel, bom in ((".claude/hooks/guard.sh", False), ("research/README.md", False),
                     (".claude/skills/data-scientist/SKILL.md", True)):
        data = rb(k(rel)).replace(b"\n", b"\r\n")
        wb(k(rel), (b"\xef\xbb\xbf" if bom else b"") + data)
    # one skill folder linked to a shared copy outside the kit
    shared = os.path.join(scn_dir, "shared")
    os.makedirs(shared)
    os.rename(k(".claude/skills/grant-prospecting"), os.path.join(shared, "grant-prospecting"))
    os.symlink(os.path.join(shared, "grant-prospecting"), k(".claude/skills/grant-prospecting"))
    return kit, shared, facts

# §§ SYNTHETIC_RELEASE (scenario A's "next release", built with the real dev/build_release.sh)
NEW_KEY_LINE = "- **Data sharing:** not set (default: outputs are shared inside the team only)."
def build_synthetic(scn_dir, version, facts):
    fake = os.path.join(scn_dir, "fakerepo")
    os.makedirs(os.path.join(fake, "dev"))
    shutil.copyfile(os.path.join(DEV, "build_release.sh"), os.path.join(fake, "dev", "build_release.sh"))
    unzip(base_zip, os.path.join(scn_dir, "basecopy"))
    os.rename(os.path.join(scn_dir, "basecopy", TOP), os.path.join(fake, "kit"))
    k = lambda rel: os.path.join(fake, "kit", rel)
    os.remove(k("KIT_VERSION.txt")); os.remove(k("MANIFEST.sha256"))
    def append(rel, text):
        with open(k(rel), "ab") as fh:
            fh.write(text.encode())
    append(".claude/skills/workflow-extension/SKILL.md", "\nNext release: one more example.\n")
    sc = rt(k(".claude/skills/science-communication/SKILL.md")).rstrip("\n").split("\n")
    sc[-1] = sc[-1] + " (revised in the next release)"
    wt(k(".claude/skills/science-communication/SKILL.md"), "\n".join(sc) + "\n")
    append(".claude/agents/code-scout.md", "\nNext release: a clearer report.\n")
    append(".claude/skills/" + facts["ggplot_ref"], "\nNext release: one more gotcha.\n")
    append(".claude/hooks/guard.sh", "# next release: a comment only\n")
    wt(k(".claude/skills/fixest/references/new-topic.md"), "# A new fixest topic\n")
    wt(k("tools/README_examples.md"), "# Example tools\n")
    wt(k(".claude/skills/survey-r/SKILL.md"), "---\nname: survey-r\ndescription: Survey analysis in R.\n---\n\n# Survey\n")
    os.remove(k(".claude/skills/" + facts["tidymodels_ref"]))
    os.remove(k(".claude/skills/" + facts["rstats_ref"]))
    st = json.loads(rt(k(".claude/settings.json")))
    st["permissions"]["deny"].append("WebFetch(domain:example.invalid)")
    wt(k(".claude/settings.json"), json.dumps(st, indent=2) + "\n")
    pp = rt(k(".claude/hooks/protected-paths.txt")).split("\n")
    pp[0] = pp[0] + " (next release)"
    wt(k(".claude/hooks/protected-paths.txt"), "\n".join(pp))
    before, block, after, _ = split_claude(rt(k("CLAUDE.md")))
    us = units(block)
    out = []
    for key, v in us:
        if key == "Version control:":
            v = ["- **Version control:** not set (default: none, with lettered versions). Write `git` here to use",
                 "  git mode; Claude asks once, when the first project is set up."]
        out += v
        if key == "Deliverable formats:":
            out.append(NEW_KEY_LINE)
    last = max(i for i, l in enumerate(after) if l.strip())
    after[last] = after[last] + " (next release)"
    wt(k("CLAUDE.md"), "\n".join(before + out + after))
    rel_dir = os.path.join(scn_dir, "releases")
    r = subprocess.run(["bash", os.path.join(fake, "dev", "build_release.sh"), version, "--out", rel_dir,
                        "--date", "2026-12-10"], capture_output=True, text=True, timeout=300)
    if r.returncode:
        raise SystemExit("test_update: build_release.sh failed for the synthetic release:\n" + r.stdout + r.stderr)
    return os.path.join(rel_dir, f"{TOP}-{version}.zip")

def build_real(scn_dir, version):
    rel_dir = os.path.join(scn_dir, "releases")
    r = subprocess.run(["bash", os.path.join(DEV, "build_release.sh"), version, "--out", rel_dir,
                        "--date", "2026-12-10"], capture_output=True, text=True, timeout=300)
    if r.returncode:
        return None, r.stdout + r.stderr
    return os.path.join(rel_dir, f"{TOP}-{version}.zip"), ""

# §§ SCENARIO_A_EXPECTATIONS
def expected_a(facts, base_manifest, shell="bash"):
    P = "_parked_skills/"
    exp = {
        ".claude/skills/workflow-extension/SKILL.md": ("UPDATE", None),
        ".claude/skills/" + facts["ggplot_ref"]: ("UPDATE", P + facts["ggplot_ref"]),
        ".claude/hooks/guard.sh": ("UPDATE", None),
        "research/README.md": ("REFRESH", None),
        ".claude/skills/coding-standards/SKILL.md": ("KEEP", None),
        ".claude/skills/research-orchestrator/SKILL.md": ("KEEP", None),
        "DAAF_LITE_README.md": ("KEEP", None),
        ".claude/skills/ggplot2/SKILL.md": ("KEEP", P + "ggplot2/SKILL.md"),
        ".claude/skills/data-scientist/SKILL.md": ("KEEP" if shell == "bash" else "REFRESH", None),
        "CLAUDE.md": ("CONFLICT", None),
        ".claude/settings.json": ("CONFLICT", None),
        ".claude/hooks/protected-paths.txt": ("CONFLICT", None),
        ".claude/skills/science-communication/SKILL.md": ("CONFLICT", None),
        "NOTICE.md": ("GONE", None),
        ".claude/agents/code-scout.md": ("GONE-CHANGED", None),
        ".claude/skills/fixest/references/new-topic.md": ("NEW", P + "fixest/references/new-topic.md"),
        "tools/README_examples.md": ("NEW", None),
        ".claude/skills/survey-r/SKILL.md": ("COLLISION", None),
        ".claude/skills/" + facts["tidymodels_ref"]: ("REMOVED", P + facts["tidymodels_ref"]),
        ".claude/skills/" + facts["rstats_ref"]: ("REMOVED-EDITED", P + facts["rstats_ref"]),
        "KIT_VERSION.txt": ("VERSION", None),
    }
    for p in base_manifest:
        if p.startswith(".claude/skills/grant-prospecting/"):
            exp[p] = ("LINKED", None)
    return {p: (g, loc or p) for p, (g, loc) in exp.items()}

def decide_a(classes, facts):
    return [("merge", "CLAUDE.md"), ("merge", ".claude/settings.json"), ("merge", ".claude/hooks/protected-paths.txt"),
            ("merge", ".claude/skills/science-communication/SKILL.md"),
            ("remove", ".claude/skills/" + facts["tidymodels_ref"])]

def decide_b(classes, stage_base, stage_new, kit):
    dec = []
    for g, p, loc in classes:
        if g == "CONFLICT":
            if p in ("CLAUDE.md", ".claude/settings.json", ".claude/hooks/protected-paths.txt"):
                dec.append(("merge", p)); continue
            b = rt(os.path.join(stage_base, p)).split("\n")
            u = text_lines(rb(os.path.join(kit, loc))).split("\n")
            n = rt(os.path.join(stage_new, p)).split("\n")
            if u == b:
                dec.append(("take", p))  # only a byte-order mark or line endings differed
            elif hunk_merge(b, u, n) is not None:
                dec.append(("merge", p))
            # otherwise the user keeps their file (Claude would ask; "keep yours" is one of the answers)
        elif g == "REMOVED":
            dec.append(("remove", p))
    return dec

# §§ STEP_16_SIMULATION
def simulate_step16(scn, kit, stage, bk, merges, classes_by_path, renamed, removed_keys):
    """Applies each merge as Claude's Edits would. Returns {loc: note} and a list of problems."""
    sb = os.path.join(stage, "base", TOP)
    notes, problems = {}, []
    for p in merges:
        loc = classes_by_path[p][1]
        live_path = os.path.join(kit, loc)
        user_data = rb(os.path.join(kit, bk, "files", loc))
        if p == "CLAUDE.md":
            cm = os.path.join(stage, "claude_md")
            rd = lambda n: rt(os.path.join(cm, n)).split("\n")[:-1]
            merged, tnotes = merge_block(rd("user.block.txt"), rd("base.block.txt"), rd("new.block.txt"),
                                         renamed, removed_keys)
            before, block, after, ok = split_claude(rt(live_path))
            live = before + merged + after
            ub, _, _, _ = split_claude(text_lines(user_data))
            # changes outside the block: the user's file against the base with the user's block put in
            bb4, bblk, baft, _ = split_claude(rt(os.path.join(sb, p)))
            ubef, ublk, uaft, _ = split_claude(text_lines(user_data))
            if ubef != bb4 or uaft != baft:
                m = hunk_merge(bb4 + ublk + baft, ubef + ublk + uaft, live)
                if m is None:
                    problems.append("CLAUDE.md: a change outside Team settings could not be placed"); continue
                live = m
            wt(live_path, "\n".join(live))
            notes[loc] = tnotes
        elif p == ".claude/settings.json":
            user = json.loads(text_lines(user_data))
            base = json.loads(rt(os.path.join(sb, p)))
            live = settings_merge(user, base, json.loads(rt(live_path)))
            wt(live_path, json.dumps(live, indent=2) + "\n")
        elif p == ".claude/hooks/protected-paths.txt":
            base = rt(os.path.join(sb, p)).split("\n")
            added = [l for l in text_lines(user_data).split("\n") if l.strip() and l not in base]
            live = rt(live_path)
            if not live.endswith("\n"):
                live += "\n"
            wt(live_path, live + "\n".join(added) + "\n")
        else:
            m = hunk_merge(rt(os.path.join(sb, p)).split("\n"), text_lines(user_data).split("\n"),
                           rt(live_path).split("\n"))
            if m is None:
                problems.append(f"{loc}: the user's changes could not be placed"); continue
            wt(live_path, "\n".join(m))
    return notes, problems

# §§ ONE_SCENARIO
def scenario(scn, new_zip, new_version, kit, shared, facts, expected=None, decide=None, emit=""):
    S = lambda n: f"{scn}-{n}"
    scn_dir = os.path.dirname(kit)
    new_sha = sha(rb(new_zip))
    values = {"PENDING_SHA256": new_sha, "NEW_SHA": new_sha, "BASE_SHA256": BASE_SHA, "BASE_VERSION": BASE_VERSION,
              "NEW_ZIP_PATH": new_zip, "BASE_ZIP_PATH": base_zip, "DOC_PATH": DOC}
    new_un = os.path.join(scn_dir, "new_unpacked"); unzip(new_zip, new_un); new_un = os.path.join(new_un, TOP)
    base_un = os.path.join(scn_dir, "base_unpacked"); unzip(base_zip, base_un); base_un = os.path.join(base_un, TOP)
    NM, BM = manifest(os.path.join(new_un, "MANIFEST.sha256")), manifest(os.path.join(base_un, "MANIFEST.sha256"))
    GUARDS.clear()
    make_guard_dir(f"{scn}-base", os.path.join(base_un, ".claude", "hooks"), USER_PROTECTED)
    make_guard_dir(f"{scn}-new", os.path.join(KIT_SRC, ".claude", "hooks"), USER_PROTECTED)
    pristine = os.path.join(scn_dir, "pristine")
    shutil.copytree(kit, pristine, symlinks=True)
    pre = snapshot(kit)
    pre_shared = snapshot(shared)

    # §§ REFUSALS (step 2 and step 5)
    if scn == "A":
        out = run(scn, "save-local", scn_dir, values)
        check("No kit here: nothing saved" in out and f"Kit in subfolder: {TOP}/" in out
              and not os.path.exists(os.path.join(scn_dir, STAGE)), S("refuse-above"),
              "step 2 in the folder above the kit names the kit and creates nothing", out)
        proj = os.path.join(kit, "research", "2026-12-01_Caseload")
        out = run(scn, "save-local", proj, values)
        check("No kit here: nothing saved" in out and f"Kit above: {kit}" in out
              and not os.path.exists(os.path.join(proj, STAGE)), S("refuse-project"),
              "step 2 in a project folder inside the kit names the kit above and creates nothing", out)
        empty = os.path.join(scn_dir, "empty"); os.makedirs(empty)
        out = run(scn, "save-local", empty, values)
        check(out.strip() == "No kit here: nothing saved", S("refuse-empty"),
              "step 2 in an empty folder says only 'No kit here'", out)
    out = run(scn, "save-local", kit, values)
    if not check(out.strip() == "Saved." and rb(os.path.join(kit, STAGE, "UPDATE_FOR_AGENTS.md")) == rb(DOC),
                 S("step2"), "step 2 (local-files route) saves an exact copy of the document", out):
        return
    if scn == "A":
        out = run(scn, "save-local", kit, values)
        check(out.strip() == "Staging folder already exists: _daaf_lite_update", S("refuse-leftover"),
              "step 2 refuses when a temporary folder is already there", out)
    out = run(scn, "check-kit", kit, values)
    vline = rt(os.path.join(kit, "KIT_VERSION.txt")).splitlines()[0]
    check(out.rstrip().endswith("Check complete.") and f"Version line: {vline}" in out and "Here: _parked_skills" in out
          and "Unfinished" not in out and "Earlier update" not in out and "Kit above" not in out, S("step3"),
          f"step 3 reads the kit ({vline})", out)
    if scn == "A":
        odd = os.path.join(scn_dir, "oddversion"); shutil.copytree(kit, odd, symlinks=True)
        wt(os.path.join(odd, "KIT_VERSION.txt"), "daaf-copilot-lite v0.2.0 (2026-11-01)\n")
        out = run(scn, "check-kit", odd, values, guards=False)
        check("Version line: daaf-copilot-lite v0.2.0 (2026-11-01)" in out and "daaf-copilot-lite v0.2.0" not in EARLIER,
              S("step3-unknown"), "step 3 shows a foreign version line, which 'Earlier releases' does not list", out)
    out = run(scn, "download-local", kit, values)
    check(out.strip() == "" and os.path.isfile(os.path.join(kit, STAGE, "new.zip")), S("step4"),
          "step 4 (local-files route) copies both zips", out)
    if scn == "A":
        out = run(scn, "fingerprints", kit, dict(values, BASE_SHA256="0" * 64), guards=False)
        check("FAILED" in out, S("step5-wrong"), "step 5 prints FAILED for a wrong base SHA-256", out)
    out = run(scn, "fingerprints", kit, values)
    check(out.count(": OK") == 2 and "FAILED" not in out, S("step5"), "step 5 accepts both fingerprints", out)
    out = run(scn, "unpack" if shutil.which("ditto") else "unpack-unzip", kit, values)
    check(out.strip() == "", S("step6"), "step 6 unpacks both releases", out)
    out = run(scn, "check-releases", kit, values)
    check("new: every file matches its MANIFEST" in out and "base: every file matches its MANIFEST" in out
          and f"base files: {BASE_COUNT}" in out and f"new version: {TOP} {new_version} (" in out
          and "Installed MANIFEST: same as the published release" in out and out.rstrip().endswith("Check complete."),
          S("step7"), "step 7 checks both releases and the installed manifest", out)
    out = run(scn, "hash-files", kit, values)
    paths = set(BM) | set(NM)
    check(out.rstrip().endswith("Hashing complete.") and f"Files checked: {len(paths)}" in out and "Unsafe" not in out,
          S("step8"), f"step 8 fingerprints {len(paths)} kit paths", out)
    out = run(scn, "classify", kit, values)
    stage = os.path.join(kit, STAGE)
    classes = [l.split("\t") for l in rt(os.path.join(stage, "lists", "classes.tsv")).splitlines()]
    cbp = {p: (g, loc) for g, p, loc in classes}
    counts = {}
    for g, _, _ in classes:
        counts[g] = counts.get(g, 0) + 1
    check("Classification complete." in out and len(classes) == len(paths)
          and all(f"{g:<15} {n}" in out for g, n in counts.items()), S("step9"),
          "step 9 sorts every path into one group: " + ", ".join(f"{g} {n}" for g, n in sorted(counts.items())), out)
    if expected is not None:
        got = {p: (g, loc) for p, (g, loc) in cbp.items() if g != "SAME"}
        diff = [f"{p}: expected {expected.get(p, ('SAME', p))}, got {got.get(p, ('SAME', p))}"
                for p in sorted(set(got) | set(expected)) if got.get(p, ("SAME", p)) != expected.get(p, ("SAME", p))]
        check(not diff, S("groups"), "every group and location is exactly as expected", "\n".join(diff[:30]))
    if cbp.get("CLAUDE.md", ("",))[0] in ("KEEP", "CONFLICT"):
        out = run(scn, "claude-md", kit, values)
        block_changed = not split_claude(rt(os.path.join(stage, "base", TOP, "CLAUDE.md")))[1] == \
            split_claude(rt(os.path.join(stage, "new", TOP, "CLAUDE.md")))[1]
        check("Your CLAUDE.md outside Team settings: same as the original" in out
              and "Your Team settings: filled in or changed" in out
              and ("The new release's Team settings block: " + ("changed" if block_changed else "unchanged")) in out
              and out.rstrip().endswith("CLAUDE.md check complete.") and "not found" not in out, S("step10-claude"),
              "step 10's CLAUDE.md check sees filled-in Team settings and an original rest", out)
    out = run(scn, "compare", kit, values)
    shown = re.findall(r"^=== (\S+):", out, re.M)
    want_shown = sorted(loc for g, p, loc in classes if g in ("KEEP", "CONFLICT", "REMOVED-EDITED", "COLLISION"))
    check(sorted(shown) == want_shown and HOUSE_RULE in out and "Not safe" not in out
          and "Comparison complete." in out and out.rstrip().endswith("Safety check complete."), S("step10"),
          f"step 10 shows what the user changed in {len(shown)} files and the safety check passes", out[-1500:])
    compare_out = out

    # §§ AS_INSTALLED_AND_UNSAFE_PATHS (step 7 "differs", step 10 "As installed", step 8 "Unsafe path skipped")
    if scn == "A":
        hn = {l.split("\t")[0]: l.split("\t")[3] for l in rt(os.path.join(stage, "lists", "hashes.tsv")).splitlines()}
        built = [p for p in (".claude/skills/coding-standards/SKILL.md", ".claude/skills/science-communication/SKILL.md")]
        ai = copy_kit(kit, "asinstalled")
        im = rt(os.path.join(ai, "MANIFEST.sha256")).split("\n")
        im = [(hn[l[66:]] + l[64:]) if len(l) > 66 and l[66:] in built else l for l in im]
        wt(os.path.join(ai, "MANIFEST.sha256"), "\n".join(im))
        o7 = run(scn, "check-releases", ai, values, guards=False)
        o10 = run(scn, "compare", ai, values, guards=False)
        got_ai = sorted(l for l in o10.splitlines() if l.startswith("As installed"))
        want_ai = sorted("As installed (the difference comes from the build, not from you): " + cbp[p][1] for p in built)
        check("Installed MANIFEST: differs from the published release" in o7 and got_ai == want_ai
              and "As installed" not in compare_out and o10.rstrip().endswith("Safety check complete."),
              S("as-installed"), "a kit whose MANIFEST.sha256 differs from the published one: step 7 says 'differs', "
              "and step 10 prints 'As installed' for exactly the KEEP and CONFLICT files that match it (none for the "
              "published MANIFEST)", o7 + "\n" + "\n".join(got_ai))
        uns = copy_kit(kit, "unsafe")
        bad_paths = ["../outside.txt", "/abs/path.txt", "back\\slash.txt", "drive:x.txt"]
        nmf = os.path.join(uns, STAGE, "new", TOP, "MANIFEST.sha256")
        txt = rt(nmf)
        wt(nmf, txt + ("" if txt.endswith("\n") else "\n") + "".join("0" * 64 + "  " + p + "\n" for p in bad_paths))
        so, se = run_split(scn, "hash-files", uns, values)
        tsv = rt(os.path.join(uns, STAGE, "lists", "hashes.tsv"))
        check(sorted(lines_of(se)) == sorted(f"Unsafe path skipped: {p}" for p in bad_paths) and "Unsafe" not in so
              and "Unsafe" not in tsv and not any(p in tsv for p in bad_paths)
              and f"Files checked: {len(paths)}" in so and so.rstrip().endswith("Hashing complete."),
              S("unsafe-stderr"), "step 8 sends each 'Unsafe path skipped' line to stderr, never into hashes.tsv, and "
              "fingerprints only the safe paths", "stdout:\n" + so + "\nstderr:\n" + se)
        # §§ UNREADABLE_KIT_FILES (steps 8 and 10: an unreadable file stops the update before any plan)
        upd_loc = sorted(loc for g, p, loc in classes if g == "UPDATE")[0]
        conf_loc = sorted(loc for g, p, loc in classes if g == "CONFLICT")[0]
        nr = copy_kit(kit, "unreadable-kit")
        for l in (upd_loc, conf_loc):
            os.chmod(os.path.join(nr, l), 0)
        try:
            o10, e10 = run_split(scn, "compare", nr, values)
            o8, e8 = run_split(scn, "hash-files", nr, values)
        finally:
            for l in (upd_loc, conf_loc):
                os.chmod(os.path.join(nr, l), 0o644)
        tsv = rt(os.path.join(nr, STAGE, "lists", "hashes.tsv"))
        check(sorted(l for l in lines_of(o8) if l.startswith("Could not read")) == sorted(f"Could not read: {l}" for l in (upd_loc, conf_loc))
              and o8.rstrip().endswith("Hashing stopped: some files could not be read.") and "Hashing complete." not in o8
              and f"Files checked: {len(paths) - 2}" in o8
              and not any(r.split("\t")[1] in (upd_loc, conf_loc) for r in tsv.splitlines()), S("unreadable-step8"),
              "step 8 prints 'Could not read' for each unreadable kit file, stores no fingerprint for it, and ends with "
              "'Hashing stopped' instead of 'Hashing complete.'", "stdout:\n" + o8 + "\nstderr:\n" + e8)
        check(f"Could not read: {upd_loc}" in o10 and f"Could not read: {conf_loc}" in o10 and "Not safe" not in o10
              and o10.rstrip().endswith("Safety check complete."), S("unreadable-step10"),
              "step 10 prints 'Could not read' for an unreadable changed file and for an unreadable file due to be "
              "replaced, and never calls either 'Not safe'", "stdout:\n" + o10 + "\nstderr:\n" + e10)

    # §§ DECISIONS_AND_CHANGES
    decisions = decide(classes) if decide else []
    wt(os.path.join(stage, "lists", "decisions.txt"), "".join(f"{a} {p}\n" for a, p in decisions))
    merges = [p for a, p in decisions if a == "merge"]
    removes = [p for a, p in decisions if a == "remove"]
    takes = [p for a, p in decisions if a == "take"]
    out = run(scn, "backup", kit, values)
    m = re.search(r"^Backup folder: (\S+)$", out, re.M)
    bk = m.group(1) if m else ""
    check(bool(bk) and f"Decisions read: {len(decisions)}" in out and "failed: 0" in out
          and out.rstrip().endswith("Backup complete."), S("step13"), f"step 13 backs up into {bk}", out)
    if not bk:
        return
    if scn == "A":
        bad = os.path.join(scn_dir, "baddecisions"); shutil.copytree(kit, bad, symlinks=True)
        shutil.rmtree(os.path.join(bad, bk))
        wt(os.path.join(bad, STAGE, "lists", "decisions.txt"), "merge\tCLAUDE.md\tCLAUDE.md\nkeep NOTICE.md\n")
        out = run(scn, "backup", bad, values, guards=False)
        check("Backup not started" in out and out.count("Decision not understood") == 2
              and not any(n.startswith("_update_backup_") for n in os.listdir(bad)), S("step13-bad"),
              "step 13 refuses a decisions list it cannot read, and backs up nothing", out)
        # §§ DECISIONS_AGAINST_GROUPS (review S1)
        linked = next(p for g, p, loc in classes if g == "LINKED")
        same = next(p for g, p, loc in classes if g == "SAME")
        refused = [f"take {linked}", "take CLAUDE.md", "take KIT_VERSION.txt", f"take {same}",
                   "remove .claude/skills/workflow-extension/SKILL.md", "merge NOTICE.md",
                   "take .claude/skills/coding-standards/SKILL.md", "merge CLAUDE.md"]
        grp = copy_kit(kit, "groupdecisions")
        shutil.rmtree(os.path.join(grp, bk))
        wt(os.path.join(grp, STAGE, "lists", "decisions.txt"), "merge CLAUDE.md\n" + "".join(r + "\n" for r in refused))
        out = run(scn, "backup", grp, values, guards=False)
        got_ref = [l[len("Decision not understood: "):] for l in out.splitlines() if l.startswith("Decision not understood: ")]
        check(got_ref == refused and "Backup not started: fix the decisions list first" in out
              and not any(n.startswith("_update_backup_") for n in os.listdir(grp)), S("step13-groups"),
              "step 13 refuses, as 'Decision not understood', take on a LINKED file, a repeated path, a VERSION, SAME, "
              "KEEP or UPDATE file, remove on an UPDATE file and merge on a GONE file, and backs up nothing", out)
        allowed = [("take", ".claude/skills/science-communication/SKILL.md"), ("merge", ".claude/settings.json"),
                   ("merge", ".claude/skills/survey-r/SKILL.md"), ("take", "NOTICE.md"),
                   ("take", ".claude/agents/code-scout.md"), ("merge", ".claude/skills/fixest/references/new-topic.md"),
                   ("remove", ".claude/skills/" + facts["tidymodels_ref"]),
                   ("remove", ".claude/skills/" + facts["rstats_ref"])]
        okg = copy_kit(kit, "alloweddecisions")
        shutil.rmtree(os.path.join(okg, bk))
        wt(os.path.join(okg, STAGE, "lists", "decisions.txt"), "".join(f"{a} {p}\n" for a, p in allowed))
        out = run(scn, "backup", okg, values, guards=False)
        nl = lambda f: len(lines_of(rt(os.path.join(okg, STAGE, "lists", f))))
        check(f"Decisions read: {len(allowed)}" in out and "Decision not understood" not in out and "failed: 0" in out
              and out.rstrip().endswith("Backup complete.") and nl("merge.txt") == 3 and nl("remove.txt") == 2,
              S("step13-allowed"), "step 13 accepts take on CONFLICT, GONE and GONE-CHANGED, merge on CONFLICT, "
              "COLLISION and NEW, and remove on REMOVED and REMOVED-EDITED", out)
        # §§ STEP_13_FAILURE_REPORT (a backup that fails, and the report that step 3 then reads)
        bf = copy_kit(kit, "backupfails")
        shutil.rmtree(os.path.join(bf, bk))
        locked = ".claude/skills/workflow-extension/SKILL.md"
        os.chmod(os.path.join(bf, locked), 0)
        try:
            out = run(scn, "backup", bf, values, guards=False)
        finally:
            os.chmod(os.path.join(bf, locked), 0o644)
        m2 = re.search(r"^Backup folder: (\S+)$", out, re.M)
        bk2 = m2.group(1) if m2 else ""
        check(bool(bk2) and f"Not backed up: {locked}" in out and re.search(r"^Backed up: \d+, failed: 1$", out, re.M),
              S("step13-fail"), "step 13 reports 'Not backed up' and 'failed: 1' for a file it cannot read", out)
        if bk2:
            before = run(scn, "check-kit", bf, values, guards=False)
            wt(os.path.join(bf, bk2, "UPDATE_REPORT.md"),
               "# Kit update report\nStatus: stopped before any change (backup failed at step 13)\n")
            after = run(scn, "check-kit", bf, values, guards=False)
            check(f"Unfinished update: {bk2}" in before
                  and f"Earlier update: {bk2} (Status: stopped before any change (backup failed at step 13))" in after
                  and "Unfinished" not in after and after.rstrip().endswith("Check complete."), S("step13-report"),
                  "after a failed backup, step 3 shows 'Unfinished update' until the report is written, then the "
                  "report's status line 'stopped before any change'", before + "\n" + after)
    out = run(scn, "copy-ordinary", kit, values)
    check("failed: 0" in out and out.rstrip().endswith("Copy complete."), S("step14"), "step 14 copies the ordinary files", out)
    inter = os.path.join(scn_dir, "interrupted"); shutil.copytree(kit, inter, symlinks=True)
    out = run(scn, "check-kit", inter, values, guards=False)
    check(f"Unfinished update: {bk}" in out, S("interrupted"), "an update stopped after step 14 shows as unfinished", out)
    out = run(scn, "copy-protection", kit, values)
    check("failed: 0" in out and out.rstrip().endswith("Copy complete."), S("step15"), "step 15 copies the protection files", out)
    renamed, removed_keys = {}, set()
    tnotes, problems = simulate_step16(scn, kit, stage, bk, merges, cbp, renamed, removed_keys)
    check(not problems, S("step16"), "step 16 (simulated): every merge placed cleanly", "\n".join(problems))
    out = run(scn, "settings-parse", kit, values)
    check("settings.json parses" in out, S("step16-parse"), "the merged settings.json parses", out)

    # §§ PROTECTION_CHECK (step 16's check-protection and restore-protection)
    vb = dict(values, BACKUP_FOLDER=bk)
    out = run(scn, "check-protection", kit, vb)
    check("settings.json parses" in out and "Missing" not in out and "Protection check: passed" in out
          and out.rstrip().endswith("Protection check complete."), S("protect"),
          "step 16's protection check passes after the merge (every new and team entry, guard line and folder line)", out)
    if scn == "A":
        SJ, PP = ".claude/settings.json", ".claude/hooks/protected-paths.txt"
        def prot_case(sid, msg, change, want_lines, parse_ok=True):
            d = copy_kit(kit, "protect-" + sid)
            change(d)
            o = run(scn, "check-protection", d, vb, guards=False)
            got = sorted(l for l in o.splitlines() if l.startswith("Missing"))
            ok = (got == sorted(want_lines) and ("settings.json parses" in o) == parse_ok
                  and f"Protection check: failed, problems: {len(want_lines) + (0 if parse_ok else 1)}" in o
                  and o.rstrip().endswith("Protection check complete."))
            check(ok, S("protect-" + sid), msg, o)
            return d
        d_ask = prot_case("ask", "the protection check fails, naming the rule, when a team ask rule is missing",
                          lambda d: edit_settings(os.path.join(d, SJ), lambda st: st["permissions"]["ask"].remove(USER_ASK[0])),
                          [f'Missing (added by your team) in {SJ}: "{USER_ASK[0]}"'])
        shipped_deny = "Bash(sudo *)"  # in both releases (removing the new release's only new rule would give back the user's copy)
        prot_case("deny", "the protection check fails, naming the rule, when a deny rule of the new release is missing",
                  lambda d: edit_settings(os.path.join(d, SJ), lambda st: st["permissions"]["deny"].remove(shipped_deny)),
                  [f'Missing (from the new release) in {SJ}: "{shipped_deny}"'])
        def drop_folder(d):
            p = os.path.join(d, PP)
            wt(p, "".join(l + "\n" for l in rt(p).split("\n")[:-1] if l != USER_PROTECTED[1]))
        prot_case("folder", "the protection check fails, naming the folder, when a team protected folder is missing",
                  drop_folder, [f"Missing (added by your team) in {PP}: {USER_PROTECTED[1]}"])
        def comma(d):
            p = os.path.join(d, SJ)
            t, n = re.subn(r'("[^"\n]*")(\n\s*\])', r"\1,\2", rt(p), count=1)
            wt(p, t)
        prot_case("comma", "the protection check fails on a trailing comma (settings.json does not parse)", comma, [],
                  parse_ok=False)
        out = run(scn, "restore-protection", d_ask, vb)
        same_bk = all(rb(os.path.join(d_ask, f)) == rb(os.path.join(d_ask, bk, "files", f)) for f in (SJ, PP))
        o2 = run(scn, "check-protection", d_ask, vb, guards=False)
        o3 = run(scn, "restore-protection", d_ask, vb, guards=False)
        check(f"Put back your previous copy: {SJ}" in out and f"Put back your previous copy: {PP}" in out
              and "Put back: 2, failed: 0" in out and out.rstrip().endswith("Put-back complete.") and same_bk
              and f"{SJ}: your previous copy" in o2 and f"{PP}: your previous copy" in o2
              and "Protection check: passed" in o2 and lines_of(o3) == ["Put back: 0, failed: 0", "Put-back complete."],
              S("protect-putback"), "the put-back command restores the previous settings.json and protected-paths.txt "
              "byte for byte; the protection check then says 'your previous copy' for both and passes; a second "
              "put-back finds nothing to do", out + "\n" + o2 + "\n" + o3)
        # Both copies of protected-paths.txt (live and backup) identical but unreadable: an unreadable file is never
        # taken as "your previous copy" or as already put back (the PowerShell form once compared two empty hashes).
        pu = copy_kit(d_ask, "protect-unreadable")
        unread = [os.path.join(pu, PP), os.path.join(pu, bk, "files", PP)]
        for p in unread:
            os.chmod(p, 0)
        try:
            o1 = run(scn, "check-protection", pu, vb, guards=False)
            o2, e2 = run_split(scn, "restore-protection", pu, vb)
        finally:
            for p in unread:
                os.chmod(p, 0o644)
        check(f"{PP}: could not be read" in o1 and f"{PP}: your previous copy" not in o1
              and f"{SJ}: your previous copy" in o1 and "Protection check: failed, problems: 1" in o1
              and o1.rstrip().endswith("Protection check complete."), S("protect-unreadable"),
              "the protection check fails with 'could not be read' when the live and backed-up protected-paths.txt "
              "cannot be read, never 'your previous copy'", o1)
        check(f"Not put back: {PP}" in o2 and "Put back: 0, failed: 1" in o2 and o2.rstrip().endswith("Put-back complete."),
              S("putback-unreadable"), "the put-back reports 'Not put back' and 'failed: 1' for an unreadable "
              "protected-paths.txt, never treating two unreadable copies as the same", o2 + "\nstderr:\n" + e2)
    if removes:
        out = run(scn, "move-removed", kit, values)
        check(f"Moved into {bk}/files: {len(removes)}, failed: 0" in out and out.rstrip().endswith("Move complete."),
              S("step17"), "step 17 moves the agreed removals into the backup folder", out)
    out = run(scn, "version-files", kit, values)
    check(out.strip() == f"Version now: {TOP} {new_version} (2026-12-10)", S("step18"), "step 18 writes the new version files", out)
    out = run(scn, "check-update", kit, values)
    want = sorted([f"Combined (new release plus your changes): {cbp[p][1]}" for p in merges]
                  + ["KIT_VERSION.txt and MANIFEST.sha256: the new release's", "Update check complete."])
    check(sorted(l for l in out.splitlines() if l.strip()) == want, S("step19"),
          "step 19 prints exactly one 'Combined' line per merged file and nothing unexpected", out)
    out = run(scn, "guard-parse", kit, values)
    check(out.strip() == "guard.sh parses", S("guard-parse"), "the guard parse check says 'guard.sh parses' after the update", out)
    if scn == "A":
        gp = os.path.join(scn_dir, "brokenguard")
        wt(os.path.join(gp, ".claude", "hooks", "guard.sh"), rt(os.path.join(kit, ".claude", "hooks", "guard.sh")) + "\nif then\n")
        o = run(scn, "guard-parse", gp, values, guards=False)
        check("guard.sh does not parse" in lines_of(o) and "guard.sh parses" not in o, S("guard-parse-bad"),
              "the guard parse check says 'guard.sh does not parse' for a guard.sh with a syntax error", o)
        # §§ STILL_YOUR_PREVIOUS_COPY (step 19, dry run S5)
        sp = copy_kit(kit, "stillprevious")
        sci, ppl = cbp[".claude/skills/science-communication/SKILL.md"][1], cbp[".claude/hooks/protected-paths.txt"][1]
        shutil.copyfile(os.path.join(sp, bk, "files", sci), os.path.join(sp, sci))
        shutil.copyfile(os.path.join(sp, STAGE, "new", TOP, ".claude/hooks/protected-paths.txt"), os.path.join(sp, ppl))
        o = run(scn, "check-update", sp, values, guards=False)
        want_sp = sorted([f"Combined (new release plus your changes): {cbp[p][1]}" for p in merges if cbp[p][1] not in (sci, ppl)]
                         + [f"Still your previous copy: the new version's changes are not in: {sci}",
                            f"Same as the new release, so your changes may not be back in: {ppl}",
                            "KIT_VERSION.txt and MANIFEST.sha256: the new release's", "Update check complete."])
        check(sorted(lines_of(o)) == want_sp, S("step19-still"),
              "step 19 prints 'Still your previous copy' for a merged file still equal to the user's old copy, and "
              "'Same as the new release' for one whose changes were not put back", o)
        # An unreadable merged file at step 19: "Could not read", never "Combined".
        ur19 = copy_kit(kit, "unreadable-step19")
        m19 = cbp[merges[0]][1]
        os.chmod(os.path.join(ur19, m19), 0)
        try:
            o, e = run_split(scn, "check-update", ur19, values)
        finally:
            os.chmod(os.path.join(ur19, m19), 0o644)
        want19 = sorted([f"Combined (new release plus your changes): {cbp[p][1]}" for p in merges if cbp[p][1] != m19]
                        + [f"Could not read: {m19}", "KIT_VERSION.txt and MANIFEST.sha256: the new release's",
                           "Update check complete."])
        check(sorted(lines_of(o)) == want19, S("unreadable-step19"),
              "step 19 reports an unreadable merged file as 'Could not read', never 'Combined'",
              "stdout:\n" + o + "\nstderr:\n" + e)
    if "CLAUDE.md" in merges:
        out = run(scn, "check-claude-md", kit, values)
        added = [l[2:] for l in out.splitlines() if l.startswith("> ")]
        removed = [l[2:] for l in out.splitlines() if l.startswith("< ")]
        ok = "CLAUDE.md outside Team settings: the new release's" in out and out.rstrip().endswith("CLAUDE.md check complete.")
        if scn == "A":
            ok = ok and added == [NEW_KEY_LINE] and removed == []
            check(ok and sorted(tnotes.get("CLAUDE.md", [])) == [("new", "Data sharing:"), ("reworded", "Version control:")],
                  S("step19-claude"), "the CLAUDE.md check shows only the planned Team settings difference (one new key)", out)
        else:
            ub = rt(os.path.join(stage, "claude_md", "user.block.txt")).split("\n")
            bb = rt(os.path.join(stage, "claude_md", "base.block.txt")).split("\n")
            mine = [l for l in ub if l not in bb]
            now = rt(os.path.join(stage, "claude_md", "now.block.txt")).split("\n")
            lost = [l for l in mine if l not in now]
            check(ok and not lost and not [l for l in removed if l in mine], S("step19-claude"),
                  "every Team settings line the user filled in is in the merged block, word for word",
                  out + ("\nLost: " + repr(lost) if lost else ""))
            nb = rt(os.path.join(stage, "claude_md", "new.block.txt")).split("\n")
            K = lambda blk: {k.rstrip(":") for k in keyed(units(blk)) if not k.startswith("#")}
            adds, dels = sorted(K(nb) - K(bb)), sorted(K(bb) - K(nb))
            row = TS_CHANGES.get(BASE_VERSION, ["", "", "", ""])
            ok_adds = (row[1] == "none") == (not adds) and all(a in row[1] for a in adds)
            ok_dels = (row[3] == "none") == (not dels) and all(a in row[3] + row[2] for a in dels)
            check(ok_adds and ok_dels, S("team-keys"),
                  f"'Team settings changes' for {BASE_VERSION} matches the new release (added {adds or 'none'}, "
                  f"removed or renamed {dels or 'none'})", f"table row: {row}")
    wt(os.path.join(kit, bk, "UPDATE_REPORT.md"),
       f"# Kit update report\nStatus: complete\nFrom: {vline}. To: {TOP} {new_version} (2026-12-10).\n")

    # §§ AFTER_THE_UPDATE
    post_staging = snapshot(stage)
    out = run(scn, "check-kit", kit, values)
    check(f"Earlier update: {bk} (Status: complete)" in out and "Unfinished" not in out, S("step3-after"),
          "a later step 3 lists this update as finished", out)
    rerun = os.path.join(scn_dir, "rerun"); shutil.copytree(kit, rerun, symlinks=True)
    shutil.rmtree(os.path.join(rerun, STAGE, "base"))
    shutil.copytree(os.path.join(rerun, STAGE, "new"), os.path.join(rerun, STAGE, "base"))
    run(scn, "hash-files", rerun, values, guards=False); run(scn, "classify", rerun, values, guards=False)
    again = [l.split("\t") for l in rt(os.path.join(rerun, STAGE, "lists", "classes.tsv")).splitlines()]
    kept_locs = {loc for g, p, loc in classes if g in ("KEEP", "COLLISION")} | {cbp[p][1] for p in merges} | \
        {loc for g, p, loc in classes if g == "CONFLICT" and p not in merges and p not in takes}
    bad = [f"{g} {p}" for g, p, loc in again if g not in ("SAME", "KEEP", "LINKED", "GONE", "VERSION")
           or (g == "KEEP" and loc not in kept_locs)]
    check(not bad, S("rerun"), "running steps 8 and 9 again with the new release as base finds only unchanged, "
          "kept, removed-by-you and linked files", "\n".join(bad[:20]))
    restored = os.path.join(scn_dir, "restored"); shutil.copytree(kit, restored, symlinks=True)
    pre_restore = snapshot(restored)
    out = run(scn, "restore", restored, dict(values, BACKUP_FOLDER=bk), guards=False)
    restore_out = out
    backed = snapshot(os.path.join(kit, bk, "files"))
    after_restore = snapshot(restored)
    bad = [r for r in backed if after_restore.get(r) != pre.get(r)]
    check(out.rstrip().endswith("Restore complete.") and not bad and len(backed) > 0, S("restore"),
          f"the restore command brings back all {len(backed)} backed-up files byte for byte", "\n".join(bad[:20]) + out[-500:])
    run(scn, "hash-files", restored, values, guards=False); run(scn, "classify", restored, values, guards=False)
    again = {l.split("\t")[1]: l.split("\t")[0] for l in rt(os.path.join(restored, STAGE, "lists", "classes.tsv")).splitlines()}
    want = {p: ("SAME" if g == "NEW" else g) for g, p, loc in classes}
    bad = [f"{p}: {want[p]} before, {again.get(p)} after the restore" for p in want if again.get(p) != want[p]]
    check(not bad, S("restore-groups"), "after a restore, the groups are as before, and the update's new files are SAME",
          "\n".join(bad[:20]))

    # §§ RESTORE_DETAILS (undo step 3: skip identical files, save first, counts; step 4; step 5)
    vb = dict(values, BACKUP_FOLDER=bk)
    same_r = sorted(r for r in backed if pre_restore.get(r) == backed[r])
    saved_r = sorted(r for r in backed if r in pre_restore and pre_restore[r] != backed[r])
    svd = [n for n in os.listdir(os.path.join(restored, bk)) if n.startswith("before_restore_")]
    got_saved = sorted(l[len("Saved first: "):] for l in restore_out.splitlines() if l.startswith("Saved first: "))
    bad = [r for r in saved_r if len(svd) != 1 or snapshot(os.path.join(restored, bk, svd[0])).get(r) != pre_restore[r]]
    check(f"Unchanged: {len(same_r)}, saved first: {len(saved_r)}, restored: {len(backed) - len(same_r)}, failed: 0" in restore_out
          and got_saved == saved_r and len(svd) == 1 and not bad
          and len(snapshot(os.path.join(restored, bk, svd[0]))) == len(saved_r)
          and "No KIT_VERSION.txt in the backup" not in restore_out, S("restore-saved"),
          f"the restore saves the {len(saved_r)} live files it replaces into one before_restore_* folder, byte for byte, "
          "and prints the counts", restore_out[-1500:] + f"\nbefore_restore folders: {svd}\nnot saved right: {bad[:10]}")
    out = run(scn, "restore", restored, vb)
    svd2 = [n for n in os.listdir(os.path.join(restored, bk)) if n.startswith("before_restore_")]
    check(lines_of(out) == [f"Unchanged: {len(backed)}, saved first: 0, restored: 0, failed: 0", "Restore complete."]
          and svd2 == svd, S("restore-again"), "a second restore skips every file, since each is already the same as "
          "its backup copy, and saves nothing", out)
    out = run(scn, "check-protection", restored, vb, guards=False)
    check(all(f"{f}: your previous copy" in out or f"{f}: not replaced by this update" in out
              for f in (".claude/settings.json", ".claude/hooks/protected-paths.txt"))
          and "Protection check: passed" in out, S("restore-protect"),
          "after a complete restore, the protection check says 'your previous copy' for both files and passes", out)
    if scn == "A":
        rp = os.path.join(restored, bk, "UPDATE_REPORT.md")
        wt(rp, rt(rp).split("\n")[0] + "\nStatus: undone on 2026-12-11: every file in files/ was copied back\n")
        out = run(scn, "check-kit", restored, values, guards=False)
        check(f"Earlier update: {bk} (Status: undone on 2026-12-11: every file in files/ was copied back)" in out
              and "Unfinished" not in out, S("step3-undone"), "a later step 3 reads an undone update's status line", out)
        # A read-only target: the restore says "Restore incomplete." and a second run finishes the job.
        ro = copy_kit(kit, "readonly")
        tgt = ".claude/skills/workflow-extension/SKILL.md"
        os.chmod(os.path.join(ro, tgt), 0o444)
        try:
            out, err = run_split(scn, "restore", ro, vb)
        finally:
            os.chmod(os.path.join(ro, tgt), 0o644)
        # Rerun at once, with no wait. The first run's before_restore_* folder holds a read-only saved copy of the
        # target (cp -p keeps the mode). Stand-ins for earlier runs, each holding a read-only copy of the target,
        # take this second's folder name and the next ten, so the rerun must pick a free name of its own.
        live_ro = rb(os.path.join(ro, tgt))
        t0 = time.time()
        for k in range(11):
            sp = os.path.join(ro, bk, "before_restore_" + time.strftime("%Y-%m-%d_%H%M%S", time.localtime(t0 + k)), tgt)
            if not os.path.exists(sp):
                wt(sp, "an earlier restore's saved copy\n")
                os.chmod(sp, 0o444)
        taken = {n: snapshot(os.path.join(ro, bk, n)) for n in os.listdir(os.path.join(ro, bk)) if n.startswith("before_restore_")}
        out2 = run(scn, "restore", ro, vb, guards=False)
        new_sv = sorted(n for n in os.listdir(os.path.join(ro, bk)) if n.startswith("before_restore_") and n not in taken)
        n_all = len(backed) - len(same_r)
        check(f"Saved first: {tgt}" in out and f"Not restored: {tgt}" in out
              and f"Unchanged: {len(same_r)}, saved first: {len(saved_r)}, restored: {n_all - 1}, failed: 1" in out
              and out.rstrip().endswith("Restore incomplete.") and "Restore complete." not in out, S("restore-readonly"),
              "the restore reports 'Not restored', 'failed: 1' and 'Restore incomplete.' for a read-only target (chmod 444)",
              out + "\nstderr:\n" + err)
        check(f"Unchanged: {len(backed) - 1}, saved first: 1, restored: 1, failed: 0" in out2
              and out2.rstrip().endswith("Restore complete.") and rb(os.path.join(ro, tgt)) == rb(os.path.join(ro, bk, "files", tgt)),
              S("restore-rerun"), "once the file is writable again, the same restore skips what it restored and finishes", out2)
        check(len(new_sv) == 1 and re.fullmatch(r"before_restore_\d{4}-\d{2}-\d{2}_\d{6}_\d+", new_sv[0])
              and snapshot(os.path.join(ro, bk, new_sv[0])) == {tgt: sha(live_ro)}
              and all(snapshot(os.path.join(ro, bk, n)) == s for n, s in taken.items()), S("restore-unique"),
              "a rerun whose before_restore_<date>_<time> name is taken saves into a new folder with a number after "
              "the name, and changes no earlier folder", out2 + f"\nnew folders: {new_sv}")
        # Both copies of one file (live and backup) identical but unreadable: never counted as "Unchanged".
        ur = copy_kit(restored, "restore-unreadable")
        unread = [os.path.join(ur, tgt), os.path.join(ur, bk, "files", tgt)]
        for p in unread:
            os.chmod(p, 0)
        try:
            out, err = run_split(scn, "restore", ur, vb)
        finally:
            for p in unread:
                os.chmod(p, 0o644)
        check(f"Not restored (its current copy could not be saved first): {tgt}" in out
              and f"Unchanged: {len(backed) - 1}, saved first: 0, restored: 0, failed: 1" in out
              and out.rstrip().endswith("Restore incomplete."), S("restore-unreadable"),
              "the restore never counts a file it cannot read as unchanged: with both copies unreadable it says "
              "'Not restored' and 'failed: 1'", out + "\nstderr:\n" + err)
        # §§ UNDO_VERSION_FILES (undo step 5)
        out = run(scn, "undo-version-files", restored, dict(values, BACKUP_FOLDER="_update_backup_none"))
        check(out.strip() == "No backup files in _update_backup_none" and os.path.isfile(os.path.join(restored, "KIT_VERSION.txt"))
              and not os.path.exists(os.path.join(restored, "_update_backup_none")), S("undo-version-missing"),
              "undo-version-files refuses a backup folder that does not exist, and moves nothing", out)
        out = run(scn, "undo-version-files", restored, vb, guards=False)
        check(lines_of(out) == ["Moved: 0, failed: 0", "Move complete."]
              and all(os.path.isfile(os.path.join(restored, f)) for f in ("KIT_VERSION.txt", "MANIFEST.sha256"))
              and not os.path.exists(os.path.join(restored, bk, "added_by_update")), S("undo-version-kept"),
              "undo-version-files moves nothing when the backup holds both version files", out)
        nv = copy_kit(kit, "noversion")
        for f in ("KIT_VERSION.txt", "MANIFEST.sha256"):
            os.remove(os.path.join(nv, bk, "files", f))
        o_r = run(scn, "restore", nv, vb, guards=False)
        out = run(scn, "undo-version-files", nv, vb, guards=False)
        ab = os.path.join(nv, bk, "added_by_update")
        moved_ok = all(not os.path.exists(os.path.join(nv, f)) and os.path.isfile(os.path.join(ab, f))
                       and rb(os.path.join(ab, f)) == rb(os.path.join(new_un, f)) for f in ("KIT_VERSION.txt", "MANIFEST.sha256"))
        check("No KIT_VERSION.txt in the backup" in o_r and o_r.rstrip().endswith("Restore complete.")
              and sorted(lines_of(out)) == sorted([f"Moved into {bk}/added_by_update: KIT_VERSION.txt",
                                                   f"Moved into {bk}/added_by_update: MANIFEST.sha256",
                                                   "Moved: 2, failed: 0", "Move complete."]) and moved_ok,
              S("undo-version-moved"), "for a kit that had no version files, the restore says so, and undo-version-files "
              "moves the update's two version files into added_by_update", o_r[-400:] + "\n" + out)
        shutil.copyfile(os.path.join(new_un, "KIT_VERSION.txt"), os.path.join(nv, "KIT_VERSION.txt"))
        out = run(scn, "undo-version-files", nv, vb, guards=False)
        check(lines_of(out) == [f"Not moved (already in {bk}/added_by_update): KIT_VERSION.txt", "Moved: 0, failed: 1",
                                "Move complete."] and os.path.isfile(os.path.join(nv, "KIT_VERSION.txt")),
              S("undo-version-again"), "undo-version-files never overwrites a file already in added_by_update", out)
    if scn == "A" and emit:
        emit_fixture(emit, pristine, shared, new_zip, new_version, new_sha, facts, decisions, kit, cbp, merges)
    out = run(scn, "delete-temp", kit, values, expect_guard="ask")
    check(not os.path.exists(stage), S("step21"), "step 21 deletes the temporary folder", out)

    # §§ FINAL_ASSERTIONS
    post = snapshot(kit)
    locs = {loc: (g, p) for g, p, loc in classes}
    replaced = {loc for g, p, loc in classes if g in ("UPDATE", "REFRESH", "NEW")} | {cbp[p][1] for p in takes}
    merged_locs = {cbp[p][1] for p in merges}
    removed_locs = {cbp[p][1] for p in removes}
    bkfiles = {r[len(bk) + 7:]: h for r, h in post.items() if r.startswith(bk + "/files/")}
    want_bk = {l for l in (replaced | merged_locs | removed_locs | {"KIT_VERSION.txt", "MANIFEST.sha256"}) if l in pre}
    bad = [f"backup of {r} differs from the file before the update" for r, h in bkfiles.items() if pre.get(r) != h]
    if set(bkfiles) != want_bk:
        bad.append(f"backed up {sorted(set(bkfiles) ^ want_bk)[:10]} (difference from the expected set)")
    check(not bad, S("backup"), f"every replaced or moved file has a byte-exact backup ({len(bkfiles)} files)", "\n".join(bad[:20]))
    bad = [l for l in replaced if post.get(l) != NM.get(locs[l][1])]
    check(not bad, S("replaced"), f"all {len(replaced)} replaced and new files are the new release's", "\n".join(sorted(bad)[:20]))
    bad = [l for l in merged_locs if post.get(l) in (NM.get(locs[l][1]), pre.get(l))]
    check(not bad, S("merged"), f"all {len(merged_locs)} merged files differ from both the new release and the user's copy",
          "\n".join(bad))
    left = [loc for g, p, loc in classes if g != "VERSION" and loc not in replaced | merged_locs | removed_locs]
    bad = [l for l in left if post.get(l) != pre.get(l)]
    check(not bad, S("left-alone"), f"all {len(left)} files the plan left alone are unchanged (kept, removed by you, linked, same)",
          "\n".join(bad[:20]))
    bad = [l for l in removed_locs if l in post or bkfiles.get(l) != pre.get(l)]
    check(not bad, S("moved"), f"the {len(removed_locs)} moved files are gone from the kit and in the backup", "\n".join(bad))
    outside_pre = {r: h for r, h in pre.items() if r not in locs and r != "MANIFEST.sha256"}
    outside_post = {r: h for r, h in post.items() if r not in locs and r != "MANIFEST.sha256" and not r.startswith(bk + "/")}
    check(outside_pre == outside_post and snapshot(shared) == pre_shared, S("outside"),
          f"nothing outside the kit files changed ({len(outside_pre)} files: research projects, tools, CLAUDE.local.md, "
          "personal settings, the user's skills, the link and its target)",
          repr(sorted(set(outside_pre.items()) ^ set(outside_post.items()))[:10]))
    gsh = rb(os.path.join(kit, ".claude", "hooks", "guard.sh"))
    r = subprocess.run([BASH, "-n", os.path.join(kit, ".claude", "hooks", "guard.sh")], capture_output=True)
    check(b"\r" not in gsh and r.returncode == 0, S("guard-lf"), "guard.sh has LF line endings again and parses", "")
    sk = os.path.join(kit, ".claude", "skills")
    ok = all(os.path.isdir(os.path.join(kit, "_parked_skills", s)) and not os.path.exists(os.path.join(sk, s)) for s in R_PACK)
    new_dirs = {p.split("/")[2] for p in NM if p.startswith(".claude/skills/")} - {p.split("/")[2] for p in BM if p.startswith(".claude/skills/")}
    pre_dirs = {r.split("/")[2] for r in pre if r.startswith(".claude/skills/")}
    post_dirs = {r.split("/")[2] for r in post if r.startswith(".claude/skills/")}
    check(ok and post_dirs - pre_dirs <= new_dirs, S("parked"),
          "the R pack is still parked, and .claude/skills/ gained only the new release's new skills",
          f"new folders: {sorted(post_dirs - pre_dirs)}")
    try:
        st = json.loads(rt(os.path.join(kit, ".claude", "settings.json")))
        asks = st["permissions"]["ask"]
        ok = all(a in asks for a in USER_ASK) and all(d in st["permissions"]["deny"]
                                                      for d in json.loads(rt(os.path.join(new_un, ".claude", "settings.json")))["permissions"]["deny"])
    except (ValueError, KeyError):
        ok = False
    check(ok and post.get("KIT_VERSION.txt") == sha(rb(os.path.join(new_un, "KIT_VERSION.txt")))
          and post.get("MANIFEST.sha256") == sha(rb(os.path.join(new_un, "MANIFEST.sha256"))), S("final"),
          "settings.json parses and holds the user's three ask rules and every new deny rule; "
          "KIT_VERSION.txt and MANIFEST.sha256 are the new release's", "")
    if scn == "A":
        sc = rt(os.path.join(kit, ".claude/skills/science-communication/SKILL.md"))
        pp = rt(os.path.join(kit, ".claude/hooks/protected-paths.txt"))
        check(HOUSE_RULE in sc and "(revised in the next release)" in sc and pp.endswith("\n".join(USER_PROTECTED) + "\n")
              and "(next release)" in pp, S("merge-content"),
              "the merged files hold both the user's lines and the new release's changes", "")

    # §§ GUARDS
    bad = [f"{c} ({g}): {d}, expected {e}" for s, c, g, d, e in guard_log if s == scn and d != e]
    n = len([1 for s, *_ in guard_log if s == scn])
    check(not bad, S("guards"), f"{n} guard decisions: no opinion on every command, and a prompt before step 21's "
          "deletion, from both the base release's guard.sh and kit/'s", "\n".join(bad[:20]))

# §§ EMIT_FIXTURE (for dev/test_update.ps1 on Windows)
def emit_fixture(dest, pristine, shared, new_zip, new_version, new_sha, facts, decisions, kit, cbp, merges):
    os.makedirs(dest, exist_ok=True)
    zp = os.path.join(dest, "update_fixture_A.zip")
    exp = expected_a(facts, manifest(os.path.join(pristine, "MANIFEST.sha256")), shell="ps")
    with zipfile.ZipFile(zp, "w", zipfile.ZIP_DEFLATED) as zf:
        for root, dirs, files in os.walk(pristine, followlinks=False):
            for d in list(dirs):
                if os.path.islink(os.path.join(root, d)):
                    dirs.remove(d)
            for f in files:
                full = os.path.join(root, f)
                zf.write(full, "kit/" + TOP + "/" + os.path.relpath(full, pristine).replace(os.sep, "/"))
        for root, dirs, files in os.walk(shared):
            for f in files:
                full = os.path.join(root, f)
                zf.write(full, "shared/" + os.path.relpath(full, shared).replace(os.sep, "/"))
        zf.write(base_zip, "releases/base.zip")
        zf.write(new_zip, "releases/new.zip")
        zf.writestr("expected_groups.tsv", "".join(f"{g}\t{p}\t{loc}\n" for p, (g, loc) in sorted(exp.items())))
        zf.writestr("decisions.txt", "".join(f"{a} {p}\n" for a, p in decisions))
        for p in merges:
            zf.write(os.path.join(kit, cbp[p][1]), "merged/" + cbp[p][1])
        zf.writestr("values.tsv", "".join(f"{k}\t{v}\n" for k, v in (
            ("BASE_VERSION", BASE_VERSION), ("BASE_SHA256", BASE_SHA), ("NEW_VERSION", new_version),
            ("NEW_SHA256", new_sha), ("LINK", ".claude/skills/grant-prospecting"), ("LINK_TARGET", "shared"),
            ("NEW_KEY_LINE", NEW_KEY_LINE), ("HOUSE_RULE", HOUSE_RULE), ("TEAM_ASK", USER_ASK[0]),
            ("TEAM_FOLDER", USER_PROTECTED[1]), ("SHIPPED_DENY", "Bash(sudo *)"))))
    res("PASS", "A-emit", f"wrote the Windows fixture {zp}")

# §§ MAIN
try:
    if opts["scenario"] in ("A", "all"):
        d = os.path.join(work, "A")
        kit, shared, facts = build_fixture(d)
        nz = build_synthetic(d, CUR_VERSION, facts)
        bm = manifest(os.path.join(kit, "MANIFEST.sha256"))
        scenario("A", nz, CUR_VERSION, kit, shared, facts, expected=expected_a(facts, bm),
                 decide=lambda c: decide_a(c, facts), emit=opts["emit"])
    if opts["scenario"] in ("B", "all"):
        d = os.path.join(work, "B")
        kit, shared, facts = build_fixture(d)
        nz, err = build_real(d, CUR_VERSION)
        if not nz:
            res("FAIL", "B-build", "dev/build_release.sh could not build kit/ as the new release:\n      " + err.strip()[:1500])
        else:
            stage = os.path.join(kit, STAGE)
            scenario("B", nz, CUR_VERSION, kit, shared, facts,
                     decide=lambda c: decide_b(c, os.path.join(stage, "base", TOP), os.path.join(stage, "new", TOP), kit))
except SystemExit:
    raise
except Exception as e:  # report, do not hide, a harness error
    import traceback
    res("FAIL", "harness", "the harness stopped with an error:\n" + traceback.format_exc())
finally:
    if opts["keep"]:
        print(f"Fixtures kept in {work}")
    else:
        shutil.rmtree(work, ignore_errors=True)

print()
print(f"TOTAL {len(results)}  PASS {results.count('PASS')}  FAIL {results.count('FAIL')}")
sys.exit(1 if "FAIL" in results else 0)
PY
