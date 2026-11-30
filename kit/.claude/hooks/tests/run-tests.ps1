# run-tests.ps1 - run the daaf-lite guard battery against guard.ps1 (Windows).
#
# Usage, from the kit folder, in a PowerShell window or through Claude:
#   powershell -NoProfile -ExecutionPolicy Bypass -File .claude\hooks\tests\run-tests.ps1
# Test the guard under PowerShell 7 as well, if it is installed:
#   powershell -NoProfile -ExecutionPolicy Bypass -File .claude\hooks\tests\run-tests.ps1 -Shell pwsh
# If cases fail, add -ShowErrors: each failure then also shows the guard's debug line, including any error
# (with its line number) that made the guard fail open.
#
# Reads cases.tsv (rows whose shell column is "ps"), builds a small fixture folder in tests\fixture\, starts
# the guard for each case exactly as .claude\settings.json does (powershell.exe -NoProfile -NonInteractive
# -ExecutionPolicy Bypass -File guard.ps1), pipes the case in as Claude Code would, and compares the decision
# with the expected one. Prints one line per failure, a TOTAL/PASS/FAIL line and the median time per case;
# exits 1 if any case fails. Writes nothing outside tests\fixture\, which it deletes at the end.
# Pure ASCII, Windows PowerShell 5.1 compatible.

# @@ PREAMBLE
param(
    [string]$Guard = '',
    [string]$Shell = 'powershell.exe',
    [switch]$ShowErrors
)
$ErrorActionPreference = 'Stop'
$here = $PSScriptRoot
if ($Guard -eq '') { $Guard = Join-Path (Split-Path -Parent $here) 'guard.ps1' }
$Guard = (Resolve-Path -LiteralPath $Guard).ProviderPath
$cases = Join-Path $here 'cases.tsv'
$fixture = Join-Path $here 'fixture'
if (-not (Test-Path -LiteralPath $cases)) { Write-Error "cases.tsv not found next to this script"; exit 1 }
if (-not (Get-Command $Shell -ErrorAction SilentlyContinue)) { Write-Error "$Shell not found"; exit 1 }

# @@ FIXTURE
if (Test-Path -LiteralPath $fixture) { Remove-Item -LiteralPath $fixture -Recurse -Force }
$dirs = @('research\T\data\raw', 'research\T\inputs', 'research\T\scripts\scratch\tmp', 'research\T\output\tables',
          'research\T\output\logs', 'research\T\data\processed', '_daaf_lite_download', 'research\E\data\raw')
foreach ($d in $dirs) { $null = New-Item -ItemType Directory -Force -Path (Join-Path $fixture $d) }
$files = @('research\T\data\raw\cases.csv', 'research\T\inputs\memo.txt', 'research\T\scripts\scratch\probe_a.R',
           'research\T\scripts\scratch\tmp\x.txt', 'research\T\output\tables\old.csv', 'budget.xlsx', 'report.docx',
           '_daaf_lite_download\kit.zip')
foreach ($f in $files) { [System.IO.File]::WriteAllText((Join-Path $fixture $f), "x`n") }
$fixtureAbs = (Resolve-Path -LiteralPath $fixture).ProviderPath

# @@ HELPERS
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
function New-HookInput([string]$tool, [string]$command) {
    return '{"session_id":"test","hook_event_name":"PreToolUse","tool_name":' + (ConvertTo-JsonText $tool) +
        ',"tool_input":{"command":' + (ConvertTo-JsonText $command) + '},"cwd":' + (ConvertTo-JsonText $fixtureAbs) + '}'
}
function Invoke-Guard([string]$payload, [hashtable]$extraEnv, [string]$guardPath = '') {
    if ($guardPath -eq '') { $guardPath = $Guard }
    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = $Shell
    if ($null -ne $extraEnv -and $extraEnv.ContainsKey('__COMMAND')) {
        $psi.Arguments = '-NoProfile -NonInteractive -Command "' + $extraEnv['__COMMAND'] + '"'
    } else {
        $psi.Arguments = '-NoProfile -NonInteractive -ExecutionPolicy Bypass -File "' + $guardPath + '"'
    }
    $psi.WorkingDirectory = $fixtureAbs
    $psi.UseShellExecute = $false
    $psi.CreateNoWindow = $true
    $psi.RedirectStandardInput = $true
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError = $true
    $psi.StandardOutputEncoding = [System.Text.Encoding]::UTF8
    $psi.StandardErrorEncoding = [System.Text.Encoding]::UTF8
    if ($psi.EnvironmentVariables.ContainsKey('DAAF_LITE_GUARD_DEBUG')) { $psi.EnvironmentVariables.Remove('DAAF_LITE_GUARD_DEBUG') }
    if ($ShowErrors) { $psi.EnvironmentVariables['DAAF_LITE_GUARD_DEBUG'] = '1' }
    if ($null -ne $extraEnv) { foreach ($k in $extraEnv.Keys) { if ($k -ne '__COMMAND') { $psi.EnvironmentVariables[$k] = $extraEnv[$k] } } }
    $sw = [System.Diagnostics.Stopwatch]::StartNew()
    $p = [System.Diagnostics.Process]::Start($psi)
    $outTask = $p.StandardOutput.ReadToEndAsync()
    $errTask = $p.StandardError.ReadToEndAsync()
    $bytes = (New-Object System.Text.UTF8Encoding($false)).GetBytes($payload)
    try { $p.StandardInput.BaseStream.Write($bytes, 0, $bytes.Length) } catch { }
    try { $p.StandardInput.Close() } catch { }
    if (-not $p.WaitForExit(60000)) { try { $p.Kill() } catch { }; return [pscustomobject]@{ Code = -1; Out = ''; Err = 'timed out'; Ms = 60000 } }
    $p.WaitForExit()
    $sw.Stop()
    return [pscustomobject]@{ Code = $p.ExitCode; Out = $outTask.Result; Err = $errTask.Result; Ms = $sw.ElapsedMilliseconds }
}

# @@ CLM_PROBE
# Constrained Language Mode can be simulated with __PSLockdownPolicy=4 on many machines; skip the case if not.
$clm = Invoke-Guard '' @{ '__PSLockdownPolicy' = '4'; '__COMMAND' = '$ExecutionContext.SessionState.LanguageMode' }
$clmWorks = ($clm.Out.Trim() -eq 'ConstrainedLanguage')

# @@ BROKEN_COPY
# A copy of guard.ps1 with a syntax error (one extra closing brace), for the @BROKEN case: PowerShell then
# cannot start the script and exits 1, which Claude Code treats as a non-blocking error (fail open).
$brokenGuard = Join-Path $fixtureAbs 'guard_broken.ps1'
[System.IO.File]::WriteAllText($brokenGuard, [System.IO.File]::ReadAllText($Guard) + "`n}`n")

# @@ RUN
$total = 0; $pass = 0; $fail = 0; $skip = 0
$times = New-Object System.Collections.Generic.List[long]
foreach ($line in [System.IO.File]::ReadAllLines($cases)) {
    if ($line.StartsWith('#') -or $line.Trim() -eq '') { continue }
    $parts = $line.Split("`t")
    if ($parts.Count -lt 5 -or $parts[1] -ne 'ps') { continue }
    $id = $parts[0]; $expect = $parts[2]; $fix = $parts[3]; $command = $parts[4].Replace('<NL>', "`n").Replace('<U0001>', [string][char]1)
    $total++
    $made = @()
    if ($fix -ne '-') {
        foreach ($f in $fix.Split(',')) {
            $fp = Join-Path $fixtureAbs $f
            $null = New-Item -ItemType Directory -Force -Path (Split-Path -Parent $fp)
            [System.IO.File]::WriteAllText($fp, "x`n"); $made += $fp
        }
    }
    $envx = $null
    $target = ''
    $payload = New-HookInput 'PowerShell' $command
    if ($command.StartsWith('@')) {
        $tag = $command.Split(' ')[0]
        $rest = ''
        if ($command.IndexOf(' ') -gt 0) { $rest = $command.Substring($command.IndexOf(' ') + 1) }
        switch ($tag) {
            '@EMPTY' { $payload = '' }
            '@NOTJSON' { $payload = 'not json' }
            '@NO_TOOL_INPUT' { $payload = '{"session_id":"test","hook_event_name":"PreToolUse","tool_name":"PowerShell","cwd":' + (ConvertTo-JsonText $fixtureAbs) + '}' }
            '@TOOL_READ' { $payload = '{"session_id":"test","hook_event_name":"PreToolUse","tool_name":"Read","tool_input":{"file_path":"research/T/data/raw/cases.csv"},"cwd":' + (ConvertTo-JsonText $fixtureAbs) + '}' }
            '@TOOL_BASH' { $payload = New-HookInput 'Bash' $rest }
            '@BADJSON' { $payload = '{"tool_name":"PowerShell","tool_input":{"command":"sudo ls"' }
            '@LONG' { $pad = $rest + ('x' * 60000); $payload = New-HookInput 'PowerShell' $pad }
            '@CLM' { $payload = New-HookInput 'PowerShell' $rest; $envx = @{ '__PSLockdownPolicy' = '4' } }
            '@BROKEN' { $payload = New-HookInput 'PowerShell' $rest; $target = $brokenGuard }
            default { $payload = $null }
        }
        if ($tag -eq '@CLM' -and -not $clmWorks) {
            $skip++; $pass++
            Write-Output "SKIP $id : Constrained Language Mode could not be simulated on this machine (counted as a pass)"
            continue
        }
    }
    if ($null -eq $payload) { $got = 'error'; $r = [pscustomobject]@{ Code = 99; Out = ''; Err = "unknown special case $command"; Ms = 0 } }
    else {
        $r = Invoke-Guard $payload $envx $target
        $times.Add($r.Ms)
        $got = 'error'
        $out = $r.Out.Trim()
        if ($target -ne '') {
            # The broken copy must not block (exit 2) and must print no decision; exit 1 is expected.
            if ($r.Code -ne 2 -and $out -eq '') { $got = 'none' }
        }
        elseif ($r.Code -eq 2) { $got = 'deny' }
        elseif ($r.Code -eq 0 -and $out -eq '') { $got = 'none' }
        elseif ($r.Code -eq 0) {
            try {
                $o = $out | ConvertFrom-Json
                $dec = [string]$o.hookSpecificOutput.permissionDecision
                $why = [string]$o.hookSpecificOutput.permissionDecisionReason
                if ($dec -eq 'ask' -and $why.StartsWith('daaf-lite: ')) { $got = 'ask' }
                elseif ($dec -eq 'deny' -and $why.StartsWith('daaf-lite blocked this')) { $got = 'deny' }
                else { $got = "$dec-bad-message" }
            } catch { $got = 'bad-json' }
        }
    }
    if ($got -eq $expect) { $pass++ }
    else {
        $fail++
        Write-Output ("FAIL {0}: expected {1}, got {2} (exit {3})" -f $id, $expect, $got, $r.Code)
        if ($r.Out) { Write-Output ("     stdout: " + $r.Out.Substring(0, [Math]::Min(300, $r.Out.Length))) }
        if ($r.Err) { Write-Output ("     stderr: " + $r.Err.Substring(0, [Math]::Min(300, $r.Err.Length))) }
    }
    foreach ($m in $made) { Remove-Item -LiteralPath $m -Force }
}

# @@ REPORT
$median = 0
if ($times.Count -gt 0) { $sorted = @($times | Sort-Object); $median = $sorted[[int][Math]::Floor($sorted.Count / 2)] }
$ver = (& $Shell -NoProfile -NonInteractive -Command '$PSVersionTable.PSVersion.ToString()') | Select-Object -First 1
Write-Output ("TOTAL {0} / PASS {1} / FAIL {2}  ({3} {4}; {5} skipped; median {6} ms per case)" -f $total, $pass, $fail, $Shell, $ver, $skip, $median)
if ($median -gt 2000) { Write-Output "NOTE: the median is above 2 seconds per case; brief section 6 treats that as a finding." }
Remove-Item -LiteralPath $fixture -Recurse -Force
if ($fail -gt 0) { exit 1 }
exit 0
