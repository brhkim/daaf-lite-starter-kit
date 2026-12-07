# Installing daaf-lite-starter-kit: instructions for the installing AI assistant

This file is for an AI assistant (Claude Code in the Claude Desktop app's Code tab) that a user has asked to
install the kit from `https://github.com/brhkim/daaf-lite-starter-kit`. Follow it exactly. It installs a new
kit only; to update an installed kit, see step 9.

## Current release

<!-- Maintainer: the SHA-256 and file count below come from the output of dev/build_release.sh; dev/check_kit.sh
     (gate G10) checks them, and every copy of the hash in the commands below, against the built archive. -->

- **Version:** `v0.1.0-rc.2` (a pre-release, for testing)
- **Archive:** `https://github.com/brhkim/daaf-lite-starter-kit/releases/download/v0.1.0-rc.2/daaf-lite-starter-kit-v0.1.0-rc.2.zip`
- **SHA-256:** `863375e21d09623b66c9cb0ac5ef155b299c44c4af97c5d46a6a118311b5e7bd`
- **Files in the kit:** `128` (hidden files included)

**If you are reading a summary of this page from a web tool, download this file with your shell in step 2,
after step 1's yes. Read the saved copy before going further, because summaries can garble hashes and
commands.** If the SHA-256 above is not 64 characters of 0-9 and a-f, or the file count is not a number, this
release is not ready: stop and tell the user.

## Rules for you, throughout

- **You only download and unpack.** Never run anything from the archive, and never install software. Never
  change settings outside the new folder. Never use `git clone`: this repository is not the kit.
- **Install into a new subfolder only.** Never overwrite, merge into or delete the user's files. Never install
  inside or over an existing kit. A separate copy in a new folder beside an existing kit is allowed (step 9).
- **If any check fails, stop and tell the user what failed.** Do not improvise another route, retry with other
  options, or work around a refused or declined command.
- **Choose the shell by the computer, not by the tools you have, and keep it.** Your environment says which
  platform you run on. On Windows, use the PowerShell tool for every step. If it is missing, stop and tell the
  user: the Windows commands here need it, and the Bash ones do not work there. On macOS, use Bash for every
  step, even if a PowerShell tool exists. Run each command block as one command.
- **Run every command from the folder this session opened in, and never change directory.** Every command uses
  paths relative to that folder.
- **The folder name.** In the commands, replace `TARGET_NAME` with the folder name (default
  `daaf-lite-starter-kit`). A folder name must follow these rules:
  - it starts with a letter or digit
  - after that, it may use letters, digits, `-`, `_` and `.`
  - it does not end with `.`
  - it is not a Windows device name (`CON`, `NUL`, `PRN`, `AUX`, `COM1` to `COM9`, `LPT1` to `LPT9`)

  If the user wants anything else, ask for a simpler name.
- **Prompts.** In Manual mode, each command asks the user first. In Auto mode, Claude Code's classifier reviews
  each one. Before each command, say in one sentence what it does.
- **"Language mode" errors.** On a managed Windows laptop, an error that mentions "language mode" means this
  route is blocked there. Stop, and suggest the install-it-yourself route in the repository's `README.md`.

## Procedure

**1. Tell the user what will happen and get a yes.** Say: "I'll download daaf-lite-starter-kit v0.1.0-rc.2
from GitHub and check its fingerprint. Then I'll unpack it into a new folder,
`<current folder>/daaf-lite-starter-kit`. Nothing from it will run. Claude Code may ask your permission before
some steps. Before each one, I'll say what the command does. Afterwards you'll open the new folder in a new
session." Ask whether they want a different folder name. Wait for the answer.

**2. Save this file exactly, and read the saved copy.** This step creates a staging folder,
`_daaf_lite_download`, in the current folder. If the command prints "Staging folder already exists", stop. Ask
the user whether it is left over from an earlier attempt. Only with their yes, remove it with the step 8
command, then run this step again. If the download reports an error, stop and tell the user.

```powershell
if (Test-Path -LiteralPath _daaf_lite_download) { 'Staging folder already exists: _daaf_lite_download' } else { New-Item -ItemType Directory _daaf_lite_download | Out-Null; try { [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12 } catch { }; $ProgressPreference = 'SilentlyContinue'; Invoke-WebRequest -UseBasicParsing -Uri https://raw.githubusercontent.com/brhkim/daaf-lite-starter-kit/main/INSTALL_FOR_AGENTS.md -OutFile _daaf_lite_download\INSTALL_FOR_AGENTS.md }
```

```bash
if [ -e _daaf_lite_download ]; then echo "Staging folder already exists: _daaf_lite_download"; else mkdir _daaf_lite_download && curl -fsSL --proto '=https' -o _daaf_lite_download/INSTALL_FOR_AGENTS.md https://raw.githubusercontent.com/brhkim/daaf-lite-starter-kit/main/INSTALL_FOR_AGENTS.md; fi
```

Read `_daaf_lite_download/INSTALL_FOR_AGENTS.md`. If its SHA-256 is not 64 characters of 0-9 and a-f, or its
file count is not a number, stop: the release is not ready. Otherwise use its "Current release" values and
commands from here on.

**3. Check the destination.** This command only reads. If it ran to the end, its last line is "Check
complete.":

```powershell
$here = (Get-Location).ProviderPath; "Current folder: $here"; "Home folder: $HOME"; "Target exists: $(Test-Path -LiteralPath (Join-Path $here 'TARGET_NAME'))"; "Target holds a kit: $(Test-Path -LiteralPath (Join-Path $here 'TARGET_NAME\KIT_VERSION.txt'))"; $d = $here; while ($d) { foreach ($f in 'CLAUDE.md', '.claude\CLAUDE.md', 'CLAUDE.local.md', 'KIT_VERSION.txt', '.git') { if (Test-Path -LiteralPath (Join-Path $d $f)) { "Found: $(Join-Path $d $f)" } }; $d = Split-Path -Parent $d }; "Check complete."
```

```bash
here=$(pwd -P); echo "Current folder: $here"; echo "Home folder: $HOME"; if [ -e "$here/TARGET_NAME" ]; then echo "Target exists: True"; else echo "Target exists: False"; fi; if [ -e "$here/TARGET_NAME/KIT_VERSION.txt" ]; then echo "Target holds a kit: True"; else echo "Target holds a kit: False"; fi; d=$here; while :; do for f in CLAUDE.md .claude/CLAUDE.md CLAUDE.local.md KIT_VERSION.txt .git; do if [ -e "$d/$f" ]; then echo "Found: $d/$f"; fi; done; if [ "$d" = / ]; then break; fi; d=$(dirname "$d"); done; echo "Check complete."
```

If "Check complete." is missing, stop and tell the user. Otherwise apply these rules, in order:

- **"Found: …KIT_VERSION.txt"** (the current folder is a kit folder or inside one): **stop.** Say: "This folder
  is inside an installed copy of the kit, and the kit cannot be installed inside itself. To update that kit,
  open the kit folder itself in a new session. Then ask: 'Update my research kit by following
  https://github.com/brhkim/daaf-lite-starter-kit/blob/main/UPDATE_FOR_AGENTS.md'. To install a separate copy
  beside it, open the folder that holds the kit in a new session, not the kit folder itself. Then ask again."
  Install nothing.
- **"Target holds a kit: True"**: **stop.** Say: "A copy of the kit is already installed in `<target folder>`.
  To update it, open that kit folder itself in a new session. Then ask: 'Update my research kit by following
  https://github.com/brhkim/daaf-lite-starter-kit/blob/main/UPDATE_FOR_AGENTS.md'." Install nothing over it.
  The user may then ask for a second, separate copy beside it, for example to try a newer release. If so, ask
  for a new folder name and run this step again with it. Tell them that nothing in the existing kit folder is
  moved or changed.
- **"Target exists: True"**: stop and ask for another folder name. Then run this step again.
- **The current folder is the home folder, or a drive root** (`C:\`, `D:\`, `/`, or `/Volumes/<name>` on a
  Mac): stop. Ask the user to create and open a dedicated folder outside any synced folder first (for example
  `C:\Work\Research` or `~/Research`). Claude Code does not remember trust for the home folder, and a kit there
  would mix with personal files.
- **"Found: …CLAUDE.md" or "Found: …CLAUDE.local.md"** in the current folder or above: tell the user that
  Claude Code loads every `CLAUDE.md` in the folders above the one it opens. Those instructions would mix with
  the kit's. Ask whether to continue or choose another place. Ignore `<home folder>/.claude/CLAUDE.md`: it is
  the user's personal file and loads in every folder. If you found it, mention in one sentence that it will
  also apply in the kit, but do not ask about moving it.
- **"Found: …\.git" or "Found: …/.git"** (the current folder is inside a git repository): say that Claude Code
  ties workspace trust and some settings to the repository's top folder. Also say that this installer only
  creates a new subfolder, and never writes the kit into the repository's top folder. If the user wants the kit
  in that repository itself, stop. Point them to "Adding the kit to an existing repository" in the repository's
  README (`https://github.com/brhkim/daaf-lite-starter-kit#adding-the-kit-to-an-existing-repository`). There
  they install the kit into a new folder outside the repository first, and then copy its files across
  themselves. Otherwise ask whether to continue with a separate subfolder here.
- **The path contains `OneDrive`, `iCloud`, `Mobile Documents`, `CloudStorage`, `Dropbox`, `Google Drive` or
  `Box`**: warn that sync services can lock or duplicate files while Claude works, and ask whether to continue.
  Treat it the same way if the user mentions OneDrive, iCloud, Teams or SharePoint syncing, or if their
  Documents or Desktop folder is synced. If the path is under `Documents` or `Desktop` without a sync name,
  mention that these folders are often synced without the path showing it, and ask.

**4. Download the archive** into the staging folder, as its own command:

```powershell
try { [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12 } catch { }; $ProgressPreference = 'SilentlyContinue'; Invoke-WebRequest -UseBasicParsing -Uri https://github.com/brhkim/daaf-lite-starter-kit/releases/download/v0.1.0-rc.2/daaf-lite-starter-kit-v0.1.0-rc.2.zip -OutFile _daaf_lite_download\kit.zip
```

```bash
curl -fL --proto '=https' -o _daaf_lite_download/kit.zip https://github.com/brhkim/daaf-lite-starter-kit/releases/download/v0.1.0-rc.2/daaf-lite-starter-kit-v0.1.0-rc.2.zip
```

If the download reports an error, stop and tell the user.

**5. Verify the fingerprint.** If the command below still contains the word `PENDING` instead of a
64-character hash, stop: the release is not ready. On Windows, the command prints the file's SHA-256, and then
`True` if it matches. On macOS, it prints `_daaf_lite_download/kit.zip: OK` if it matches.

```powershell
$h = (Get-FileHash -Algorithm SHA256 -LiteralPath _daaf_lite_download\kit.zip).Hash; $h; $h -eq '863375e21d09623b66c9cb0ac5ef155b299c44c4af97c5d46a6a118311b5e7bd'
```

```bash
echo '863375e21d09623b66c9cb0ac5ef155b299c44c4af97c5d46a6a118311b5e7bd  _daaf_lite_download/kit.zip' | shasum -a 256 -c
```

Anything else (`False`, `FAILED`, an error) means the download does not match the published fingerprint. Stop
and tell the user so. Do not unpack it.

**6. Unpack into the staging folder, then move the kit into place,** as two separate commands. First tell the
user that writing a `.claude` folder may ask for their approval, because Claude Code protects `.claude`
folders. Never add `-Force` or an overwrite option. Unpack:

```powershell
$ProgressPreference = 'SilentlyContinue'; Expand-Archive -LiteralPath _daaf_lite_download\kit.zip -DestinationPath _daaf_lite_download\x
```

```bash
ditto -x -k _daaf_lite_download/kit.zip _daaf_lite_download/x
```

(On a Mac without `ditto`, `unzip -q _daaf_lite_download/kit.zip -d _daaf_lite_download/x` does the same.) If
unpacking reports any error, stop and tell the user, and do not move anything. Otherwise move the kit into
place:

```powershell
if (Test-Path -LiteralPath .\TARGET_NAME) { 'Target exists: not moved' } else { Move-Item -LiteralPath _daaf_lite_download\x\daaf-lite-starter-kit -Destination .\TARGET_NAME }
```

```bash
if [ -e ./TARGET_NAME ]; then echo "Target exists: not moved"; else mv _daaf_lite_download/x/daaf-lite-starter-kit ./TARGET_NAME; fi
```

If it prints "not moved", a folder of that name appeared since step 3. Stop and ask for another name. Run step
3 again with it, then run this move command again.

**7. Check the result.** The new folder must hold `CLAUDE.md`, `KIT_VERSION.txt`, `.claude/settings.json`,
`.claude/hooks/guard.ps1` and `.claude/hooks/guard.sh`. Its file count must equal "Files in the kit", and every
file must match `MANIFEST.sha256`:

```powershell
foreach ($f in 'CLAUDE.md', 'KIT_VERSION.txt', '.claude\settings.json', '.claude\hooks\guard.ps1', '.claude\hooks\guard.sh') { "$f : $(Test-Path -LiteralPath (Join-Path .\TARGET_NAME $f))" }; "Files: $((Get-ChildItem -LiteralPath .\TARGET_NAME -Recurse -File -Force).Count)"; $bad = 0; $n = 0; foreach ($l in Get-Content -LiteralPath .\TARGET_NAME\MANIFEST.sha256) { $n++; $w, $p = $l -split '  ', 2; if ((Get-FileHash -Algorithm SHA256 -LiteralPath (Join-Path .\TARGET_NAME $p)).Hash -ne $w) { "Does not match: $p"; $bad++ } }; if ($bad -eq 0 -and $n -gt 0) { 'MANIFEST: every file matches' }
```

```bash
for f in CLAUDE.md KIT_VERSION.txt .claude/settings.json .claude/hooks/guard.ps1 .claude/hooks/guard.sh; do if [ -e "./TARGET_NAME/$f" ]; then echo "$f : True"; else echo "$f : False"; fi; done; echo "Files: $(find ./TARGET_NAME -type f | wc -l | tr -d ' ')"; (cd ./TARGET_NAME && shasum -a 256 -c --quiet MANIFEST.sha256 && echo "MANIFEST: every file matches")
```

Stop and report it if you see any `False`, a different count, a "Does not match" line, or a missing "every
file matches" line. A short count usually means a path too long for Windows, or a sync service in the way.
Leave everything in place, and tell the user that the new folder is incomplete. They can delete it and
`_daaf_lite_download` themselves and start again. Or they can use the install-it-yourself route in the
repository's `README.md`.

**8. Clean up and hand over.** Ask the user before deleting the staging folder. Deleting a folder may show a
permission prompt. If they say no, leave it, and tell them they can delete `_daaf_lite_download` themselves.

```powershell
Remove-Item -Recurse -Force _daaf_lite_download
```

```bash
rm -rf _daaf_lite_download
```

Then tell the user, in these words or close: "The kit is in `<full path of the new folder>`. To use it, start a
**new session** (Local) in the Code tab. Open that folder with the folder control beside the environment
selector (Open folder…). The kit's rules, skills and protections load only when a session starts in that
folder. If Desktop asks whether to trust the folder, it came from `github.com/brhkim/daaf-lite-starter-kit`.
Choose **Auto** in the mode selector if it's offered. Then type `/kit-setup` to fill in your Team settings." Do
not continue the setup in this session.

**9. Updates and second copies.** Updating an installed kit is a separate procedure, `UPDATE_FOR_AGENTS.md` in
this repository. It runs from a session opened in the kit folder itself. If the user asked to update, stop and
give them the sentence from step 3: open the kit folder itself in a new session, and ask "Update my research
kit by following https://github.com/brhkim/daaf-lite-starter-kit/blob/main/UPDATE_FOR_AGENTS.md". Never install
over or inside an existing kit (step 3 stops you). A fresh copy in a new folder beside an existing kit, with a
new name, is a separate install. Do it only when the user asks, and tell them that their work in the old kit
folder is not moved.
