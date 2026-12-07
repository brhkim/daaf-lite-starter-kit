# test_update.ps1 - the PowerShell twin of dev/test_update.sh (update design, section 7.2). UNTESTED: written
# without access to Windows; its first run is on the maintainer's Windows laptop.
#
# Usage, from the repository folder, in Windows PowerShell 5.1:
#   powershell -NoProfile -ExecutionPolicy Bypass -File dev\test_update.ps1 -Fixture <folder>\update_fixture_A.zip
# Run the document's commands under PowerShell 7 as well, if it is installed:
#   powershell -NoProfile -ExecutionPolicy Bypass -File dev\test_update.ps1 -Fixture <zip> -Shell pwsh
# Keep the work folder for a look afterwards: add -Keep.
#
# The fixture comes from the Bash harness: bash dev/test_update.sh --emit-fixture <folder>. It holds scenario A:
# the base release installed and customized (Team settings, ask rules, a protected folder, the R pack parked,
# edits, Windows line endings, a byte-order mark), the base and the synthetic next release as zips, the expected
# groups for PowerShell, the decisions, and the files that Claude's Edits produce in step 16 (here SIMULATED by
# copying them into place). This script reads every PowerShell command from UPDATE_FOR_AGENTS.md (each follows
# a "<!-- cmd: NAME -->" comment), fills in the placeholders, runs each one in its own PowerShell process in the
# fixture kit folder, and checks the results. Before each command it also asks the base release's guard.ps1 and
# kit\.claude\hooks\guard.ps1 for their decision: no opinion on every command, a prompt before step 21's deletion.
#
# Prints one line per check (PASS or FAIL) and a TOTAL line; exits 1 if any check fails, 2 for bad usage. Writes
# only inside its work folder (dev\.test_update_ps_*), which it deletes unless -Keep is given. Pure ASCII.
#
# rc.2 additions (2026-12-03), ALSO UNTESTED: the same checks as dev/test_update.sh adds, with the same names:
# as-installed, unsafe-path, step13-groups, step13-allowed, step13-fail, step13-report, protect, protect-ask,
# protect-deny, protect-folder, protect-comma, protect-putback, guard-parse, guard-parse-bad, step19-still,
# restore-saved, restore-again, restore-protect, step3-undone, restore-readonly, restore-rerun, and the four
# undo-version-* checks. Two differ on purpose: "Unsafe path skipped" is printed with Write-Host (not stderr), so
# unsafe-path (unsafe-stderr in Bash) checks only that it is shown and kept out of hashes.tsv; and a file the backup cannot read is one
# this script holds open with no sharing (Windows has no chmod 000), and the read-only restore target uses the
# ReadOnly attribute. step13-fail is expected to PASS: the backup command was fixed on 2026-12-03 (builder U4). It
# used to count a file it could not read as backed up, because both Get-FileHash calls returned nothing and
# $null -eq $null is true; it now tests $? and the copy before comparing, and never treats an empty hash as a match.
#
# U4 additions (2026-12-03), ALSO UNTESTED, same names as in dev/test_update.sh: protect-unreadable and
# putback-unreadable (the live and backed-up protected-paths.txt both held open with no sharing: the protection
# check says "could not be read" and fails, the put-back says "Not put back"), restore-unique (the rerun after
# restore-readonly runs at once, with no wait, while stand-in folders take this second's before_restore_* name and
# the next ten: it must save into a new "_2"-style folder), and restore-unreadable (a file and its backup copy both
# held open: "Not restored", never "Unchanged"). Then unreadable-step8, unreadable-step10 and unreadable-step19 (kit
# files held open with no sharing: steps 8 and 10 print "Could not read" and step 8 ends with "Hashing stopped";
# step 19 prints "Could not read", never "Combined").

# @@ PREAMBLE
param(
    [Parameter(Mandatory = $true)][string]$Fixture,
    [string]$Shell = 'powershell.exe',
    [switch]$Keep
)
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
$repo = Split-Path -Parent $PSScriptRoot
$docPath = Join-Path $repo 'UPDATE_FOR_AGENTS.md'
$newGuardDir = Join-Path $repo 'kit\.claude\hooks'
if (-not (Test-Path -LiteralPath $Fixture)) { Write-Output "test_update.ps1: no fixture at $Fixture"; exit 2 }
if (-not (Test-Path -LiteralPath $docPath)) { Write-Output "test_update.ps1: no $docPath"; exit 2 }
if (-not (Get-Command $Shell -ErrorAction SilentlyContinue)) { Write-Output "test_update.ps1: $Shell not found"; exit 2 }
$Fixture = (Resolve-Path -LiteralPath $Fixture).ProviderPath
$work = Join-Path $PSScriptRoot ('.test_update_ps_' + [guid]::NewGuid().ToString('N').Substring(0, 8))
$null = New-Item -ItemType Directory -Path $work
$script:results = New-Object System.Collections.Generic.List[string]
$script:guardLog = New-Object System.Collections.Generic.List[string]

# @@ HELPERS
function Write-Check([bool]$ok, [string]$id, [string]$msg, [string]$detail = '') {
    if ($ok) { $script:results.Add('PASS'); Write-Output "PASS $id : $msg" }
    else {
        $script:results.Add('FAIL'); Write-Output "FAIL $id : $msg"
        if ($detail) { foreach ($dl in ($detail -split "`r?`n" | Select-Object -First 25)) { Write-Output "      $dl" } }
    }
}
function Get-Sha([string]$path) { return (Get-FileHash -Algorithm SHA256 -LiteralPath $path).Hash.ToLower() }
function Get-Snap([string]$root) {
    # rel path (forward slashes) -> sha256; a folder that is a link or junction -> 'LINK' (not followed)
    $snap = @{}
    $todo = New-Object System.Collections.Generic.Stack[string]
    $todo.Push($root)
    while ($todo.Count -gt 0) {
        $dir = $todo.Pop()
        foreach ($it in Get-ChildItem -LiteralPath $dir -Force) {
            $rel = $it.FullName.Substring($root.Length + 1).Replace('\', '/')
            if ($it.PSIsContainer) {
                if ($it.LinkType -in 'SymbolicLink', 'Junction') { $snap[$rel] = 'LINK' } else { $todo.Push($it.FullName) }
            } else { $snap[$rel] = Get-Sha $it.FullName }
        }
    }
    return $snap
}
function ConvertTo-JsonText([string]$s) {
    $sb = New-Object System.Text.StringBuilder
    foreach ($ch in $s.ToCharArray()) {
        $code = [int]$ch
        if ($ch -eq '"') { [void]$sb.Append('\"') }
        elseif ($ch -eq '\') { [void]$sb.Append('\\') }
        elseif ($code -lt 32 -or $code -gt 126) { [void]$sb.Append(('\u{0:x4}' -f $code)) }
        else { [void]$sb.Append($ch) }
    }
    return '"' + $sb.ToString() + '"'
}
function Start-Child([string]$exe, [string]$arguments, [string]$cwd, [string]$stdin) {
    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = $exe
    $psi.Arguments = $arguments
    $psi.WorkingDirectory = $cwd
    $psi.UseShellExecute = $false
    $psi.CreateNoWindow = $true
    $psi.RedirectStandardInput = $true
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError = $true
    $psi.StandardOutputEncoding = [System.Text.Encoding]::UTF8
    $psi.StandardErrorEncoding = [System.Text.Encoding]::UTF8
    $proc = [System.Diagnostics.Process]::Start($psi)
    $outTask = $proc.StandardOutput.ReadToEndAsync()
    $errTask = $proc.StandardError.ReadToEndAsync()
    if ($stdin) {
        $bytes = (New-Object System.Text.UTF8Encoding($false)).GetBytes($stdin)
        try { $proc.StandardInput.BaseStream.Write($bytes, 0, $bytes.Length) } catch { }
    }
    try { $proc.StandardInput.Close() } catch { }
    if (-not $proc.WaitForExit(600000)) { try { $proc.Kill() } catch { }; return [pscustomobject]@{ Code = -1; Out = 'timed out'; Err = '' } }
    $proc.WaitForExit()
    return [pscustomobject]@{ Code = $proc.ExitCode; Out = $outTask.Result; Err = $errTask.Result }
}
function Get-GuardDecision([string]$guardPath, [string]$command, [string]$cwd) {
    $payload = '{"session_id":"test","hook_event_name":"PreToolUse","tool_name":"PowerShell","tool_input":{"command":' +
        (ConvertTo-JsonText $command) + '},"cwd":' + (ConvertTo-JsonText $cwd) + '}'
    $r = Start-Child 'powershell.exe' ('-NoProfile -NonInteractive -ExecutionPolicy Bypass -File "' + $guardPath + '"') $cwd $payload
    $o = $r.Out.Trim()
    if ($r.Code -eq 2) { return 'deny' }
    if ($r.Code -eq 0 -and $o -eq '') { return 'none' }
    if ($r.Code -eq 0 -and $o.Contains('"permissionDecision":"ask"')) { return 'ask' }
    return "error (exit $($r.Code): $($o.Substring(0, [Math]::Min(120, $o.Length))))"
}

# @@ THE_DOCUMENT
$docText = [IO.File]::ReadAllText($docPath).Replace("`r`n", "`n")
$cmds = @{}
$rxGroup = [regex]'(?s)<!-- cmd: ([a-z0-9-]+) -->\s*((?:```(?:bash|powershell)\n.*?```\s*)+)'
$rxBlock = [regex]'(?s)```powershell\n(.*?)```'
foreach ($gm in $rxGroup.Matches($docText)) {
    foreach ($bm in $rxBlock.Matches($gm.Groups[2].Value)) { $cmds[$gm.Groups[1].Value] = $bm.Groups[1].Value.Trim() }
}
$needed = 'save', 'save-local', 'check-kit', 'download-local', 'fingerprints', 'unpack', 'check-releases', 'hash-files',
    'classify', 'claude-md', 'compare', 'backup', 'copy-ordinary', 'copy-protection', 'settings-parse', 'move-removed',
    'version-files', 'check-update', 'check-claude-md', 'delete-temp', 'restore', 'check-protection',
    'restore-protection', 'guard-parse', 'undo-version-files'
$missing = @($needed | Where-Object { -not $cmds.ContainsKey($_) })
if ($missing.Count -gt 0) { Write-Output "test_update.ps1: UPDATE_FOR_AGENTS.md lacks the PowerShell command(s) $($missing -join ', ')"; exit 2 }
$docSha = ''
$mSha = [regex]::Match($docText, '\*\*SHA-256:\*\* `([^`]*)`')
if ($mSha.Success) { $docSha = $mSha.Groups[1].Value }

try {
    # @@ FIXTURE
    $fx = Join-Path $work 'fx'
    Expand-Archive -LiteralPath $Fixture -DestinationPath $fx
    $vals = @{}
    foreach ($vl in [IO.File]::ReadAllLines((Join-Path $fx 'values.tsv'))) { if ($vl) { $kv = $vl.Split("`t"); $vals[$kv[0]] = $kv[1] } }
    $kit = Join-Path $fx 'kit\daaf-lite-starter-kit'
    $null = New-Item -ItemType Junction -Path (Join-Path $kit ($vals['LINK'].Replace('/', '\'))) -Target (Join-Path $fx 'shared\grant-prospecting')
    $newZip = Join-Path $fx 'releases\new.zip'
    $baseZip = Join-Path $fx 'releases\base.zip'
    $newUn = Join-Path $work 'new_unpacked'
    $baseUn = Join-Path $work 'base_unpacked'
    Expand-Archive -LiteralPath $newZip -DestinationPath $newUn
    Expand-Archive -LiteralPath $baseZip -DestinationPath $baseUn
    $newRoot = Join-Path $newUn 'daaf-lite-starter-kit'
    $NM = @{}
    foreach ($ml in [IO.File]::ReadAllLines((Join-Path $newRoot 'MANIFEST.sha256'))) { if ($ml.Length -gt 66) { $NM[$ml.Substring(66)] = $ml.Substring(0, 64) } }
    $guards = @{}
    foreach ($gname in 'base', 'new') {
        $gdir = Join-Path $work "guards\$gname"
        $null = New-Item -ItemType Directory -Force -Path $gdir
        $src = if ($gname -eq 'base') { Join-Path $baseUn 'daaf-lite-starter-kit\.claude\hooks' } else { $newGuardDir }
        Copy-Item -LiteralPath (Join-Path $src 'guard.ps1') -Destination (Join-Path $gdir 'guard.ps1')
        $pp = [IO.File]::ReadAllText((Join-Path $src 'protected-paths.txt')) + "# added by /kit-setup 2026-12-01`nlegacy_code/`n"
        [IO.File]::WriteAllText((Join-Path $gdir 'protected-paths.txt'), $pp)
        $guards[$gname] = Join-Path $gdir 'guard.ps1'
    }
    $pre = Get-Snap $kit

    # @@ RUNNING_COMMANDS
    $fill = @{ 'PENDING_SHA256' = $vals['NEW_SHA256']; 'BASE_SHA256' = $vals['BASE_SHA256']; 'BASE_VERSION' = $vals['BASE_VERSION'];
               'NEW_ZIP_PATH' = $newZip; 'BASE_ZIP_PATH' = $baseZip; 'DOC_PATH' = $docPath }
    function Invoke-Step([string]$name, [string]$cwd, [hashtable]$extra = @{}, [bool]$guardIt = $true, [string]$expectGuard = 'none') {
        $c = $cmds[$name]
        foreach ($k in 'PENDING_SHA256', 'BASE_SHA256', 'BASE_VERSION', 'NEW_ZIP_PATH', 'BASE_ZIP_PATH', 'DOC_PATH', 'BACKUP_FOLDER') {
            $v = if ($extra.ContainsKey($k)) { $extra[$k] } else { $fill[$k] }
            if ($null -ne $v) { $c = $c.Replace($k, $v) }
        }
        if ($docSha -match '^[0-9a-f]{64}$') { $c = $c.Replace($docSha, $vals['NEW_SHA256']) }
        if ($guardIt) {
            foreach ($gname in 'base', 'new') {
                $d = Get-GuardDecision $guards[$gname] $c $cwd
                $script:guardLog.Add("$name`t$gname`t$d`t$expectGuard")
            }
        }
        $file = Join-Path $work 'step.ps1'
        [IO.File]::WriteAllText($file, $c, (New-Object System.Text.UTF8Encoding($true)))
        $r = Start-Child $Shell ('-NoProfile -NonInteractive -ExecutionPolicy Bypass -File "' + $file + '"') $cwd ''
        return ($r.Out + $r.Err).Replace("`r`n", "`n")
    }
    function Test-Lines([string]$out, [string[]]$want) { foreach ($w in $want) { if (-not $out.Contains($w)) { return $false } }; return $true }
    # Added for rc.2 (UNTESTED, like the rest of this file): helpers for the checks that change or break a copy.
    function Get-Lines([string]$text) { return @($text -split "`n" | Where-Object { $_.Trim() }) }
    function Copy-Kit([string]$copyName) {
        $dest = Join-Path $work $copyName
        Copy-Item -LiteralPath $kit -Destination $dest -Recurse
        return $dest
    }
    function Edit-TextLines([string]$path, [scriptblock]$change) {
        # Splits on LF only, so the fixture's LF files keep their line endings when written back (UTF-8, no BOM).
        $lines = [IO.File]::ReadAllText($path).Split("`n")
        $changed = @(& $change $lines)
        [IO.File]::WriteAllText($path, ($changed -join "`n"))
    }

    # @@ REFUSALS
    $above = Join-Path $fx 'kit'
    $o = Invoke-Step 'save-local' $above
    Write-Check ((Test-Lines $o @('No kit here: nothing saved', 'Kit in subfolder: daaf-lite-starter-kit')) -and -not (Test-Path -LiteralPath (Join-Path $above '_daaf_lite_update'))) 'refuse-above' 'step 2 in the folder above the kit names the kit and creates nothing' $o
    $proj = Join-Path $kit 'research\2026-12-01_Caseload'
    $o = Invoke-Step 'save-local' $proj
    Write-Check ((Test-Lines $o @('No kit here: nothing saved', "Kit above: $kit")) -and -not (Test-Path -LiteralPath (Join-Path $proj '_daaf_lite_update'))) 'refuse-project' 'step 2 in a project folder names the kit above and creates nothing' $o
    $empty = Join-Path $work 'empty'; $null = New-Item -ItemType Directory -Path $empty
    $o = Invoke-Step 'save-local' $empty
    Write-Check ($o.Trim() -eq 'No kit here: nothing saved') 'refuse-empty' "step 2 in an empty folder says only 'No kit here'" $o

    # @@ STEPS_2_TO_10
    $o = Invoke-Step 'save-local' $kit
    $saved = Join-Path $kit '_daaf_lite_update\UPDATE_FOR_AGENTS.md'
    Write-Check ($o.Trim() -eq 'Saved.' -and (Test-Path -LiteralPath $saved) -and ((Get-Sha $saved) -eq (Get-Sha $docPath))) 'step2' 'step 2 (local-files route) saves an exact copy of the document' $o
    $o = Invoke-Step 'save-local' $kit
    Write-Check ($o.Trim() -eq 'Staging folder already exists: _daaf_lite_update') 'refuse-leftover' 'step 2 refuses when a temporary folder is already there' $o
    $vline = (Get-Content -LiteralPath (Join-Path $kit 'KIT_VERSION.txt') -TotalCount 1)
    $o = Invoke-Step 'check-kit' $kit
    Write-Check ((Test-Lines $o @("Version line: $vline", 'Here: _parked_skills', 'Check complete.')) -and -not $o.Contains('Unfinished') -and -not $o.Contains('Kit above')) 'step3' "step 3 reads the kit ($vline)" $o
    $o = Invoke-Step 'download-local' $kit
    Write-Check ((Test-Path -LiteralPath (Join-Path $kit '_daaf_lite_update\new.zip')) -and (Test-Path -LiteralPath (Join-Path $kit '_daaf_lite_update\base.zip'))) 'step4' 'step 4 (local-files route) copies and unblocks both zips' $o
    $o = Invoke-Step 'fingerprints' $kit @{ 'BASE_SHA256' = ('0' * 64) } $false
    Write-Check ($o.Contains('False')) 'step5-wrong' 'step 5 prints False for a wrong base SHA-256' $o
    $o = Invoke-Step 'fingerprints' $kit
    $tf = @($o -split "`n" | Where-Object { $_.Trim() -eq 'True' }).Count
    Write-Check ($tf -eq 2 -and -not $o.Contains('False')) 'step5' 'step 5 accepts both fingerprints (two True lines)' $o
    $o = Invoke-Step 'unpack' $kit
    Write-Check ($o.Trim() -eq '') 'step6' 'step 6 unpacks both releases' $o
    $o = Invoke-Step 'check-releases' $kit
    Write-Check (Test-Lines $o @('new: every file matches its MANIFEST', 'base: every file matches its MANIFEST', 'Installed MANIFEST: same as the published release', 'Check complete.')) 'step7' 'step 7 checks both releases and the installed manifest' $o
    $o = Invoke-Step 'hash-files' $kit
    Write-Check ((Test-Lines $o @('Hashing complete.')) -and -not $o.Contains('Unsafe')) 'step8' 'step 8 fingerprints the kit files' $o
    $o = Invoke-Step 'classify' $kit
    $stage = Join-Path $kit '_daaf_lite_update'
    $classes = @(foreach ($cl in [IO.File]::ReadAllLines((Join-Path $stage 'lists\classes.tsv'))) { if ($cl) { , ($cl.Split("`t")) } })
    $byPath = @{}
    foreach ($row in $classes) { $byPath[$row[1]] = $row }
    $expected = @{}
    foreach ($el in [IO.File]::ReadAllLines((Join-Path $fx 'expected_groups.tsv'))) { if ($el) { $ep = $el.Split("`t"); $expected[$ep[1]] = "$($ep[0])`t$($ep[2])" } }
    $diffs = New-Object System.Collections.Generic.List[string]
    foreach ($row in $classes) {
        $got = "$($row[0])`t$($row[2])"
        $want = if ($expected.ContainsKey($row[1])) { $expected[$row[1]] } else { "SAME`t$($row[1])" }
        if ($got -cne $want) { $diffs.Add("$($row[1]): expected $want, got $got") }
    }
    foreach ($ek in $expected.Keys) { if (-not $byPath.ContainsKey($ek)) { $diffs.Add("$($ek): expected, but not sorted at all") } }
    Write-Check ((Test-Lines $o @('Classification complete.')) -and $diffs.Count -eq 0) 'groups' "step 9 sorts all $($classes.Count) paths exactly as expected" ($diffs -join "`n")
    $o = Invoke-Step 'claude-md' $kit
    Write-Check (Test-Lines $o @('Your CLAUDE.md outside Team settings: same as the original', 'Your Team settings: filled in or changed', "The new release's Team settings block: changed", 'CLAUDE.md check complete.')) 'step10-claude' "step 10's CLAUDE.md check" $o
    $o = Invoke-Step 'compare' $kit
    Write-Check ((Test-Lines $o @('Comparison complete.', 'Safety check complete.', $vals['HOUSE_RULE'])) -and -not $o.Contains('Not safe')) 'step10' 'step 10 shows what the user changed, and the safety check passes' $o
    $compareOut = $o

    # @@ AS_INSTALLED_AND_UNSAFE_PATHS (step 7 "differs", step 10 "As installed", step 8 "Unsafe path skipped")
    $hashN = @{}
    foreach ($hl in [IO.File]::ReadAllLines((Join-Path $stage 'lists\hashes.tsv'))) { if ($hl) { $hf = $hl.Split("`t"); $hashN[$hf[0]] = $hf[3] } }
    $builtPaths = @('.claude/skills/coding-standards/SKILL.md', '.claude/skills/science-communication/SKILL.md')
    $aiDir = Copy-Kit 'asinstalled'
    Edit-TextLines (Join-Path $aiDir 'MANIFEST.sha256') { param($ls) foreach ($ml2 in $ls) { if ($ml2.Length -gt 66 -and $builtPaths -ccontains $ml2.Substring(66)) { $hashN[$ml2.Substring(66)] + $ml2.Substring(64) } else { $ml2 } } }
    $o7 = Invoke-Step 'check-releases' $aiDir @{} $false
    $o10 = Invoke-Step 'compare' $aiDir @{} $false
    $gotAi = @(Get-Lines $o10 | Where-Object { $_.StartsWith('As installed') } | Sort-Object)
    $wantAi = @($builtPaths | ForEach-Object { "As installed (the difference comes from the build, not from you): $($byPath[$_][2])" } | Sort-Object)
    Write-Check ($o7.Contains('Installed MANIFEST: differs from the published release') -and (($gotAi -join '|') -ceq ($wantAi -join '|')) -and -not $compareOut.Contains('As installed') -and $o10.Contains('Safety check complete.')) 'as-installed' "a kit whose MANIFEST.sha256 differs: step 7 says 'differs', step 10 prints 'As installed' for exactly the KEEP and CONFLICT files that match it" ($o7 + "`n" + ($gotAi -join "`n"))
    $unsDir = Copy-Kit 'unsafe'
    $badPaths = @('../outside.txt', '/abs/path.txt', 'back\slash.txt', 'drive:x.txt')
    $nmf = Join-Path $unsDir '_daaf_lite_update\new\daaf-lite-starter-kit\MANIFEST.sha256'
    $nmfText = [IO.File]::ReadAllText($nmf)
    if (-not $nmfText.EndsWith("`n")) { $nmfText += "`n" }
    foreach ($bp in $badPaths) { $nmfText += ('0' * 64) + '  ' + $bp + "`n" }
    [IO.File]::WriteAllText($nmf, $nmfText)
    $o = Invoke-Step 'hash-files' $unsDir @{} $false
    $unsTsv = [IO.File]::ReadAllText((Join-Path $unsDir '_daaf_lite_update\lists\hashes.tsv'))
    $unsShown = @(Get-Lines $o | Where-Object { $_.StartsWith('Unsafe path skipped: ') } | Sort-Object)
    $unsWant = @($badPaths | ForEach-Object { "Unsafe path skipped: $_" } | Sort-Object)
    $unsInTsv = @($badPaths | Where-Object { $unsTsv.Contains($_) })
    Write-Check ((($unsShown -join '|') -ceq ($unsWant -join '|')) -and $unsInTsv.Count -eq 0 -and $o.Contains('Hashing complete.')) 'unsafe-path' "step 8 shows each 'Unsafe path skipped' line (Write-Host) and keeps the path out of hashes.tsv" $o

    # @@ UNREADABLE_KIT_FILES (steps 8 and 10: an unreadable file, here held open with no sharing, stops the update before any plan)
    $updLoc = @($classes | Where-Object { $_[0] -ceq 'UPDATE' } | ForEach-Object { $_[2] } | Sort-Object)[0]
    $confLoc = @($classes | Where-Object { $_[0] -ceq 'CONFLICT' } | ForEach-Object { $_[2] } | Sort-Object)[0]
    $nrDir = Copy-Kit 'unreadable-kit'
    $nrHashes = Join-Path $nrDir '_daaf_lite_update\lists\hashes.tsv'
    $nrRows = @([IO.File]::ReadAllLines($nrHashes) | Where-Object { $_ }).Count
    $nrLocks = @()
    try {
        foreach ($lk in $updLoc, $confLoc) { $nrLocks += [IO.File]::Open((Join-Path $nrDir $lk.Replace('/', '\')), [IO.FileMode]::Open, [IO.FileAccess]::ReadWrite, [IO.FileShare]::None) }
        $nr10 = Invoke-Step 'compare' $nrDir @{} $false
        $nr8 = Invoke-Step 'hash-files' $nrDir @{} $false
    } finally { foreach ($nrS in $nrLocks) { $nrS.Close() } }
    $nrStored = @([IO.File]::ReadAllLines($nrHashes) | Where-Object { $_ -and (($_ -split "`t")[1] -in @($updLoc, $confLoc)) })
    Write-Check ((Test-Lines $nr8 @("Could not read: $updLoc", "Could not read: $confLoc", "Files checked: $($nrRows - 2)", 'Hashing stopped: some files could not be read.')) -and -not $nr8.Contains('Hashing complete.') -and $nrStored.Count -eq 0) 'unreadable-step8' "step 8 prints 'Could not read' for each unreadable kit file, stores no fingerprint for it, and ends with 'Hashing stopped' instead of 'Hashing complete.'" $nr8
    Write-Check ((Test-Lines $nr10 @("Could not read: $updLoc", "Could not read: $confLoc", 'Safety check complete.')) -and -not $nr10.Contains('Not safe')) 'unreadable-step10' "step 10 prints 'Could not read' for an unreadable changed file and for an unreadable file due to be replaced, and never calls either 'Not safe'" $nr10

    # @@ STEPS_12_TO_19
    Copy-Item -LiteralPath (Join-Path $fx 'decisions.txt') -Destination (Join-Path $stage 'lists\decisions.txt')
    $decisions = @(foreach ($dl in [IO.File]::ReadAllLines((Join-Path $fx 'decisions.txt'))) { if ($dl.Trim()) { , ($dl.Trim() -split '\s+') } })
    $o = Invoke-Step 'backup' $kit
    $mBk = [regex]::Match($o, '(?m)^Backup folder: (\S+)$')
    $bk = if ($mBk.Success) { $mBk.Groups[1].Value } else { '' }
    Write-Check ($bk -ne '' -and (Test-Lines $o @("Decisions read: $($decisions.Count)", 'failed: 0', 'Backup complete.'))) 'step13' "step 13 backs up into $bk" $o
    if ($bk -eq '') { throw 'no backup folder; cannot go on' }

    # @@ DECISIONS_AGAINST_GROUPS (review S1)
    $linkedPath = @($classes | Where-Object { $_[0] -ceq 'LINKED' })[0][1]
    $samePath = @($classes | Where-Object { $_[0] -ceq 'SAME' })[0][1]
    $refused = @("take $linkedPath", 'take CLAUDE.md', 'take KIT_VERSION.txt', "take $samePath", 'remove .claude/skills/workflow-extension/SKILL.md', 'merge NOTICE.md', 'take .claude/skills/coding-standards/SKILL.md', 'merge CLAUDE.md')
    $grpDir = Copy-Kit 'groupdecisions'
    Remove-Item -LiteralPath (Join-Path $grpDir $bk) -Recurse -Force
    [IO.File]::WriteAllText((Join-Path $grpDir '_daaf_lite_update\lists\decisions.txt'), ("merge CLAUDE.md`n" + (($refused | ForEach-Object { "$_`n" }) -join '')))
    $o = Invoke-Step 'backup' $grpDir @{} $false
    $gotRef = @(Get-Lines $o | Where-Object { $_.StartsWith('Decision not understood: ') } | ForEach-Object { $_.Substring(25) })
    $grpBk = @(Get-ChildItem -LiteralPath $grpDir -Directory -Filter '_update_backup_*')
    Write-Check ((($gotRef -join '|') -ceq ($refused -join '|')) -and $o.Contains('Backup not started: fix the decisions list first') -and $grpBk.Count -eq 0) 'step13-groups' "step 13 refuses take on a LINKED file, a repeated path, and every action its file's group does not allow; it backs up nothing" $o
    $tidyRef = @($classes | Where-Object { $_[0] -ceq 'REMOVED' })[0][1]
    $rstatsRef = @($classes | Where-Object { $_[0] -ceq 'REMOVED-EDITED' })[0][1]
    $allowed = @('take .claude/skills/science-communication/SKILL.md', 'merge .claude/settings.json', 'merge .claude/skills/survey-r/SKILL.md', 'take NOTICE.md', 'take .claude/agents/code-scout.md', 'merge .claude/skills/fixest/references/new-topic.md', "remove $tidyRef", "remove $rstatsRef")
    $okgDir = Copy-Kit 'alloweddecisions'
    Remove-Item -LiteralPath (Join-Path $okgDir $bk) -Recurse -Force
    [IO.File]::WriteAllText((Join-Path $okgDir '_daaf_lite_update\lists\decisions.txt'), (($allowed | ForEach-Object { "$_`n" }) -join ''))
    $o = Invoke-Step 'backup' $okgDir @{} $false
    $nMerge = @([IO.File]::ReadAllLines((Join-Path $okgDir '_daaf_lite_update\lists\merge.txt')) | Where-Object { $_ }).Count
    $nRemove = @([IO.File]::ReadAllLines((Join-Path $okgDir '_daaf_lite_update\lists\remove.txt')) | Where-Object { $_ }).Count
    Write-Check ((Test-Lines $o @("Decisions read: $($allowed.Count)", 'failed: 0', 'Backup complete.')) -and -not $o.Contains('Decision not understood') -and $nMerge -eq 3 -and $nRemove -eq 2) 'step13-allowed' 'step 13 accepts take on CONFLICT, GONE and GONE-CHANGED, merge on CONFLICT, COLLISION and NEW, remove on REMOVED and REMOVED-EDITED' $o

    # @@ STEP_13_FAILURE_REPORT (a file the backup cannot read: held open with no sharing by this script)
    $bfDir = Copy-Kit 'backupfails'
    Remove-Item -LiteralPath (Join-Path $bfDir $bk) -Recurse -Force
    $lockedRel = '.claude/skills/workflow-extension/SKILL.md'
    $lockStream = [IO.File]::Open((Join-Path $bfDir $lockedRel.Replace('/', '\')), [IO.FileMode]::Open, [IO.FileAccess]::ReadWrite, [IO.FileShare]::None)
    try { $o = Invoke-Step 'backup' $bfDir @{} $false } finally { $lockStream.Close() }
    $mBk2 = [regex]::Match($o, '(?m)^Backup folder: (\S+)$')
    $bk2 = if ($mBk2.Success) { $mBk2.Groups[1].Value } else { '' }
    Write-Check ($bk2 -ne '' -and $o.Contains("Not backed up: $lockedRel") -and [regex]::IsMatch($o, '(?m)^Backed up: \d+, failed: 1$')) 'step13-fail' "step 13 reports 'Not backed up' and 'failed: 1' for a file it cannot read (a file locked by another program)" $o
    if ($bk2 -ne '') {
        $ckBefore = Invoke-Step 'check-kit' $bfDir @{} $false
        [IO.File]::WriteAllText((Join-Path $bfDir "$bk2\UPDATE_REPORT.md"), "# Kit update report`nStatus: stopped before any change (backup failed at step 13)`n")
        $ckAfter = Invoke-Step 'check-kit' $bfDir @{} $false
        Write-Check ($ckBefore.Contains("Unfinished update: $bk2") -and $ckAfter.Contains("Earlier update: $bk2 (Status: stopped before any change (backup failed at step 13))") -and -not $ckAfter.Contains('Unfinished')) 'step13-report' "after a failed backup, step 3 shows 'Unfinished update' until the report is written, then its status line" ($ckBefore + "`n" + $ckAfter)
    }
    $o = Invoke-Step 'copy-ordinary' $kit
    Write-Check (Test-Lines $o @('failed: 0', 'Copy complete.')) 'step14' 'step 14 copies the ordinary files' $o
    $inter = Join-Path $work 'interrupted'
    Copy-Item -LiteralPath $kit -Destination $inter -Recurse
    $o = Invoke-Step 'check-kit' $inter @{} $false
    Write-Check ($o.Contains("Unfinished update: $bk")) 'interrupted' 'an update stopped after step 14 shows as unfinished' $o
    $o = Invoke-Step 'copy-protection' $kit
    Write-Check (Test-Lines $o @('failed: 0', 'Copy complete.')) 'step15' 'step 15 copies the protection files' $o
    $mergedLocs = @()
    foreach ($dd in $decisions) {
        if ($dd[0] -ceq 'merge') {
            $loc = $byPath[$dd[1]][2]
            $mergedLocs += $loc
            Copy-Item -LiteralPath (Join-Path $fx ('merged\' + $loc.Replace('/', '\'))) -Destination (Join-Path $kit $loc.Replace('/', '\'))
        }
    }
    Write-Check $true 'step16' "step 16 SIMULATED: $($mergedLocs.Count) merged files copied into place from the fixture"
    $o = Invoke-Step 'settings-parse' $kit
    Write-Check ($o.Contains('settings.json parses') -and -not $o.Contains('does not parse')) 'step16-parse' 'the merged settings.json parses' $o

    # @@ PROTECTION_CHECK (step 16's check-protection and restore-protection)
    $withBk = @{ 'BACKUP_FOLDER' = $bk }
    $o = Invoke-Step 'check-protection' $kit $withBk
    Write-Check ((Test-Lines $o @('settings.json parses', 'Protection check: passed', 'Protection check complete.')) -and -not $o.Contains('Missing')) 'protect' "step 16's protection check passes after the merge" $o
    $sjRel = '.claude/settings.json'
    $ppRel = '.claude/hooks/protected-paths.txt'
    # Returns the check's result; the caller calls Write-Check (Write-Output inside a function would become its return value).
    function Test-ProtCase([string]$caseId, [string]$relFile, [scriptblock]$change, [string[]]$wantMissing, [bool]$parseOk) {
        $caseDir = Copy-Kit ('protect-' + $caseId)
        Edit-TextLines (Join-Path $caseDir $relFile.Replace('/', '\')) $change
        $co = Invoke-Step 'check-protection' $caseDir $withBk $false
        $gotM = @(Get-Lines $co | Where-Object { $_.StartsWith('Missing') } | Sort-Object)
        $wantM = @($wantMissing | Where-Object { $_ } | Sort-Object)
        $nProb = $wantM.Count
        if (-not $parseOk) { $nProb++ }
        $okCase = (($gotM -join '|') -ceq ($wantM -join '|')) -and ($co.Contains('settings.json parses') -eq $parseOk) -and $co.Contains("Protection check: failed, problems: $nProb") -and $co.Contains('Protection check complete.')
        return [pscustomobject]@{ Ok = $okCase; Out = $co; Dir = $caseDir }
    }
    $teamAsk = $vals['TEAM_ASK']
    $shippedDeny = $vals['SHIPPED_DENY']
    $teamFolder = $vals['TEAM_FOLDER']
    $pc = Test-ProtCase 'ask' $sjRel { param($ls) $ls | Where-Object { $_.Trim() -cne ('"' + $teamAsk + '",') } } @("Missing (added by your team) in ${sjRel}: `"$teamAsk`"") $true
    Write-Check $pc.Ok 'protect-ask' 'the protection check fails, naming the rule, when a team ask rule is missing' $pc.Out
    $dAsk = $pc.Dir
    $pc = Test-ProtCase 'deny' $sjRel { param($ls) $ls | Where-Object { $_.Trim() -cne ('"' + $shippedDeny + '",') } } @("Missing (from the new release) in ${sjRel}: `"$shippedDeny`"") $true
    Write-Check $pc.Ok 'protect-deny' 'the protection check fails, naming the rule, when a deny rule of the new release is missing' $pc.Out
    $pc = Test-ProtCase 'folder' $ppRel { param($ls) $ls | Where-Object { $_ -cne $teamFolder } } @("Missing (added by your team) in ${ppRel}: $teamFolder") $true
    Write-Check $pc.Ok 'protect-folder' 'the protection check fails, naming the folder, when a team protected folder is missing' $pc.Out
    $pc = Test-ProtCase 'comma' $sjRel { param($ls) $ci = 0; while ($ci -lt $ls.Count -and -not $ls[$ci].Trim().StartsWith(']')) { $ci++ }; $ls[$ci - 1] = $ls[$ci - 1] + ','; $ls } @() $false
    Write-Check $pc.Ok 'protect-comma' 'the protection check fails on a trailing comma (settings.json does not parse)' $pc.Out
    $putOut = Invoke-Step 'restore-protection' $dAsk $withBk
    $sameBk = $true
    foreach ($rf in $sjRel, $ppRel) { if ((Get-Sha (Join-Path $dAsk $rf.Replace('/', '\'))) -ne (Get-Sha (Join-Path $dAsk "$bk\files\$($rf.Replace('/', '\'))"))) { $sameBk = $false } }
    $prot2 = Invoke-Step 'check-protection' $dAsk $withBk $false
    $prot3 = Invoke-Step 'restore-protection' $dAsk $withBk $false
    Write-Check ((Test-Lines $putOut @('Put back your previous copy: .claude\settings.json', 'Put back your previous copy: .claude\hooks\protected-paths.txt', 'Put back: 2, failed: 0', 'Put-back complete.')) -and $sameBk -and (Test-Lines $prot2 @("${sjRel}: your previous copy", "${ppRel}: your previous copy", 'Protection check: passed')) -and ((@(Get-Lines $prot3) -join '|') -ceq 'Put back: 0, failed: 0|Put-back complete.')) 'protect-putback' "the put-back restores both previous copies byte for byte; the protection check then says 'your previous copy' and passes; a second put-back does nothing" ($putOut + "`n" + $prot2 + "`n" + $prot3)
    # Both copies of protected-paths.txt (live and backup) identical but unreadable (held open with no sharing by this
    # script): never "your previous copy" or already put back (both Get-FileHash calls return nothing).
    $puDir = Join-Path $work 'protect-unreadable'
    Copy-Item -LiteralPath $dAsk -Destination $puDir -Recurse
    $puLocks = @()
    try {
        foreach ($lk in (Join-Path $puDir $ppRel.Replace('/', '\')), (Join-Path $puDir "$bk\files\$($ppRel.Replace('/', '\'))")) { $puLocks += [IO.File]::Open($lk, [IO.FileMode]::Open, [IO.FileAccess]::ReadWrite, [IO.FileShare]::None) }
        $puCheck = Invoke-Step 'check-protection' $puDir $withBk $false
        $puPut = Invoke-Step 'restore-protection' $puDir $withBk $false
    } finally { foreach ($puS in $puLocks) { $puS.Close() } }
    Write-Check ((Test-Lines $puCheck @("${ppRel}: could not be read", "${sjRel}: your previous copy", 'Protection check: failed, problems: 1', 'Protection check complete.')) -and -not $puCheck.Contains("${ppRel}: your previous copy")) 'protect-unreadable' "the protection check fails with 'could not be read' when the live and backed-up protected-paths.txt cannot be read, never 'your previous copy'" $puCheck
    Write-Check (Test-Lines $puPut @('Not put back: .claude\hooks\protected-paths.txt', 'Put back: 0, failed: 1', 'Put-back complete.')) 'putback-unreadable' "the put-back reports 'Not put back' and 'failed: 1' for an unreadable protected-paths.txt, never treating two unreadable copies as the same" $puPut
    $removes = @($decisions | Where-Object { $_[0] -ceq 'remove' })
    if ($removes.Count -gt 0) {
        $o = Invoke-Step 'move-removed' $kit
        Write-Check (Test-Lines $o @(": $($removes.Count), failed: 0", 'Move complete.')) 'step17' 'step 17 moves the agreed removals into the backup folder' $o
    }
    $o = Invoke-Step 'version-files' $kit
    Write-Check ($o.Trim() -eq "Version now: $((Get-Content -LiteralPath (Join-Path $newRoot 'KIT_VERSION.txt') -TotalCount 1))") 'step18' 'step 18 writes the new version files' $o
    $o = Invoke-Step 'check-update' $kit
    $gotLines = @($o -split "`n" | Where-Object { $_.Trim() } | Sort-Object)
    $wantLines = @(@($mergedLocs | ForEach-Object { "Combined (new release plus your changes): $_" }) + @("KIT_VERSION.txt and MANIFEST.sha256: the new release's", 'Update check complete.') | Sort-Object)
    Write-Check (($gotLines -join "`n") -ceq ($wantLines -join "`n")) 'step19' "step 19 prints exactly one 'Combined' line per merged file and nothing unexpected" $o
    $o = Invoke-Step 'guard-parse' $kit
    Write-Check ($o.Trim() -ceq 'guard.ps1 parses') 'guard-parse' "the guard parse check says 'guard.ps1 parses' after the update" $o
    $gpDir = Join-Path $work 'brokenguard'
    $null = New-Item -ItemType Directory -Force -Path (Join-Path $gpDir '.claude\hooks')
    [IO.File]::WriteAllText((Join-Path $gpDir '.claude\hooks\guard.ps1'), ([IO.File]::ReadAllText((Join-Path $kit '.claude\hooks\guard.ps1')) + "`r`nfunction {`r`n"))
    $o = Invoke-Step 'guard-parse' $gpDir @{} $false
    Write-Check ($o.Contains('guard.ps1 does not parse:') -and -not $o.Contains('guard.ps1 parses')) 'guard-parse-bad' "the guard parse check says 'guard.ps1 does not parse' for a guard.ps1 with a syntax error" $o

    # @@ STILL_YOUR_PREVIOUS_COPY (step 19, dry run S5)
    $spDir = Copy-Kit 'stillprevious'
    $sciLoc = $byPath['.claude/skills/science-communication/SKILL.md'][2]
    $pplLoc = $byPath['.claude/hooks/protected-paths.txt'][2]
    Copy-Item -LiteralPath (Join-Path $spDir "$bk\files\$($sciLoc.Replace('/', '\'))") -Destination (Join-Path $spDir $sciLoc.Replace('/', '\'))
    Copy-Item -LiteralPath (Join-Path $spDir '_daaf_lite_update\new\daaf-lite-starter-kit\.claude\hooks\protected-paths.txt') -Destination (Join-Path $spDir $pplLoc.Replace('/', '\'))
    $o = Invoke-Step 'check-update' $spDir @{} $false
    $gotSp = @(Get-Lines $o | Sort-Object)
    $wantSp = @(@($mergedLocs | Where-Object { $_ -cne $sciLoc -and $_ -cne $pplLoc } | ForEach-Object { "Combined (new release plus your changes): $_" }) + @("Still your previous copy: the new version's changes are not in: $sciLoc", "Same as the new release, so your changes may not be back in: $pplLoc", "KIT_VERSION.txt and MANIFEST.sha256: the new release's", 'Update check complete.') | Sort-Object)
    Write-Check (($gotSp -join "`n") -ceq ($wantSp -join "`n")) 'step19-still' "step 19 prints 'Still your previous copy' for a merged file still equal to the user's old copy, and 'Same as the new release' for one whose changes were not put back" $o
    # An unreadable merged file at step 19 (held open with no sharing): "Could not read", never "Combined".
    $u19Dir = Copy-Kit 'unreadable-step19'
    $m19 = @($mergedLocs)[0]
    $u19Lock = [IO.File]::Open((Join-Path $u19Dir $m19.Replace('/', '\')), [IO.FileMode]::Open, [IO.FileAccess]::ReadWrite, [IO.FileShare]::None)
    try { $u19Out = Invoke-Step 'check-update' $u19Dir @{} $false } finally { $u19Lock.Close() }
    $got19 = @(Get-Lines $u19Out | Sort-Object)
    $want19 = @(@($mergedLocs | Where-Object { $_ -cne $m19 } | ForEach-Object { "Combined (new release plus your changes): $_" }) + @("Could not read: $m19", "KIT_VERSION.txt and MANIFEST.sha256: the new release's", 'Update check complete.') | Sort-Object)
    Write-Check (($got19 -join "`n") -ceq ($want19 -join "`n")) 'unreadable-step19' "step 19 reports an unreadable merged file as 'Could not read', never 'Combined'" $u19Out
    $o = Invoke-Step 'check-claude-md' $kit
    $sides = @($o -split "`n" | Where-Object { $_.StartsWith('<=') -or $_.StartsWith('=>') })
    Write-Check ((Test-Lines $o @("CLAUDE.md outside Team settings: the new release's", 'CLAUDE.md check complete.')) -and $sides.Count -eq 1 -and $sides[0] -ceq ('=> ' + $vals['NEW_KEY_LINE'])) 'step19-claude' 'the CLAUDE.md check shows only the planned new Team settings line' $o
    [IO.File]::WriteAllText((Join-Path $kit "$bk\UPDATE_REPORT.md"), "# Kit update report`nStatus: complete`n")
    $o = Invoke-Step 'check-kit' $kit
    Write-Check ($o.Contains("Earlier update: $bk (Status: complete)")) 'step3-after' 'a later step 3 lists this update as finished' $o

    # @@ RESTORE
    $restored = Join-Path $work 'restored'
    Copy-Item -LiteralPath $kit -Destination $restored -Recurse
    $preRestore = Get-Snap $restored
    $o = Invoke-Step 'restore' $restored @{ 'BACKUP_FOLDER' = $bk } $false
    $restoreOut = $o
    $backed = Get-Snap (Join-Path $kit "$bk\files")
    $afterRestore = Get-Snap $restored
    $bad = @($backed.Keys | Where-Object { $afterRestore[$_] -ne $pre[$_] })
    Write-Check ($o.Contains('Restore complete.') -and $bad.Count -eq 0 -and $backed.Count -gt 0) 'restore' "the restore command brings back all $($backed.Count) backed-up files byte for byte" (($bad -join "`n") + "`n" + $o)

    # @@ RESTORE_DETAILS (undo step 3: skip identical files, save first, counts; step 4; step 5)
    $sameR = @($backed.Keys | Where-Object { $preRestore[$_] -eq $backed[$_] } | Sort-Object)
    $savedR = @($backed.Keys | Where-Object { $preRestore.ContainsKey($_) -and $preRestore[$_] -ne $backed[$_] } | Sort-Object)
    $nAll = $backed.Count - $sameR.Count
    $svd = @(Get-ChildItem -LiteralPath (Join-Path $restored $bk) -Directory -Filter 'before_restore_*')
    $gotSavedR = @(Get-Lines $restoreOut | Where-Object { $_.StartsWith('Saved first: ') } | ForEach-Object { $_.Substring(13).Replace('\', '/') } | Sort-Object)
    $badSaved = @()
    if ($svd.Count -eq 1) {
        $svSnap = Get-Snap $svd[0].FullName
        $badSaved = @($savedR | Where-Object { $svSnap[$_] -ne $preRestore[$_] })
        if ($svSnap.Count -ne $savedR.Count) { $badSaved += "the folder holds $($svSnap.Count) files" }
    }
    Write-Check ($restoreOut.Contains("Unchanged: $($sameR.Count), saved first: $($savedR.Count), restored: $nAll, failed: 0") -and (($gotSavedR -join '|') -ceq ($savedR -join '|')) -and $svd.Count -eq 1 -and $badSaved.Count -eq 0 -and -not $restoreOut.Contains('No KIT_VERSION.txt in the backup')) 'restore-saved' "the restore saves the $($savedR.Count) live files it replaces into one before_restore_* folder, byte for byte, and prints the counts" ($restoreOut + "`n" + ($badSaved -join "`n"))
    $withBk = @{ 'BACKUP_FOLDER' = $bk }
    $o = Invoke-Step 'restore' $restored $withBk
    $svd2 = @(Get-ChildItem -LiteralPath (Join-Path $restored $bk) -Directory -Filter 'before_restore_*')
    Write-Check (((@(Get-Lines $o) -join '|') -ceq "Unchanged: $($backed.Count), saved first: 0, restored: 0, failed: 0|Restore complete.") -and $svd2.Count -eq 1) 'restore-again' 'a second restore skips every file (each is the same as its backup copy) and saves nothing' $o
    $o = Invoke-Step 'check-protection' $restored $withBk $false
    $protOk = $true
    foreach ($rf in '.claude/settings.json', '.claude/hooks/protected-paths.txt') { if (-not ($o.Contains("${rf}: your previous copy") -or $o.Contains("${rf}: not replaced by this update"))) { $protOk = $false } }
    Write-Check ($protOk -and $o.Contains('Protection check: passed')) 'restore-protect' "after a complete restore, the protection check says 'your previous copy' for both files and passes" $o
    $rpPath = Join-Path $restored "$bk\UPDATE_REPORT.md"
    [IO.File]::WriteAllText($rpPath, "# Kit update report`nStatus: undone on 2026-12-11: every file in files/ was copied back`n")
    $o = Invoke-Step 'check-kit' $restored @{} $false
    Write-Check ($o.Contains("Earlier update: $bk (Status: undone on 2026-12-11: every file in files/ was copied back)") -and -not $o.Contains('Unfinished')) 'step3-undone' "a later step 3 reads an undone update's status line" $o
    # A read-only target: the restore says "Restore incomplete." and a second run finishes the job.
    $roDir = Copy-Kit 'readonly'
    $tgtRel = '.claude\skills\workflow-extension\SKILL.md'
    $tgtPath = Join-Path $roDir $tgtRel
    Set-ItemProperty -LiteralPath $tgtPath -Name IsReadOnly -Value $true
    try { $roOut = Invoke-Step 'restore' $roDir $withBk $false } finally { Set-ItemProperty -LiteralPath $tgtPath -Name IsReadOnly -Value $false }
    Write-Check ((Test-Lines $roOut @("Saved first: $tgtRel", "Not restored: $tgtRel", "Unchanged: $($sameR.Count), saved first: $($savedR.Count), restored: $($nAll - 1), failed: 1", 'Restore incomplete.')) -and -not $roOut.Contains('Restore complete.')) 'restore-readonly' "the restore reports 'Not restored', 'failed: 1' and 'Restore incomplete.' for a read-only target" $roOut
    # Rerun at once, with no wait. The first run's before_restore_* folder holds a saved copy of the target that kept
    # its ReadOnly attribute. Stand-ins for earlier runs, each holding a read-only copy of the target, take this
    # second's folder name and the next ten, so the rerun must pick a free name of its own.
    $roLive = Get-Sha $tgtPath
    $roT0 = Get-Date
    foreach ($tk in 0..10) {
        $roBlock = Join-Path $roDir ("$bk\before_restore_" + $roT0.AddSeconds($tk).ToString('yyyy-MM-dd_HHmmss') + "\$tgtRel")
        if (-not (Test-Path -LiteralPath $roBlock)) {
            $null = New-Item -ItemType Directory -Force -Path (Split-Path -Parent $roBlock)
            [IO.File]::WriteAllText($roBlock, "an earlier restore's saved copy`n")
            Set-ItemProperty -LiteralPath $roBlock -Name IsReadOnly -Value $true
        }
    }
    $roTaken = @{}
    foreach ($roD in Get-ChildItem -LiteralPath (Join-Path $roDir $bk) -Directory -Filter 'before_restore_*') { $roTaken[$roD.Name] = Get-Snap $roD.FullName }
    $roOut2 = Invoke-Step 'restore' $roDir $withBk $false
    $roNew = @(Get-ChildItem -LiteralPath (Join-Path $roDir $bk) -Directory -Filter 'before_restore_*' | Where-Object { -not $roTaken.ContainsKey($_.Name) })
    Write-Check ((Test-Lines $roOut2 @("Unchanged: $($backed.Count - 1), saved first: 1, restored: 1, failed: 0", 'Restore complete.')) -and (Get-Sha $tgtPath) -eq (Get-Sha (Join-Path $roDir "$bk\files\$tgtRel"))) 'restore-rerun' 'once the file is writable again, the same restore skips what it restored and finishes' $roOut2
    $okTaken = $true
    foreach ($tn in $roTaken.Keys) {
        $nowSnap = Get-Snap (Join-Path $roDir "$bk\$tn")
        if ($nowSnap.Count -ne $roTaken[$tn].Count) { $okTaken = $false }
        foreach ($sk in $roTaken[$tn].Keys) { if ($nowSnap[$sk] -ne $roTaken[$tn][$sk]) { $okTaken = $false } }
    }
    $newSnap = if ($roNew.Count -eq 1) { Get-Snap $roNew[0].FullName } else { @{} }
    Write-Check ($roNew.Count -eq 1 -and $roNew[0].Name -match '^before_restore_\d{4}-\d{2}-\d{2}_\d{6}_\d+$' -and $newSnap.Count -eq 1 -and $newSnap[$tgtRel.Replace('\', '/')] -eq $roLive -and $okTaken) 'restore-unique' 'a rerun whose before_restore_<date>_<time> name is taken saves into a new folder with a number after the name, and changes no earlier folder' ($roOut2 + "`nnew folders: " + (@($roNew | ForEach-Object { $_.Name }) -join ', '))
    # Both copies of one file (live and backup) identical but unreadable (held open with no sharing): never "Unchanged".
    $urDir = Join-Path $work 'restore-unreadable'
    Copy-Item -LiteralPath $restored -Destination $urDir -Recurse
    $urLocks = @()
    try {
        foreach ($lk in (Join-Path $urDir $tgtRel), (Join-Path $urDir "$bk\files\$tgtRel")) { $urLocks += [IO.File]::Open($lk, [IO.FileMode]::Open, [IO.FileAccess]::ReadWrite, [IO.FileShare]::None) }
        $urOut = Invoke-Step 'restore' $urDir $withBk $false
    } finally { foreach ($urS in $urLocks) { $urS.Close() } }
    Write-Check ((Test-Lines $urOut @("Not restored (its current copy could not be saved first): $tgtRel", "Unchanged: $($backed.Count - 1), saved first: 0, restored: 0, failed: 1", 'Restore incomplete.')) -and -not $urOut.Contains('Restore complete.')) 'restore-unreadable' "the restore never counts a file it cannot read as unchanged: with both copies unreadable it says 'Not restored' and 'failed: 1'" $urOut

    # @@ UNDO_VERSION_FILES (undo step 5)
    $o = Invoke-Step 'undo-version-files' $restored @{ 'BACKUP_FOLDER' = '_update_backup_none' }
    Write-Check ($o.Trim() -ceq 'No backup files in _update_backup_none' -and (Test-Path -LiteralPath (Join-Path $restored 'KIT_VERSION.txt')) -and -not (Test-Path -LiteralPath (Join-Path $restored '_update_backup_none'))) 'undo-version-missing' 'undo-version-files refuses a backup folder that does not exist, and moves nothing' $o
    $o = Invoke-Step 'undo-version-files' $restored $withBk $false
    Write-Check (((@(Get-Lines $o) -join '|') -ceq 'Moved: 0, failed: 0|Move complete.') -and (Test-Path -LiteralPath (Join-Path $restored 'MANIFEST.sha256')) -and -not (Test-Path -LiteralPath (Join-Path $restored "$bk\added_by_update"))) 'undo-version-kept' 'undo-version-files moves nothing when the backup holds both version files' $o
    $nvDir = Copy-Kit 'noversion'
    foreach ($vf in 'KIT_VERSION.txt', 'MANIFEST.sha256') { Remove-Item -LiteralPath (Join-Path $nvDir "$bk\files\$vf") }
    $oR = Invoke-Step 'restore' $nvDir $withBk $false
    $o = Invoke-Step 'undo-version-files' $nvDir $withBk $false
    $abDir = Join-Path $nvDir "$bk\added_by_update"
    $movedOk = $true
    foreach ($vf in 'KIT_VERSION.txt', 'MANIFEST.sha256') { if ((Test-Path -LiteralPath (Join-Path $nvDir $vf)) -or -not (Test-Path -LiteralPath (Join-Path $abDir $vf)) -or (Get-Sha (Join-Path $abDir $vf)) -ne (Get-Sha (Join-Path $newRoot $vf))) { $movedOk = $false } }
    $wantUv = @("Moved into $bk\added_by_update: KIT_VERSION.txt", "Moved into $bk\added_by_update: MANIFEST.sha256", 'Moved: 2, failed: 0', 'Move complete.')
    Write-Check ($oR.Contains('No KIT_VERSION.txt in the backup') -and $oR.Contains('Restore complete.') -and ((@(Get-Lines $o | Sort-Object) -join '|') -ceq (@($wantUv | Sort-Object) -join '|')) -and $movedOk) 'undo-version-moved' 'for a kit that had no version files, the restore says so, and undo-version-files moves the two version files into added_by_update' ($oR + "`n" + $o)
    Copy-Item -LiteralPath (Join-Path $newRoot 'KIT_VERSION.txt') -Destination (Join-Path $nvDir 'KIT_VERSION.txt')
    $o = Invoke-Step 'undo-version-files' $nvDir $withBk $false
    Write-Check (((@(Get-Lines $o) -join '|') -ceq "Not moved (already in $bk\added_by_update): KIT_VERSION.txt|Moved: 0, failed: 1|Move complete.") -and (Test-Path -LiteralPath (Join-Path $nvDir 'KIT_VERSION.txt'))) 'undo-version-again' 'undo-version-files never overwrites a file already in added_by_update' $o

    # @@ STEP_21
    $o = Invoke-Step 'delete-temp' $kit @{} $true 'ask'
    Write-Check (-not (Test-Path -LiteralPath $stage)) 'step21' 'step 21 deletes the temporary folder' $o

    # @@ FINAL_ASSERTIONS
    $post = Get-Snap $kit
    $replaced = @($classes | Where-Object { $_[0] -in 'UPDATE', 'REFRESH', 'NEW' } | ForEach-Object { $_[2] })
    $removedLocs = @($removes | ForEach-Object { $byPath[$_[1]][2] })
    $prefix = "$bk/files/"
    $bkFiles = @{}
    foreach ($k in $post.Keys) { if ($k.StartsWith($prefix)) { $bkFiles[$k.Substring($prefix.Length)] = $post[$k] } }
    $bad = @($bkFiles.Keys | Where-Object { $bkFiles[$_] -ne $pre[$_] })
    $wantBk = @(@($replaced) + @($mergedLocs) + @($removedLocs) + @('KIT_VERSION.txt', 'MANIFEST.sha256') | Where-Object { $pre.ContainsKey($_) } | Sort-Object -Unique)
    $haveBk = @($bkFiles.Keys | Sort-Object)
    Write-Check ($bad.Count -eq 0 -and ($wantBk -join '|') -ceq ($haveBk -join '|')) 'backup' "every replaced or moved file has a byte-exact backup ($($bkFiles.Count) files)" ("differs: " + ($bad -join ', ') + "`nwanted: " + ($wantBk -join ', ') + "`nhave: " + ($haveBk -join ', '))
    $bad = @(foreach ($row in $classes) { if ($row[0] -in 'UPDATE', 'REFRESH', 'NEW' -and $post[$row[2]] -ne $NM[$row[1]]) { $row[2] } })
    Write-Check ($bad.Count -eq 0) 'replaced' "all $($replaced.Count) replaced and new files are the new release's" ($bad -join "`n")
    $bad = @($mergedLocs | Where-Object { $post[$_] -ne (Get-Sha (Join-Path $fx ('merged\' + $_.Replace('/', '\')))) })
    Write-Check ($bad.Count -eq 0) 'merged' "all $($mergedLocs.Count) merged files are as step 16 left them" ($bad -join "`n")
    $changedSet = @{}
    foreach ($x in @($replaced) + @($mergedLocs) + @($removedLocs)) { $changedSet[$x] = 1 }
    $bad = @(foreach ($row in $classes) { if ($row[0] -ne 'VERSION' -and -not $changedSet.ContainsKey($row[2]) -and $post[$row[2]] -ne $pre[$row[2]]) { $row[2] } })
    Write-Check ($bad.Count -eq 0) 'left-alone' 'every file the plan left alone is unchanged' ($bad -join "`n")
    $bad = @($removedLocs | Where-Object { $post.ContainsKey($_) -or $bkFiles[$_] -ne $pre[$_] })
    Write-Check ($bad.Count -eq 0) 'moved' "the $($removedLocs.Count) moved files are gone from the kit and in the backup" ($bad -join "`n")
    $locSet = @{}
    foreach ($row in $classes) { $locSet[$row[2]] = 1 }
    $bad = @($pre.Keys | Where-Object { -not $locSet.ContainsKey($_) -and $_ -ne 'MANIFEST.sha256' -and $post[$_] -ne $pre[$_] })
    $bad += @($post.Keys | Where-Object { -not $pre.ContainsKey($_) -and -not $locSet.ContainsKey($_) -and -not $_.StartsWith("$bk/") })
    Write-Check ($bad.Count -eq 0) 'outside' 'nothing outside the kit files changed (research projects, tools, CLAUDE.local.md, personal settings, the junction)' ($bad -join "`n")
    $gbytes = [IO.File]::ReadAllBytes((Join-Path $kit '.claude\hooks\guard.sh'))
    Write-Check (-not ($gbytes -contains 13)) 'guard-lf' 'guard.sh has LF line endings again'
    Write-Check ($post['KIT_VERSION.txt'] -eq (Get-Sha (Join-Path $newRoot 'KIT_VERSION.txt')) -and $post['MANIFEST.sha256'] -eq (Get-Sha (Join-Path $newRoot 'MANIFEST.sha256'))) 'final' "KIT_VERSION.txt and MANIFEST.sha256 are the new release's"

    # @@ GUARDS
    $bad = @($script:guardLog | Where-Object { $p4 = $_.Split("`t"); $p4[2] -ne $p4[3] })
    Write-Check ($bad.Count -eq 0) 'guards' "$($script:guardLog.Count) guard decisions: no opinion on every command, a prompt before step 21's deletion (base and new guard.ps1)" ($bad -join "`n")
}
catch {
    Write-Check $false 'harness' "the harness stopped with an error: $($_.Exception.Message)" ($_.ScriptStackTrace)
}
finally {
    if ($Keep) { Write-Output "Work folder kept: $work" }
    else {
        # Remove the junction itself first (never recurse through it), then the work folder.
        $jp = Join-Path $work 'fx\kit\daaf-lite-starter-kit\.claude\skills\grant-prospecting'
        if (Test-Path -LiteralPath $jp) { try { [IO.Directory]::Delete($jp, $false) } catch { } }
        Remove-Item -LiteralPath $work -Recurse -Force -ErrorAction SilentlyContinue
    }
}

$fails = @($script:results | Where-Object { $_ -eq 'FAIL' }).Count
Write-Output ''
Write-Output "TOTAL $($script:results.Count)  PASS $($script:results.Count - $fails)  FAIL $fails  (commands run with $Shell; PowerShell $($PSVersionTable.PSVersion))"
if ($fails -gt 0) { exit 1 }
exit 0
