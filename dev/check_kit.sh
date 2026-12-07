#!/usr/bin/env bash
# check_kit.sh: run the release gates G1 to G13 (brief section 12; G12 and G13 from the update design, section
# 6.8) that can run on Linux or macOS.
#
# Usage:
#   bash dev/check_kit.sh [--pre-build] [--skip-battery] [--version vX.Y.Z[-rc.N]] [--out DIR]
#
#   --pre-build  skip the gates that need a built archive (G9, and the archive match in G10 and G12); use while
#                kit/ is still being written. A release needs a full run, after dev/build_release.sh. G13 (the
#                update harness, dev/test_update.sh) still runs, or warns when the previous release's zip is missing.
#   --skip-battery  do not run the guard battery (run-tests.sh); for quick checks while the guards are being
#                edited. A release needs a run with the battery.
#   --version    the release to check (default: the "Version" in INSTALL_FOR_AGENTS.md's "Current release")
#   --out DIR    where dev/build_release.sh wrote the archive (same default as build_release.sh)
#
# Prints one line per finding (PASS, FAIL, WARN or SKIP, with the gate id), then a TOTAL/PASS/FAIL/WARN line.
# Exit code: 0 when nothing failed, 1 when any gate failed, 2 for bad usage. It reads the repository and the
# archive; the only things it writes are short-lived folders inside dev/ (awk shims for the guard battery) and
# the output folder (an unpacked copy of the archive for G9), both removed before it exits. The guard battery
# itself builds and deletes its own fixture under kit/.claude/hooks/tests/, and dev/test_update.sh (G13) its own
# fixtures in a dev/.test_update_* folder.
#
# Not automated (review by hand): guard.ps1 against brief 5.7 when PowerShell is not installed, organization
# names (G8), and whether each cross-referenced section name exists (G7).
#
# Known exceptions live in dev/check_allowlist.tsv: gate, path (or *), a substring of the line, and the reason.

# §§ PREAMBLE
set -uo pipefail

pre_build=0
skip_battery=0
version=""
out_dir=""
while [ "$#" -gt 0 ]; do
  case "$1" in
    --pre-build) pre_build=1; shift ;;
    --skip-battery) skip_battery=1; shift ;;
    --version) [ "$#" -ge 2 ] || { echo "check_kit: --version needs a value" >&2; exit 2; }; version="$2"; shift 2 ;;
    --out) [ "$#" -ge 2 ] || { echo "check_kit: --out needs a folder" >&2; exit 2; }; out_dir="$2"; shift 2 ;;
    -h|--help) sed -n '2,28p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) echo "check_kit: unknown argument $1" >&2; exit 2 ;;
  esac
done

script_dir=$(cd "$(dirname "$0")" && pwd -P)
repo_root=$(cd "$script_dir/.." && pwd -P)
if [ -z "$out_dir" ]; then
  project_dir=$(cd "$repo_root/../.." && pwd -P)
  if [ -f "$project_dir/DECISIONS.md" ]; then
    out_dir="$project_dir/out"
  else
    out_dir=""
  fi
fi
if ! command -v python3 >/dev/null 2>&1; then
  echo "check_kit: python3 is needed (standard library only)" >&2
  exit 2
fi

# §§ GATES (embedded Python, standard library only)
python3 - "$repo_root" "$out_dir" "$version" "$pre_build" "$skip_battery" <<'PY'
import hashlib
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
import zipfile

repo, out_dir, version, pre_build, skip_battery = sys.argv[1:6]
pre_build = pre_build == "1"
skip_battery = skip_battery == "1"
kit = os.path.join(repo, "kit")
dev = os.path.join(repo, "dev")
REPO_SLUG = "brhkim/daaf-lite-starter-kit"
TOP = "daaf-lite-starter-kit"

# §§ CONSTANTS (brief sections 3, 5.2 and 7)
SKILLS = sorted([
    "kit-setup", "research-orchestrator", "data-scientist", "coding-standards", "science-communication",
    "tidyverse", "ggplot2", "fixest", "tidymodels", "r-stats",
    "skill-authoring", "agent-authoring", "workflow-extension", "grant-prospecting",
])
AGENTS = ["adversarial-reviewer", "code-scout", "coding-assistant"]
REQUIRED_FILES = [
    "CLAUDE.md", "DAAF_LITE_README.md", "LICENSE", "NOTICE.md",
    ".claude/settings.json",
    ".claude/hooks/guard.ps1", ".claude/hooks/guard.sh", ".claude/hooks/guard.awk",
    ".claude/hooks/protected-paths.txt",
    ".claude/hooks/README.md", ".claude/hooks/tests/cases.tsv", ".claude/hooks/tests/run-tests.ps1",
    ".claude/hooks/tests/run-tests.sh",
    ".claude/skills/kit-setup/references/interview.md", ".claude/skills/kit-setup/references/self-test.md",
    "research/README.md", "tools/README.md",
] + [f".claude/skills/coding-standards/references/{n}.md" for n in
     ("sas", "stata", "r", "python", "spss", "excel-exports")] + [
    f".claude/skills/research-orchestrator/references/{n}.md" for n in
    ("advisory-outline", "agent-briefs", "session-notes")]
TOP_ALLOWED = {"CLAUDE.md", "DAAF_LITE_README.md", "LICENSE", "NOTICE.md", ".claude",
               "research", "tools", "gitignore.example", ".gitattributes"}
FORBIDDEN = [".github", "AGENTS.md", "KIT_VERSION.txt", "MANIFEST.sha256", ".claude/settings.local.json",
             "CLAUDE.local.md", ".mcp.json", ".claude/rules", ".claude/output-styles", ".gitignore",
             "_parked_skills", ".claude/hooks/tests/fixture", "_daaf_lite_update"]
FORBIDDEN_PREFIX = ["_update_backup_"]  # an update's backup folders (_update_backup_YYYY-MM-DD/)
EXPECTED_DENY = [
    "PowerShell(Invoke-Expression *)", "PowerShell(runas *)", "PowerShell(sudo *)", "PowerShell(gsudo *)",
    "Bash(sudo *)", "Bash(su *)", "WebFetch(domain:pastebin.com)", "WebFetch(domain:paste.ee)",
    "WebFetch(domain:transfer.sh)", "WebFetch(domain:0x0.st)",
]
EXPECTED_ASK = [
    "Edit(**/data/raw/**)", "Edit(**/inputs/**)", "Edit(/CLAUDE.md)", "Edit(/.claude/settings.json)",
    "Edit(/.claude/hooks/**)", "Read(.env)", "Read(.Renviron)", "Read(~/.Renviron)", "Read(~/.netrc)",
    "PowerShell(Set-ExecutionPolicy *)",
]
SETUP_MARKER = ("- **Set up:** not yet. Type /kit-setup to fill in this block with a short interview, "
                "or edit it by hand.")
TEAM_KEYS = ["**Languages, most used first:**", "**Computers and shell:**", "**Version control:**",
             "**Commit scripts without asking**", "**Data rules:**", "(a) **Data agreement:**",
             "(b) **Minimum cell size**", "(c) **Rounding**", "(d) **Percentiles:**", "**Project folders:**",
             "**Deliverable formats:**", "**Kit maintainer**", "**Explaining code and tools:**"]
R_PACK = ["tidyverse", "ggplot2", "fixest", "r-stats", "tidymodels"]
CLAUDE_MD_EXCLUDES = ["**/_daaf_lite_update/**", "**/_update_backup_*/**"]

results = []
def res(status, gate, msg):
    results.append(status)
    print(f"{status:<4} {gate}: {msg}")

def read(path, mode="r"):
    with open(path, mode, **({} if "b" in mode else {"encoding": "utf-8", "errors": "replace"})) as fh:
        return fh.read()

def kit_files():
    out = []
    for root, dirs, names in os.walk(kit):
        dirs.sort()
        for n in sorted(names):
            full = os.path.join(root, n)
            out.append(os.path.relpath(full, kit).replace(os.sep, "/"))
    return out

def is_text(path):
    return b"\0" not in read(path, "rb")

# §§ ALLOWLIST
allow = []
allow_path = os.path.join(dev, "check_allowlist.tsv")
if os.path.exists(allow_path):
    for line in read(allow_path).splitlines():
        if not line.strip() or line.startswith("#"):
            continue
        parts = line.split("\t")
        if len(parts) >= 3:
            allow.append((parts[0], parts[1], parts[2]))
def allowed(gate, rel, line):
    return any(g == gate and (p == "*" or p == rel) and s in line for g, p, s in allow)

if not os.path.isdir(kit):
    res("FAIL", "G1", f"no kit/ folder at {kit}")
    print(f"TOTAL {len(results)}  PASS 0  FAIL 1  WARN 0")
    sys.exit(1)
FILES = kit_files()
TEXT = {rel: read(os.path.join(kit, rel)) for rel in FILES if is_text(os.path.join(kit, rel))}

# §§ G1_STRUCTURE
g1 = []
for rel in REQUIRED_FILES:
    if not os.path.isfile(os.path.join(kit, rel)):
        g1.append(f"missing {rel}")
skills_dir = os.path.join(kit, ".claude", "skills")
present = sorted(d for d in os.listdir(skills_dir) if os.path.isdir(os.path.join(skills_dir, d))) \
    if os.path.isdir(skills_dir) else []
for s in SKILLS:
    if s not in present:
        g1.append(f"missing skill folder .claude/skills/{s}/")
    elif not os.path.isfile(os.path.join(skills_dir, s, "SKILL.md")):
        g1.append(f"no SKILL.md in .claude/skills/{s}/")
for s in present:
    if s not in SKILLS:
        g1.append(f"skill not in brief section 3: .claude/skills/{s}/")
agents_dir = os.path.join(kit, ".claude", "agents")
agent_files = sorted(os.listdir(agents_dir)) if os.path.isdir(agents_dir) else []
if agent_files != [a + ".md" for a in AGENTS]:
    g1.append(f".claude/agents/ holds {agent_files}, expected {[a + '.md' for a in AGENTS]}")
for top in sorted(os.listdir(kit)):
    if top not in TOP_ALLOWED:
        g1.append(f"top-level entry not in brief section 3: {top}")
for rel in FORBIDDEN:
    if os.path.exists(os.path.join(kit, rel)):
        g1.append(f"must not be in kit/: {rel}")
for top in sorted(os.listdir(kit)):
    if any(top.startswith(pfx) for pfx in FORBIDDEN_PREFIX):
        g1.append(f"must not be in kit/: {top}")
for rel in FILES:
    if rel.split("/")[-1] == "AGENTS.md":
        g1.append(f"must not be in kit/: {rel}")
for bad in ("CLAUDE.md", ".claude"):
    if os.path.exists(os.path.join(repo, bad)):
        g1.append(f"must not be at the repository root: {bad}")
if g1:
    for m in g1:
        res("FAIL", "G1", m)
else:
    res("PASS", "G1", f"structure matches brief section 3 ({len(FILES)} files in kit/)")
if os.path.exists(os.path.join(kit, "gitignore.example")):
    res("PASS", "G1", "kit/gitignore.example ships by decision (DECISIONS 2026-11-29), though not in brief section 3's tree")

# §§ G2_RESIDUE
# The brief's residue pattern, except that a slash command must not follow a word character, so a
# "#!/usr/bin/env bash" line or a web address ending in /usage is not read as a Copilot command.
g2_re = re.compile(r"copilot|\.github/(skills|agents|copilot)|\.agent\.md|include-custom-instructions|"
                   r"(?<![\w.])/env\b|(?<![\w.])/usage|(?<![\w.])/limits|(?<![\w.])/fleet|"
                   r"(?<![\w.])/skills (list|reload)|ai credits|premium request|(?<![\w_])AGENTS\.md|allow-all|"
                   r"(?<![\w.])/yolo", re.I)
g2_bad, g2_ok = [], 0
for rel, text in TEXT.items():
    for n, line in enumerate(text.splitlines(), 1):
        if g2_re.search(line):
            if rel == "NOTICE.md" or "daaf-copilot-lite" in line.lower() or allowed("G2", rel, line):
                g2_ok += 1
            else:
                g2_bad.append(f"{rel}:{n}: {line.strip()[:140]}")
for m in g2_bad:
    res("FAIL", "G2", m)
if not g2_bad:
    res("PASS", "G2", f"no unexplained residue ({g2_ok} lineage or allowlisted hits)")

# §§ G3_FRONTMATTER
def frontmatter(text):
    if not text.startswith("---\n"):
        return None
    end = text.find("\n---\n", 4)
    if end < 0:
        return None
    data, key, mode, buf = {}, None, None, []
    def flush():
        if key is None:
            return
        if mode in (">", ">-", ">+"):
            data[key] = " ".join(l.strip() for l in buf if l.strip())
        elif mode in ("|", "|-", "|+"):
            data[key] = "\n".join(l.strip() for l in buf)
        else:
            items = [l.strip()[2:].strip() for l in buf if l.strip().startswith("- ")]
            data[key] = items if items else ""
    for line in text[4:end].split("\n"):
        if line and not line[0].isspace() and ":" in line and not line.startswith("- "):
            flush()
            k, v = line.split(":", 1)
            k, v = k.strip(), v.strip()
            if v in (">", ">-", ">+", "|", "|-", "|+", ""):
                key, mode, buf = k, v or "list", []
            else:
                data[k] = v.strip("'\"")
                key, mode, buf = None, None, []
        elif key is not None:
            buf.append(line)
    flush()
    return data

g3 = []
for s in SKILLS:
    p = os.path.join(skills_dir, s, "SKILL.md")
    if not os.path.isfile(p):
        continue
    fm = frontmatter(read(p))
    if fm is None:
        g3.append(f"{s}: no frontmatter")
        continue
    if fm.get("name") != s:
        g3.append(f"{s}: name is {fm.get('name')!r}, must equal the folder name")
    if not re.fullmatch(r"[a-z0-9]+(-[a-z0-9]+)*", str(fm.get("name", ""))) or len(str(fm.get("name", ""))) > 64:
        g3.append(f"{s}: name must be lower-case letters, digits and single hyphens, at most 64 characters")
    desc = fm.get("description", "")
    if not isinstance(desc, str) or not desc.strip():
        g3.append(f"{s}: empty description")
    elif len(desc) > 1024:
        g3.append(f"{s}: description is {len(desc)} characters (limit 1,024)")
    if "allowed-tools" in fm:
        g3.append(f"{s}: has allowed-tools (not allowed in this kit)")
for a in AGENTS:
    p = os.path.join(agents_dir, a + ".md")
    if not os.path.isfile(p):
        continue
    fm = frontmatter(read(p))
    if fm is None:
        g3.append(f"agent {a}: no frontmatter")
        continue
    if fm.get("name") != a:
        g3.append(f"agent {a}: name is {fm.get('name')!r}")
    if not fm.get("description"):
        g3.append(f"agent {a}: empty description")
    tools = fm.get("tools", "")
    tools = tools if isinstance(tools, list) else [t.strip() for t in str(tools).split(",") if t.strip()]
    if not tools:
        g3.append(f"agent {a}: no tools list")
    if "Agent" in tools or "Task" in tools:
        g3.append(f"agent {a}: tools include Agent or Task (no kit agent may launch another)")
    if fm.get("model") != "inherit":
        g3.append(f"agent {a}: model is {fm.get('model')!r}, must be inherit")
    sk = fm.get("skills", [])
    for name in (sk if isinstance(sk, list) else [sk]):
        if name and name not in present:
            g3.append(f"agent {a}: preloads skill {name!r}, which does not exist")
for m in g3:
    res("FAIL", "G3", m)
if not g3:
    res("PASS", "G3", "skill and agent frontmatter")

# §§ G4_SIZES
g4 = []
cl = TEXT.get("CLAUDE.md", "")
cl_lines = len(cl.splitlines())
if cl_lines > 250:
    g4.append(("FAIL", f"CLAUDE.md has {cl_lines} lines (at most 250; DECISIONS 2026-11-30)"))
elif cl_lines >= 200:
    g4.append(("WARN", f"CLAUDE.md has {cl_lines} lines (200 is the initial target; 250 the ceiling)"))
for s in present:
    p = os.path.join(skills_dir, s, "SKILL.md")
    if os.path.isfile(p):
        n = len(read(p).splitlines())
        if n > 500:
            g4.append(("FAIL", f"{s}/SKILL.md has {n} lines (at most about 450)"))
        elif n > 450:
            g4.append(("WARN", f"{s}/SKILL.md has {n} lines (at most about 450)"))
        if s == "kit-setup" and not 150 <= n <= 250:
            g4.append(("WARN", f"kit-setup/SKILL.md has {n} lines (about 200 expected)"))
for st, m in g4:
    res(st, "G4", m)
if not any(st == "FAIL" for st, _ in g4):
    res("PASS", "G4", f"sizes (CLAUDE.md {cl_lines} lines)")

# §§ G5_SETTINGS
g5 = []
sp = os.path.join(kit, ".claude", "settings.json")
settings = None
if os.path.isfile(sp):
    try:
        settings = json.loads(read(sp))
    except ValueError as e:
        g5.append(f"settings.json does not parse: {e}")
    if shutil.which("jq"):
        r = subprocess.run(["jq", "empty", sp], capture_output=True, text=True)
        if r.returncode != 0:
            g5.append(f"jq cannot parse settings.json: {r.stderr.strip()}")
if isinstance(settings, dict):
    perms = settings.get("permissions", {})
    deny, ask = perms.get("deny", []), perms.get("ask", [])
    if len(deny) != 10 or sorted(deny) != sorted(EXPECTED_DENY):
        g5.append(f"deny rules differ from brief 5.2 ({len(deny)} found): "
                  f"missing {sorted(set(EXPECTED_DENY) - set(deny))}, extra {sorted(set(deny) - set(EXPECTED_DENY))}")
    if len(ask) != 10 or sorted(ask) != sorted(EXPECTED_ASK):
        g5.append(f"ask rules differ from brief 5.2 ({len(ask)} found): "
                  f"missing {sorted(set(EXPECTED_ASK) - set(ask))}, extra {sorted(set(ask) - set(EXPECTED_ASK))}")
    rules = deny + ask
    if not any(r.startswith("PowerShell(") for r in rules) or not any(r.startswith("Bash(") for r in rules):
        g5.append("needs at least one PowerShell(...) rule alongside the Bash(...) rules")
    if perms.get("disableBypassPermissionsMode") != "disable":
        g5.append('permissions.disableBypassPermissionsMode must be "disable"')
    if "allow" in perms:
        g5.append("permissions.allow is present (the brief ships no allow rules)")
    if settings.get("autoMemoryEnabled") is not False:
        g5.append("autoMemoryEnabled must be false")
    env = settings.get("env", {})
    if env.get("CLAUDE_CODE_DISABLE_EXPLORE_PLAN_AGENTS") != "1" or env.get("CLAUDE_CODE_MAX_SUBAGENT_SPAWN_DEPTH") != "1":
        g5.append("env must set CLAUDE_CODE_DISABLE_EXPLORE_PLAN_AGENTS and CLAUDE_CODE_MAX_SUBAGENT_SPAWN_DEPTH to \"1\"")
    if settings.get("skillListingBudgetFraction") != 0.03:
        g5.append("skillListingBudgetFraction must be 0.03")
    if settings.get("claudeMdExcludes") != CLAUDE_MD_EXCLUDES:
        g5.append(f"claudeMdExcludes must be exactly {CLAUDE_MD_EXCLUDES} (DECISIONS 2026-12-03, update question 3)")
    def keys(o):
        if isinstance(o, dict):
            for k, v in o.items():
                yield k
                yield from keys(v)
        elif isinstance(o, list):
            for v in o:
                yield from keys(v)
    for bad in ("defaultMode", "disableAutoMode", "autoMode"):
        if bad in set(keys(settings)):
            g5.append(f"must not set {bad}")
    groups = settings.get("hooks", {}).get("PreToolUse", [])
    by = {g.get("matcher"): g for g in groups if isinstance(g, dict)}
    if sorted(by) != ["Bash", "PowerShell"] or len(groups) != 2:
        g5.append(f"PreToolUse must have exactly two groups, matchers PowerShell and Bash (found {sorted(by)})")
    for matcher, script in (("PowerShell", "guard.ps1"), ("Bash", "guard.sh")):
        hs = by.get(matcher, {}).get("hooks", [])
        if len(hs) != 1:
            g5.append(f"{matcher} group must hold one hook")
            continue
        h = hs[0]
        text = " ".join([str(h.get("command", ""))] + [str(x) for x in h.get("args", [])])
        if "${CLAUDE_PROJECT_DIR}/.claude/hooks/" + script not in text:
            g5.append(f"{matcher} hook must run ${{CLAUDE_PROJECT_DIR}}/.claude/hooks/{script}")
        if h.get("onFailure") != "continue":
            g5.append(f'{matcher} hook must set onFailure "continue"')
        if matcher == "Bash" and not str(h.get("command", "")).startswith("bash "):
            g5.append("Bash hook must start with 'bash ' so a lost executable bit does not matter")
        if matcher == "PowerShell" and h.get("command") != "powershell.exe":
            g5.append("PowerShell hook must run powershell.exe in exec form (args)")
for m in g5:
    res("FAIL", "G5", m)
if settings is not None and not g5:
    res("PASS", "G5", "settings.json: 10 deny and 10 ask rules, hooks, memory, env, mode keys and claudeMdExcludes")

# §§ G6_GUARDS
hooks_dir = os.path.join(kit, ".claude", "hooks")
gsh, gps = os.path.join(hooks_dir, "guard.sh"), os.path.join(hooks_dir, "guard.ps1")
runner = os.path.join(hooks_dir, "tests", "run-tests.sh")
g6_fail = 0
for p in (gsh, gps):
    if not os.path.isfile(p):
        res("FAIL", "G6", f"missing {os.path.relpath(p, kit)}"); g6_fail += 1
for p in (gsh, runner):
    if os.path.isfile(p):
        r = subprocess.run(["bash", "-n", p], capture_output=True, text=True)
        if r.returncode:
            res("FAIL", "G6", f"bash -n {os.path.relpath(p, kit)}: {r.stderr.strip()}"); g6_fail += 1
for p in (gsh, gps):
    if os.path.isfile(p):
        data = read(p, "rb")
        if any(b > 127 for b in data):
            res("FAIL", "G6", f"{os.path.relpath(p, kit)} is not pure ASCII"); g6_fail += 1
        if b"\r" in data:
            res("FAIL", "G6", f"{os.path.relpath(p, kit)} has CR line endings"); g6_fail += 1
if os.path.isfile(gsh):
    if shutil.which("shellcheck"):
        r = subprocess.run(["shellcheck", "-s", "bash", gsh], capture_output=True, text=True)
        if r.returncode:
            res("FAIL", "G6", "shellcheck -s bash guard.sh:\n" + r.stdout.strip()[:3000]); g6_fail += 1
    else:
        res("WARN", "G6", "shellcheck not installed; guard.sh not linted")
    bash4 = [r"\bdeclare\s+-[a-zA-Z]*[An]", r"\blocal\s+-[a-zA-Z]*[An]", r"\bmapfile\b", r"\breadarray\b",
             r"\$\{[^}]*(,,|\^\^)\}", r"\bcoproc\b", r"&>>", r"\[\[\s+-v\s", r"\bshopt\s+-s\s+globstar",
             r"\$EPOCHSECONDS", r"\bwait\s+-n\b"]
    for n, line in enumerate(read(gsh).splitlines(), 1):
        if line.lstrip().startswith("#"):
            continue
        for pat in bash4:
            if re.search(pat, line):
                res("WARN", "G6", f"guard.sh:{n} may need bash 4 or later ({pat}): {line.strip()[:100]}")
if os.path.isfile(gps):
    pw = shutil.which("pwsh") or shutil.which("powershell")
    if pw:
        cmd = ("$e=$null; [void][System.Management.Automation.Language.Parser]::ParseFile('%s',[ref]$null,[ref]$e);"
               " if ($e) { $e | ForEach-Object { $_.Message }; exit 1 }" % gps.replace("'", "''"))
        r = subprocess.run([pw, "-NoProfile", "-NonInteractive", "-Command", cmd], capture_output=True, text=True)
        if r.returncode:
            res("FAIL", "G6", "guard.ps1 does not parse: " + r.stdout.strip()[:500]); g6_fail += 1
    else:
        res("WARN", "G6", "PowerShell not installed: review guard.ps1 statically against brief 5.7; "
            "run run-tests.ps1 on Windows")

# The battery, once per distinct awk found, through a folder of awk shims kept inside dev/.
awks = {}
for name in ("awk", "gawk", "mawk", "nawk", "original-awk"):
    p = shutil.which(name)
    if p:
        awks.setdefault(os.path.realpath(p), (name, p))
bb = shutil.which("busybox")
if bb and subprocess.run([bb, "awk", "BEGIN{exit 0}"], capture_output=True).returncode == 0:
    awks.setdefault("busybox-awk", ("busybox awk", bb))
if skip_battery:
    res("SKIP", "G6", "guard battery not run (--skip-battery)")
elif not os.path.isfile(runner):
    res("FAIL", "G6", "no run-tests.sh to run"); g6_fail += 1
elif not awks:
    res("FAIL", "G6", "no awk found"); g6_fail += 1
else:
    shim_root = tempfile.mkdtemp(prefix=".check_kit_awk_", dir=dev)
    try:
        for i, (key, (name, path)) in enumerate(sorted(awks.items())):
            d = os.path.join(shim_root, str(i))
            os.makedirs(d)
            shim = os.path.join(d, "awk")
            if name == "busybox awk":
                with open(shim, "w") as fh:
                    fh.write('#!/bin/sh\nexec %s awk "$@"\n' % path)
                os.chmod(shim, 0o755)
            else:
                os.symlink(path, shim)
            envp = dict(os.environ, PATH=d + os.pathsep + os.environ.get("PATH", ""))
            try:
                r = subprocess.run(["bash", runner], cwd=os.path.dirname(runner), env=envp,
                                   capture_output=True, text=True, timeout=900)
                tail = [l for l in r.stdout.splitlines() if "TOTAL" in l]
                summary = tail[-1].strip() if tail else "(no TOTAL line)"
                if r.returncode == 0:
                    res("PASS", "G6", f"run-tests.sh with {name} ({os.path.basename(key)}): {summary}")
                else:
                    fails = [l for l in r.stdout.splitlines() if "FAIL" in l][:20]
                    res("FAIL", "G6", f"run-tests.sh with {name}: {summary}\n      " + "\n      ".join(fails))
                    g6_fail += 1
            except subprocess.TimeoutExpired:
                res("FAIL", "G6", f"run-tests.sh with {name} took longer than 900 seconds"); g6_fail += 1
    finally:
        shutil.rmtree(shim_root, ignore_errors=True)
if not g6_fail:
    res("PASS", "G6", "guard scripts: syntax, ASCII, line endings")

# §§ G7_CROSS_REFERENCES
g7 = []
skill_of = lambda rel: rel.split("/")[2] if rel.startswith(".claude/skills/") and rel.count("/") >= 3 else None
def lines_matching(text, pattern, rel):
    """Yield (match, line) for each match, skipping lines the allowlist excuses for G7."""
    for line in text.splitlines():
        if allowed("G7", rel, line):
            continue
        for m in re.finditer(pattern, line):
            yield m
for rel, text in TEXT.items():
    if rel.startswith(".claude/hooks/tests/"):
        continue
    for m in lines_matching(text, r"(?<![\w-])\.claude/skills/([A-Za-z0-9_-]+)", rel):
        if m.group(1) not in present:
            g7.append(f"{rel}: names .claude/skills/{m.group(1)}, which does not exist")
    for m in lines_matching(text, r"(?<![\w-])\.claude/agents/([A-Za-z0-9_-]+)\.md", rel):
        if m.group(1) not in AGENTS:
            g7.append(f"{rel}: names .claude/agents/{m.group(1)}.md, which does not exist")
    for m in lines_matching(text, r"(?<![\w-])\.claude/hooks/([A-Za-z0-9_./-]+)", rel):
        target = m.group(1).rstrip("./")
        if target and not os.path.exists(os.path.join(hooks_dir, target)):
            g7.append(f"{rel}: names .claude/hooks/{target}, which does not exist")
    for m in lines_matching(text, r"(?<![\w-])([a-z0-9-]+)/(references|templates)/([A-Za-z0-9_.-]+\.md)", rel):
        if m.group(1) in SKILLS and not os.path.isfile(os.path.join(skills_dir, m.group(1), m.group(2), m.group(3))):
            g7.append(f"{rel}: names {m.group(0)}, which does not exist")
    own = skill_of(rel)
    if own:
        lines = text.splitlines()
        for i, line in enumerate(lines):
            if allowed("G7", rel, line):
                continue
            # a pointer may name its skill on the same line or the line before (wrapped prose)
            context = (lines[i - 1] if i else "") + " " + line
            for m in re.finditer(r"(?<![\w/.-])(references|templates)/([A-Za-z0-9_.-]+\.md)", line):
                if not os.path.isfile(os.path.join(skills_dir, own, m.group(1), m.group(2))):
                    elsewhere = [s for s in present if os.path.isfile(os.path.join(skills_dir, s, m.group(1), m.group(2)))]
                    if elsewhere:
                        if not any(s in context for s in elsewhere):
                            res("WARN", "G7", f"{rel}: `{m.group(0)}` is not in {own}/ but in {elsewhere}; name the skill")
                    else:
                        g7.append(f"{rel}: names {m.group(0)}, which is not in {own}/")
ro = TEXT.get(".claude/skills/research-orchestrator/SKILL.md", "")
sec = ro.split("## Which skill for what", 1)
if len(sec) < 2:
    g7.append("research-orchestrator/SKILL.md has no '## Which skill for what' section (kit-setup edits it)")
else:
    table = sec[1].split("\n## ", 1)[0]
    for name in re.findall(r"^\|\s*`([a-z0-9-]+)`", table, re.M):
        if name not in present:
            g7.append(f"research-orchestrator 'Which skill for what' names {name}, which does not exist")
    for name in R_PACK + ["grant-prospecting"]:
        row = [l for l in table.splitlines() if l.startswith(f"| `{name}`")]
        if not row or "(removable)" not in row[0]:
            g7.append(f"research-orchestrator 'Which skill for what': the {name} row must say '(removable)' "
                      "(kit-setup marks parked packs there)")
# The contract between kit-setup and the files it edits.
if SETUP_MARKER not in cl.splitlines():
    g7.append("CLAUDE.md lacks the exact 'Set up' line of brief 8.1 (kit-setup replaces its 'not yet')")
if '**If "Set up" says "not yet"**' not in cl:
    g7.append("CLAUDE.md lacks the paragraph beginning **If \"Set up\" says \"not yet\"**")
team = cl.split("## Team settings", 1)[1].split("\n## ", 1)[0] if "## Team settings" in cl else ""
for k in TEAM_KEYS:
    if k not in team:
        g7.append(f"CLAUDE.md Team settings lacks the key {k} (kit-setup edits it)")
cs = TEXT.get(".claude/skills/coding-standards/SKILL.md", "")
if "- **Program paths and environments:**" not in cs:
    g7.append("coding-standards lacks the '- **Program paths and environments:**' bullet (kit-setup edits it)")
if "Remove what you do not use" not in TEXT.get("DAAF_LITE_README.md", ""):
    g7.append("DAAF_LITE_README.md lacks the 'Remove what you do not use' table (kit-setup edits it)")
pp = TEXT.get(".claude/hooks/protected-paths.txt", "")
pp_lines = [l.strip() for l in pp.splitlines() if l.strip() and not l.strip().startswith("#")]
if pp_lines != ["data/raw/", "inputs/"]:
    g7.append(f"protected-paths.txt holds {pp_lines}, expected ['data/raw/', 'inputs/']")
for m in g7:
    res("FAIL", "G7", m)
if not g7:
    res("PASS", "G7", "file references, skill table, and the kit-setup edit targets exist")

# §§ G8_NEUTRALITY
# Counts of three or more ("when two skills overlap" is ordinary prose, not a count of the kit's skills).
count_re = re.compile(r"\b([3-9]|\d{2,}|three|four|five|six|seven|eight|nine|ten|eleven|twelve|thirteen|"
                      r"fourteen|fifteen|sixteen)\s+(?:[A-Za-z-]+\s+)?(skills|agents)\b", re.I)
g8 = []
for rel, text in TEXT.items():
    if rel == "LICENSE" or rel.startswith(".claude/hooks/tests/"):
        continue
    for n, line in enumerate(text.splitlines(), 1):
        if count_re.search(line) and not allowed("G8", rel, line):
            g8.append(f"{rel}:{n}: {line.strip()[:140]}")
for m in g8:
    res("FAIL", "G8", "hard-coded count of skills or agents: " + m)
if not g8:
    res("PASS", "G8", "no hard-coded skill or agent counts (organization names: review by hand)")

# §§ G9_ARCHIVE
inst_path = os.path.join(repo, "INSTALL_FOR_AGENTS.md")
inst = read(inst_path) if os.path.isfile(inst_path) else ""
def block_value(label):
    m = re.search(r"\*\*" + re.escape(label) + r":\*\* `([^`]*)`", inst)
    return m.group(1) if m else None
if not version:
    version = block_value("Version") or ""
zip_name = f"{TOP}-{version}.zip"
zip_path = os.path.join(out_dir, zip_name) if out_dir else ""
archive_sha = archive_count = None
if pre_build:
    res("SKIP", "G9", "pre-build run: no archive checked")
elif not version:
    res("FAIL", "G9", "no version given and none found in INSTALL_FOR_AGENTS.md")
elif not zip_path or not os.path.isfile(zip_path):
    res("FAIL", "G9", f"no archive {zip_name} in {out_dir or '(no --out folder)'}; run dev/build_release.sh {version}")
else:
    g9 = []
    zbytes = read(zip_path, "rb")
    archive_sha = hashlib.sha256(zbytes).hexdigest()
    with zipfile.ZipFile(zip_path) as zf:
        infos = zf.infolist()
        names = [i.filename for i in infos]
        if names != sorted(names):
            g9.append("entries are not sorted")
        if any(not n.startswith(TOP + "/") for n in names):
            g9.append(f"not everything is under one top folder {TOP}/")
        files_in = {i.filename[len(TOP) + 1:]: zf.read(i) for i in infos if not i.filename.endswith("/")}
        archive_count = len(files_in)
        for i in infos:
            mode = (i.external_attr >> 16) & 0o777
            if not i.filename.endswith("/") and mode & 0o111:
                g9.append(f"executable bit set: {i.filename}")
        for need in (".claude/settings.json", ".claude/hooks/guard.sh", "KIT_VERSION.txt", "MANIFEST.sha256"):
            if need not in files_in:
                g9.append(f"missing {need}")
        for rel, data in files_in.items():
            if b"\0" not in data and b"\r" in data:
                g9.append(f"CR line endings: {rel}")
            if rel.split("/")[0] == "dev" or rel.split("/")[-1] in ("build_release.sh", "check_kit.sh", "RELEASING.md"):
                g9.append(f"repository-only file in the archive: {rel}")
        man = files_in.get("MANIFEST.sha256", b"").decode("utf-8", "replace").splitlines()
        listed = {}
        for line in man:
            h, _, p = line.partition("  ")
            listed[p] = h
        others = set(files_in) - {"MANIFEST.sha256"}
        if set(listed) != others:
            g9.append(f"MANIFEST.sha256 does not list exactly the other files (missing {sorted(others - set(listed))[:5]}, "
                      f"extra {sorted(set(listed) - others)[:5]})")
        for p, h in listed.items():
            if p in files_in and hashlib.sha256(files_in[p]).hexdigest() != h:
                g9.append(f"MANIFEST hash mismatch: {p}")
        kit_set = set(FILES)
        packed = others - {"KIT_VERSION.txt"}
        if packed != kit_set:
            g9.append(f"archive and kit/ differ: only in archive {sorted(packed - kit_set)[:5]}, "
                      f"only in kit/ {sorted(kit_set - packed)[:5]} (rebuild after editing kit/)")
        else:
            changed = [p for p in packed if files_in[p] != read(os.path.join(kit, p), "rb")]
            if changed:
                g9.append(f"kit/ changed since the build: {sorted(changed)[:5]} (rebuild)")
        kv = files_in.get("KIT_VERSION.txt", b"").decode("ascii", "replace")
        if not kv.startswith(f"{TOP} {version} ("):
            g9.append(f"KIT_VERSION.txt says {kv.strip()!r}")
    sums = os.path.join(out_dir, "SHA256SUMS.txt")
    if not os.path.isfile(sums) or read(sums).strip() != f"{archive_sha}  {zip_name}":
        g9.append("SHA256SUMS.txt is missing or does not match the archive")
    # Unpack and run the real checksum tool, as an installer on a Mac would.
    tool = ["shasum", "-a", "256"] if shutil.which("shasum") else (["sha256sum"] if shutil.which("sha256sum") else None)
    if tool:
        tmp = tempfile.mkdtemp(prefix=".check_kit_unzip_", dir=out_dir)
        try:
            with zipfile.ZipFile(zip_path) as zf:
                zf.extractall(tmp)
            r = subprocess.run(tool + ["-c", "--quiet", "MANIFEST.sha256"], cwd=os.path.join(tmp, TOP),
                               capture_output=True, text=True)
            if r.returncode:
                g9.append(f"{' '.join(tool)} -c MANIFEST.sha256 failed after unpacking: {(r.stdout + r.stderr).strip()[:500]}")
            n = sum(len(fs) for _, _, fs in os.walk(os.path.join(tmp, TOP)))
            if n != archive_count:
                g9.append(f"unpacked file count {n} differs from the archive's {archive_count}")
        finally:
            shutil.rmtree(tmp, ignore_errors=True)
    else:
        res("WARN", "G9", "no shasum or sha256sum: checked MANIFEST.sha256 in Python only")
    for m in g9:
        res("FAIL", "G9", m)
    if not g9:
        res("PASS", "G9", f"{zip_name}: {archive_count} files under {TOP}/, MANIFEST verified, LF only, sorted")

# §§ G10_INSTALL_DOCUMENT
# "May run downloaded code" patterns, shared by G10 and G12.
common = [r"\|\s*(iex|Invoke-Expression|sh|bash|zsh|dash|python3?|py|pwsh|powershell|perl|ruby|Rscript)\b",
          r"\bgit\s+clone\b", r"(^|[;&|(]\s*)\.[/\\]\S+\.(sh|ps1|exe|command|pkg)\b"]
runs = {
    "powershell": common + [r"\bInvoke-Expression\b", r"\biex\b", r"\bStart-Process\b", r"\bmsiexec\b",
                            r"\b(powershell|pwsh)(\.exe)?\b[^;]*\s-File\s", r"(^|;)\s*&\s",
                            r"\[scriptblock\]::Create"],
    "bash": common + [r"\binstaller\s+-pkg\b", r"\bopen\s+\S+\.(pkg|dmg|app)\b", r"\beval\b",
                      r"(^|;|&&|\|\|)\s*(sh|bash|zsh|source|\.)\s+\S*_daaf", r"<\(\s*curl"],
}
def run_cases():
    """(shell, normalized command) -> expected decision, for the none and ask rows of the guard battery."""
    out = {}
    cp = os.path.join(hooks_dir, "tests", "cases.tsv")
    if os.path.isfile(cp):
        for line in read(cp).splitlines():
            parts = line.split("\t")
            if len(parts) >= 5 and parts[2] in ("none", "ask"):
                out[(parts[1], norm(parts[4]))] = parts[2]
    return out
def norm(c):
    c = re.sub(r"https://github\.com/[^\s'\"]+/releases/download/\S+?\.zip", "<URL>", c)
    c = re.sub(r"https://raw\.githubusercontent\.com/[^\s'\"]+", "<RAW>", c)
    c = re.sub(r"\b[0-9a-fA-F]{64}\b|PENDING_SHA256", "<SHA>", c)
    c = c.replace("TARGET_NAME", TOP)
    return " ".join(c.split())

g10 = []
if not inst:
    g10.append("INSTALL_FOR_AGENTS.md is missing")
else:
    v, url, sha, cnt = (block_value(k) for k in ("Version", "Archive", "SHA-256", "Files in the kit"))
    want_url = f"https://github.com/{REPO_SLUG}/releases/download/{version}/{TOP}-{version}.zip"
    if v != version:
        g10.append(f"Current release version is {v!r}, checking {version!r}")
    if url != want_url:
        g10.append(f"archive URL is {url!r}, expected {want_url}")
    for u in re.findall(r"https://github\.com/[^\s`'\")]+/releases/download/[^\s`'\")]+", inst):
        if u != want_url:
            g10.append(f"a command uses another archive URL: {u}")
    for vv in set(re.findall(r"\bv\d+\.\d+\.\d+(?:-rc\.\d+)?\b", inst)):
        if vv != version:
            g10.append(f"mentions version {vv}, but the current release is {version}")
    hashes = set(re.findall(r"\b[0-9a-fA-F]{64}\b", inst)) | ({"PENDING_SHA256"} if "PENDING_SHA256" in inst else set())
    pending = (sha == "PENDING_SHA256" or cnt == "PENDING_FILE_COUNT")
    if pending:
        (res("WARN", "G10", "SHA-256 and file count are still PENDING (fill them in from dev/build_release.sh)")
         if pre_build else g10.append("SHA-256 or file count is still PENDING: fill them in from dev/build_release.sh"))
    else:
        if not re.fullmatch(r"[0-9a-f]{64}", sha or ""):
            g10.append(f"SHA-256 {sha!r} is not 64 lower-case hexadecimal characters")
        if not re.fullmatch(r"\d+", cnt or ""):
            g10.append(f"file count {cnt!r} is not a number")
        if len(hashes) != 1:
            g10.append(f"the document holds {len(hashes)} different hashes; every copy must equal the SHA-256 in Current release")
        if archive_sha and sha != archive_sha:
            g10.append(f"SHA-256 {sha} does not match the built archive {archive_sha}")
        if archive_count is not None and cnt != str(archive_count):
            g10.append(f"file count {cnt} does not match the built archive's {archive_count}")
    blocks = re.findall(r"```(bash|powershell)\n(.*?)```", inst, re.S)
    tmpd = tempfile.mkdtemp(prefix=".check_kit_bash_", dir=dev)
    try:
        for i, (lang, body) in enumerate(blocks):
            if lang == "bash":
                p = os.path.join(tmpd, f"b{i}.sh")
                with open(p, "w") as fh:
                    fh.write(body)
                r = subprocess.run(["bash", "-n", p], capture_output=True, text=True)
                if r.returncode:
                    g10.append(f"bash block {i + 1} fails bash -n: {r.stderr.strip()}")
    finally:
        shutil.rmtree(tmpd, ignore_errors=True)
    for lang, body in blocks:
        for pat in runs[lang]:
            if re.search(pat, body, re.M):
                g10.append(f"a {lang} block may run downloaded code ({pat}): {body.strip()[:120]}")
    # Every install command must be a case in the guard battery (must-allow or must-ask).
    cases_p = os.path.join(hooks_dir, "tests", "cases.tsv")
    battery = set()
    if os.path.isfile(cases_p):
        for line in read(cases_p).splitlines():
            parts = line.split("\t")
            if len(parts) >= 5 and parts[2] in ("none", "ask"):
                battery.add((parts[1], norm(parts[4])))
    else:
        g10.append("no .claude/hooks/tests/cases.tsv to compare the install commands with")
    if battery:
        for lang, body in blocks:
            sh = "ps" if lang == "powershell" else "bash"
            for cmd in [l for l in body.splitlines() if l.strip()]:
                if (sh, norm(cmd)) not in battery:
                    g10.append(f"install command not in the battery ({sh}): {cmd.strip()[:160]}")
for m in g10:
    res("FAIL", "G10", m)
if not g10:
    res("PASS", "G10", "INSTALL_FOR_AGENTS.md: release values, bash -n, nothing runs downloaded code, battery coverage")

# §§ G11_REPOSITORY
g11 = []
ga = read(os.path.join(repo, ".gitattributes")) if os.path.isfile(os.path.join(repo, ".gitattributes")) else ""
if "* text=auto eol=lf" not in ga or "*.zip binary" not in ga:
    g11.append(".gitattributes must hold '* text=auto eol=lf' and '*.zip binary'")
rd = read(os.path.join(repo, "README.md")) if os.path.isfile(os.path.join(repo, "README.md")) else ""
for need in ("Let Claude install it", "Install it yourself", "AI assistants: start here",
             f"https://raw.githubusercontent.com/{REPO_SLUG}/main/INSTALL_FOR_AGENTS.md",
             f"https://github.com/{REPO_SLUG}/blob/main/INSTALL_FOR_AGENTS.md", "Update it",
             f"https://raw.githubusercontent.com/{REPO_SLUG}/main/UPDATE_FOR_AGENTS.md",
             f"https://github.com/{REPO_SLUG}/blob/main/UPDATE_FOR_AGENTS.md"):
    if need.lower() not in rd.lower():
        g11.append(f"README.md lacks: {need}")
for f in ("CHANGELOG.md", "LICENSE", "NOTICE.md", "dev/RELEASING.md", "UPDATE_FOR_AGENTS.md", "dev/releases.tsv"):
    if not os.path.isfile(os.path.join(repo, f)):
        g11.append(f"missing at the repository root: {f}")
if version and f"## {version}" not in (read(os.path.join(repo, "CHANGELOG.md")) if os.path.isfile(os.path.join(repo, "CHANGELOG.md")) else ""):
    g11.append(f"CHANGELOG.md has no '## {version}' entry")
for rel, text in TEXT.items():
    for n, line in enumerate(text.splitlines(), 1):
        if re.search(r"(?<![\w/.~-])dev/", line) and not allowed("G11", rel, line):
            g11.append(f"kit/ refers to dev/: {rel}:{n}: {line.strip()[:120]}")
placeholder_files = ["README.md", "INSTALL_FOR_AGENTS.md", "UPDATE_FOR_AGENTS.md", "CHANGELOG.md"]
for f in placeholder_files:
    if "<ORG>" in (read(os.path.join(repo, f)) if os.path.isfile(os.path.join(repo, f)) else ""):
        g11.append(f"{f} still holds the <ORG> placeholder")
for rel, text in TEXT.items():
    if "<ORG>" in text:
        g11.append(f"kit/{rel} still holds the <ORG> placeholder")
for m in g11:
    res("FAIL", "G11", m)
if not g11:
    res("PASS", "G11", "repository files, both install routes, the update section, the agent block, no dev/ references, no <ORG>")

# §§ G12_UPDATE_DOCUMENT
g12 = []
upd_path = os.path.join(repo, "UPDATE_FOR_AGENTS.md")
upd = read(upd_path) if os.path.isfile(upd_path) else ""
rel_rows = []
rel_tsv = os.path.join(dev, "releases.tsv")
if os.path.isfile(rel_tsv):
    for line in read(rel_tsv).splitlines():
        if line.strip() and not line.startswith("#"):
            parts = line.split("\t")
            if len(parts) != 4 or not re.fullmatch(r"v\d+\.\d+\.\d+(-rc\.\d+)?", parts[0]) \
                    or not re.fullmatch(r"[0-9a-f]{64}", parts[2]) or not parts[3].isdigit():
                g12.append(f"dev/releases.tsv: malformed line {line!r} (version, date, SHA-256, file count)")
            else:
                rel_rows.append(parts)
else:
    g12.append("dev/releases.tsv is missing")
if not upd:
    g12.append("UPDATE_FOR_AGENTS.md is missing")
else:
    def uval(label):
        m = re.search(r"\*\*" + re.escape(label) + r":\*\* `([^`]*)`", upd)
        return m.group(1) if m else None
    usha = uval("SHA-256")
    for label in ("Version", "Archive", "SHA-256", "Files in the kit"):
        if uval(label) != block_value(label):
            g12.append(f"Current release {label} is {uval(label)!r}, but INSTALL_FOR_AGENTS.md says {block_value(label)!r}")
    if uval("Version") != version:
        g12.append(f"Current release version is {uval('Version')!r}, checking {version!r}")
    upending = usha == "PENDING_SHA256" or uval("Files in the kit") == "PENDING_FILE_COUNT"
    if upending:
        if pre_build:
            res("WARN", "G12", "SHA-256 and file count are still PENDING (fill them in from dev/build_release.sh)")
        else:
            g12.append("SHA-256 or file count is still PENDING: fill them in from dev/build_release.sh")
    elif archive_sha and usha != archive_sha:
        g12.append(f"SHA-256 {usha} does not match the built archive {archive_sha}")
    # "Earlier releases" = dev/releases.tsv without the current release, oldest first, per-tag addresses.
    want_rows = [(r[0], f"https://github.com/{REPO_SLUG}/releases/download/{r[0]}/{TOP}-{r[0]}.zip", r[2])
                 for r in rel_rows if r[0] != version]
    sec = upd.split("## Earlier releases", 1)
    got_rows = []
    if len(sec) < 2:
        g12.append("no '## Earlier releases' section")
    else:
        for line in sec[1].split("\n## ", 1)[0].splitlines():
            if line.startswith("|") and not line.startswith("|---"):
                got_rows.append(tuple(c.strip().strip("`") for c in line.strip().strip("|").split("|")))
        got_rows = got_rows[1:]
        if got_rows != want_rows:
            g12.append(f"'Earlier releases' holds {got_rows}, but dev/releases.tsv gives {want_rows}")
    earlier_versions = {r[0] for r in want_rows}
    earlier_hashes = {r[2] for r in want_rows}
    earlier_urls = {r[1] for r in want_rows}
    for n, line in enumerate(upd.splitlines(), 1):
        for vv in set(re.findall(r"\bv\d+\.\d+\.\d+(?:-rc\.\d+)?\b", line)):
            if vv != version and not (line.startswith("|") and vv in earlier_versions):
                g12.append(f"line {n} mentions version {vv} outside the tables (use a placeholder): {line.strip()[:100]}")
        for h in re.findall(r"\b[0-9a-fA-F]{64}\b", line):
            if line.startswith("|") and h in earlier_hashes:
                continue
            if h != usha:
                g12.append(f"line {n}: a hash that is neither the Current release's nor an earlier release's: {h}")
        for u in re.findall(r"https://github\.com/[^\s`'\")]+/releases/download/[^\s`'\")]+", line):
            if u not in earlier_urls and u != f"https://github.com/{REPO_SLUG}/releases/download/{version}/{TOP}-{version}.zip" \
                    and u != f"https://github.com/{REPO_SLUG}/releases/download/BASE_VERSION/{TOP}-BASE_VERSION.zip":
                g12.append(f"line {n} uses another archive address: {u}")
    blocks = re.findall(r"```(bash|powershell)\n(.*?)```", upd, re.S)
    named = sum(len(re.findall(r"```(?:bash|powershell)\n", m)) for m in
                re.findall(r"<!-- cmd: [a-z0-9-]+ -->\s*((?:```(?:bash|powershell)\n.*?```\s*)+)", upd, re.S))
    if named != len(blocks):
        g12.append(f"{len(blocks) - named} command block(s) do not follow a '<!-- cmd: NAME -->' comment "
                   "(dev/test_update.sh finds the commands by these comments)")
    if not any(usha and usha in body for lang, body in blocks):
        g12.append("no command holds the Current release SHA-256 (step 5 must check the new release against it)")
    tmpd = tempfile.mkdtemp(prefix=".check_kit_bash_", dir=dev)
    try:
        for i, (lang, body) in enumerate(blocks):
            if len([l for l in body.splitlines() if l.strip()]) != 1:
                g12.append(f"{lang} block {i + 1} is not exactly one line")
            if lang == "bash":
                p = os.path.join(tmpd, f"u{i}.sh")
                with open(p, "w") as fh:
                    fh.write(body)
                r = subprocess.run(["bash", "-n", p], capture_output=True, text=True)
                if r.returncode:
                    g12.append(f"bash block {i + 1} fails bash -n: {r.stderr.strip()}")
    finally:
        shutil.rmtree(tmpd, ignore_errors=True)
    deletes = {"bash": "rm -rf _daaf_lite_update", "powershell": "Remove-Item -Recurse -Force _daaf_lite_update"}
    for lang, body in blocks:
        cmd = body.strip()
        for pat in runs[lang]:
            if re.search(pat, body, re.M):
                g12.append(f"a {lang} block may run downloaded code ({pat}): {cmd[:120]}")
        if re.search(r"\b(Copy-Item|Move-Item)\b[^;|}]*\s-Force\b", cmd) or \
                re.search(r"(?<![\w-])(cp|mv)\s+(-[A-Za-z]*[fn][A-Za-z]*|--force|--remove-destination)\b", cmd):
            g12.append(f"a {lang} block copies or moves with an overwrite option: {cmd[:120]}")
        if (re.search(r"(?<![\w-])rm\s", cmd) or re.search(r"\bRemove-Item\b", cmd)) and cmd != deletes[lang]:
            g12.append(f"a {lang} block deletes something other than the temporary folder: {cmd[:120]}")
        absolute = [r"(?<![\w:/.$}*\]\[)-])/(?!dev/(null|stderr)\b)[A-Za-z]", r"\b[A-Za-z]:\\", r"(^|[\s'\"=])~[/\\]",
                    r"\$HOME\b", r"\$env:(USERPROFILE|HOMEPATH|HOMEDRIVE)\b"]
        for pat in absolute:
            if re.search(pat, re.sub(r"https://\S+", "", cmd)):
                g12.append(f"a {lang} block holds an absolute path ({pat}): {cmd[:120]}")
    battery = run_cases()
    def unorm(c):
        return norm(c).replace("BASE_SHA256", "<BASE_SHA>")
    if not battery:
        g12.append("no .claude/hooks/tests/cases.tsv to compare the update commands with")
    else:
        battery_u = {(sh, unorm(c)): e for (sh, c), e in battery.items()}
        for lang, body in blocks:
            sh = "ps" if lang == "powershell" else "bash"
            cmd = body.strip()
            want = "ask" if cmd == deletes[lang] else "none"
            got = battery_u.get((sh, unorm(cmd)))
            if got != want:
                g12.append(f"update command not in the battery as must-{'ask' if want == 'ask' else 'allow'} "
                           f"({sh}): {cmd[:120]}")
    # Text the document points to elsewhere.
    if "### Updating the kit" not in TEXT.get("DAAF_LITE_README.md", ""):
        g12.append("DAAF_LITE_README.md lacks the heading 'Updating the kit', which UPDATE_FOR_AGENTS.md cites")
    if "UPDATE_FOR_AGENTS.md" not in cl:
        g12.append("kit/CLAUDE.md does not name UPDATE_FOR_AGENTS.md (DECISIONS 2026-12-03, update question 4)")
for m in g12:
    res("FAIL", "G12", m)
if not g12:
    res("PASS", "G12", "UPDATE_FOR_AGENTS.md: release values, earlier releases, versions and hashes, one-line commands, "
        "bash -n, nothing runs downloaded code or overwrites, battery coverage")

# §§ G13_UPDATE_HARNESS
prev_rows = [r for r in rel_rows if r[0] != version]
harness = os.path.join(dev, "test_update.sh")
if not os.path.isfile(harness):
    res("FAIL", "G13", "dev/test_update.sh is missing")
elif not prev_rows:
    res("FAIL", "G13", "dev/releases.tsv names no release before the current one, so no update can be tested")
else:
    pz = os.path.join(out_dir, f"{TOP}-{prev_rows[-1][0]}.zip") if out_dir else ""
    if not pz or not os.path.isfile(pz):
        (res("WARN", "G13", f"update harness not run: no previous release zip {TOP}-{prev_rows[-1][0]}.zip in "
             f"{out_dir or '(no --out folder)'}") if pre_build else
         res("FAIL", "G13", f"no previous release zip {TOP}-{prev_rows[-1][0]}.zip in {out_dir or '(no --out folder)'}"))
    else:
        try:
            r = subprocess.run(["bash", harness, "--base-zip", pz], capture_output=True, text=True, timeout=1800)
            tail = [l for l in r.stdout.splitlines() if l.startswith("TOTAL")]
            summary = tail[-1].strip() if tail else "(no TOTAL line)"
            if r.returncode == 0:
                res("PASS", "G13", f"dev/test_update.sh from {prev_rows[-1][0]}: {summary}")
            else:
                fails = [l for l in (r.stdout + r.stderr).splitlines() if l.startswith("FAIL") or "test_update:" in l][:20]
                res("FAIL", "G13", f"dev/test_update.sh from {prev_rows[-1][0]}: {summary}\n      " + "\n      ".join(fails))
        except subprocess.TimeoutExpired:
            res("FAIL", "G13", "dev/test_update.sh took longer than 1800 seconds")

# §§ SUMMARY
n = len(results)
print()
print(f"TOTAL {n}  PASS {results.count('PASS')}  FAIL {results.count('FAIL')}  "
      f"WARN {results.count('WARN')}  SKIP {results.count('SKIP')}")
sys.exit(1 if "FAIL" in results else 0)
PY
