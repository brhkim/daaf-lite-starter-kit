# guard.ps1 - daaf-lite-starter-kit PreToolUse guard for Claude Code's PowerShell tool.
#
# Runs in Windows PowerShell 5.1 (on every Windows computer) and in PowerShell 7. Claude Code starts it for
# every PowerShell tool call (see .claude/settings.json) and pipes the call as JSON on stdin. The guard reads
# the command with PowerShell's own parser and answers in one of three ways:
#   - no opinion: prints nothing, exits 0 (the permission mode decides, as if the guard were absent);
#   - ask:        prints one JSON object asking the user to confirm, exits 0;
#   - deny:       prints one JSON object refusing the call, with the reason for Claude, exits 0.
# It never allows anything. Any error, odd input or locked-down session means "no opinion" (fail open).
# What each check does is described in .claude/hooks/README.md; the test battery is in tests/.
# Debugging: set DAAF_LITE_GUARD_DEBUG=1 to get one line on stderr describing the decision, or the error
# (with its line number) that made the guard fail open.
# This file must stay pure ASCII: Windows PowerShell 5.1 reads a file without a byte-order mark as ANSI.

# @@ PREAMBLE
$ErrorActionPreference = 'Stop'
trap { exit 0 }
try {
    if ($ExecutionContext.SessionState.LanguageMode -ne 'FullLanguage') { exit 0 }

    # @@ CONFIG
    # Lists a team may edit. Names are lower case; a ".exe" suffix and any folder are ignored when matching.
    $script:Downloaders = @('invoke-webrequest', 'invoke-restmethod', 'start-bitstransfer')
    $script:Interpreters = @('sh', 'bash', 'zsh', 'python', 'python3', 'py', 'perl', 'ruby', 'node', 'rscript')
    $script:RInstallTokens = 'install\.packages|update\.packages|remove\.packages|remotes::|devtools::install|pak::|renv::install|renv::restore|renv::init|renv::hydrate|renv::update|biocmanager::install'
    $script:InstallCmdlets = @('install-module', 'install-package', 'install-psresource', 'install-script')
    $script:DocTypes = '\.(xlsx|xlsm|xls|docx|pptx)$'
    $script:Aliases = @{
        'rm' = 'remove-item'; 'del' = 'remove-item'; 'erase' = 'remove-item'; 'rd' = 'remove-item'
        'rmdir' = 'remove-item'; 'ri' = 'remove-item'
        'mv' = 'move-item'; 'move' = 'move-item'; 'mi' = 'move-item'
        'ren' = 'rename-item'; 'rni' = 'rename-item'
        'cp' = 'copy-item'; 'copy' = 'copy-item'; 'cpi' = 'copy-item'
        'sc' = 'set-content'; 'ac' = 'add-content'; 'clc' = 'clear-content'; 'tee' = 'tee-object'; 'epcsv' = 'export-csv'
        'iwr' = 'invoke-webrequest'; 'curl' = 'invoke-webrequest'; 'wget' = 'invoke-webrequest'; 'irm' = 'invoke-restmethod'
        'iex' = 'invoke-expression'; 'start' = 'start-process'; 'saps' = 'start-process'; 'ii' = 'invoke-item'
        'cd' = 'set-location'; 'chdir' = 'set-location'; 'sl' = 'set-location'; 'pushd' = 'push-location'
    }
    # Parameters of the cmdlets the guard reads: V take a value, S are switches, P bind by position, A are aliases.
    $script:Specs = @{
        'remove-item'       = @{ V = @('path', 'literalpath', 'filter', 'include', 'exclude', 'credential', 'stream'); S = @('recurse', 'force'); P = @('path'); A = @{ 'lp' = 'literalpath'; 'pspath' = 'literalpath' } }
        'move-item'         = @{ V = @('path', 'literalpath', 'destination', 'filter', 'include', 'exclude', 'credential'); S = @('force', 'passthru'); P = @('path', 'destination'); A = @{ 'lp' = 'literalpath'; 'pspath' = 'literalpath' } }
        'rename-item'       = @{ V = @('path', 'literalpath', 'newname', 'credential'); S = @('force', 'passthru'); P = @('path', 'newname'); A = @{ 'lp' = 'literalpath'; 'pspath' = 'literalpath' } }
        'copy-item'         = @{ V = @('path', 'literalpath', 'destination', 'filter', 'include', 'exclude', 'credential', 'fromsession', 'tosession'); S = @('container', 'force', 'passthru', 'recurse'); P = @('path', 'destination'); A = @{ 'lp' = 'literalpath'; 'pspath' = 'literalpath' } }
        'set-content'       = @{ V = @('path', 'literalpath', 'value', 'encoding', 'filter', 'include', 'exclude', 'credential', 'stream'); S = @('force', 'passthru', 'nonewline', 'asbytestream'); P = @('path', 'value'); A = @{ 'lp' = 'literalpath'; 'pspath' = 'literalpath' } }
        'add-content'       = @{ V = @('path', 'literalpath', 'value', 'encoding', 'filter', 'include', 'exclude', 'credential', 'stream'); S = @('force', 'passthru', 'nonewline', 'asbytestream'); P = @('path', 'value'); A = @{ 'lp' = 'literalpath'; 'pspath' = 'literalpath' } }
        'clear-content'     = @{ V = @('path', 'literalpath', 'filter', 'include', 'exclude', 'credential', 'stream'); S = @('force'); P = @('path'); A = @{ 'lp' = 'literalpath'; 'pspath' = 'literalpath' } }
        'out-file'          = @{ V = @('filepath', 'literalpath', 'encoding', 'inputobject', 'width'); S = @('append', 'force', 'noclobber', 'nonewline'); P = @('filepath', 'encoding'); A = @{ 'path' = 'filepath'; 'lp' = 'literalpath'; 'pspath' = 'literalpath' } }
        'tee-object'        = @{ V = @('filepath', 'literalpath', 'inputobject', 'variable', 'encoding'); S = @('append'); P = @('filepath'); A = @{ 'path' = 'filepath'; 'lp' = 'literalpath'; 'pspath' = 'literalpath' } }
        'export-csv'        = @{ V = @('path', 'literalpath', 'inputobject', 'delimiter', 'encoding', 'quotefields', 'usequotes'); S = @('append', 'force', 'noclobber', 'notypeinformation', 'includetypeinformation', 'useculture'); P = @('path', 'delimiter'); A = @{ 'lp' = 'literalpath'; 'pspath' = 'literalpath' } }
        'start-process'     = @{ V = @('filepath', 'argumentlist', 'credential', 'workingdirectory', 'redirectstandarderror', 'redirectstandardinput', 'redirectstandardoutput', 'verb', 'windowstyle'); S = @('loaduserprofile', 'nonewwindow', 'passthru', 'usenewenvironment', 'wait'); P = @('filepath', 'argumentlist'); A = @{ 'path' = 'filepath'; 'args' = 'argumentlist' } }
        'invoke-item'       = @{ V = @('path', 'literalpath', 'filter', 'include', 'exclude', 'credential'); S = @(); P = @('path'); A = @{ 'lp' = 'literalpath' } }
        'invoke-webrequest' = @{ V = @('uri', 'outfile', 'method', 'body', 'headers', 'contenttype', 'infile', 'usersession', 'sessionvariable', 'credential', 'proxy', 'useragent', 'timeoutsec', 'maximumredirection'); S = @('usebasicparsing', 'passthru', 'usedefaultcredentials', 'disablekeepalive'); P = @('uri'); A = @{} }
        'invoke-restmethod' = @{ V = @('uri', 'outfile', 'method', 'body', 'headers', 'contenttype', 'infile', 'usersession', 'sessionvariable', 'credential', 'proxy', 'useragent', 'timeoutsec', 'maximumredirection'); S = @('usebasicparsing', 'passthru', 'usedefaultcredentials', 'disablekeepalive'); P = @('uri'); A = @{} }
        'expand-archive'    = @{ V = @('path', 'literalpath', 'destinationpath'); S = @('force', 'passthru'); P = @('path', 'destinationpath'); A = @{ 'lp' = 'literalpath'; 'pspath' = 'literalpath' } }
        'start-bitstransfer' = @{ V = @('source', 'destination', 'displayname', 'description', 'priority', 'transfertype', 'credential'); S = @('asynchronous', 'suspended'); P = @('source', 'destination'); A = @{} }
    }
    $script:CommonValue = @('erroraction', 'warningaction', 'informationaction', 'errorvariable', 'warningvariable', 'informationvariable', 'outvariable', 'outbuffer', 'pipelinevariable')
    $script:CommonSwitch = @('verbose', 'debug', 'whatif', 'confirm')
    $script:PsValueFlags = @('executionpolicy', 'windowstyle', 'inputformat', 'outputformat', 'configurationname', 'psconsolefile', 'version', 'workingdirectory', 'settingsfile', 'custompipename')
    $script:PsValueAliases = @('ep', 'ex', 'w', 'if', 'of', 'wd')

    $script:Findings = New-Object System.Collections.Generic.List[object]
    $script:Partial = $false
    $script:Cwd = ''
    $script:Frags = New-Object System.Collections.Generic.List[string]

    # @@ HELPERS
    function Add-Finding([string]$kind, [string]$id, [string]$detail) {
        $script:Findings.Add([pscustomobject]@{ Kind = $kind; Id = $id; Detail = $detail })
    }
    function Get-Leaf([string]$p) {
        if ([string]::IsNullOrEmpty($p)) { return '' }
        $q = $p.TrimEnd('\', '/')
        $i = [Math]::Max($q.LastIndexOf('\'), $q.LastIndexOf('/'))
        if ($i -ge 0) { return $q.Substring($i + 1) }
        return $q
    }
    function Get-Plain([string]$n) {
        # Command word without folder, module prefix or .exe, in lower case; no alias resolution.
        $b = (Get-Leaf $n).ToLowerInvariant()
        if ($b.EndsWith('.exe')) { $b = $b.Substring(0, $b.Length - 4) }
        return $b
    }
    function Get-Base([string]$n) {
        $b = Get-Plain $n
        if ($script:Aliases.ContainsKey($b)) { $b = $script:Aliases[$b] }
        return $b
    }
    function Get-Norm([string]$p) { return $p.ToLowerInvariant().Replace('\', '/') }
    function Test-Protected([string]$p) {
        if ([string]::IsNullOrEmpty($p)) { return $false }
        $q = Get-Norm $p
        if ($q -match $script:DocTypes) { return $true }
        $q = '/' + $q + '/'
        foreach ($f in $script:Frags) { if ($q.Contains('/' + $f)) { return $true } }
        return $false
    }
    function Test-Scratch([string]$p) {
        $q = '/' + (Get-Norm $p) + '/'
        if ($q.Contains('/../')) { return $false }
        return $q.Contains('/scripts/scratch/')
    }
    function Test-Unreadable([string]$p) { return ($p -match '[$%`]') }
    function Test-Rooted([string]$p) { return ($p -match '^([A-Za-z]:|\\|/|~)') }
    function Resolve-TestPath([string]$p) {
        if ($p.StartsWith('~')) { $p = $HOME + $p.Substring(1) }
        try {
            if (-not [System.IO.Path]::IsPathRooted($p)) { $p = [System.IO.Path]::Combine($script:Cwd, $p) }
        } catch { return $null }
        return $p
    }
    function Test-Hit([string]$mode, [string]$p, [string]$p2) {
        # E: the path exists. F: it is an existing file. D: it is a folder and p2 (a file in it) exists.
        # N: it is a folder that already holds at least one file or folder.
        try {
            $a = Resolve-TestPath $p
            if ($null -eq $a) { return $true }
            if ($mode -eq 'E') { return (Test-Path -LiteralPath $a) }
            if ($mode -eq 'F') { return (Test-Path -LiteralPath $a -PathType Leaf) }
            if ($mode -eq 'D') {
                $b = Resolve-TestPath $p2
                if ($null -eq $b) { return $true }
                return ((Test-Path -LiteralPath $a -PathType Container) -and (Test-Path -LiteralPath $b))
            }
            if ($mode -eq 'N') {
                if (-not (Test-Path -LiteralPath $a -PathType Container)) { return $false }
                $en = [System.IO.Directory]::EnumerateFileSystemEntries($a).GetEnumerator()
                try { return $en.MoveNext() } finally { $en.Dispose() }
            }
        } catch { return $true }
        return $false
    }
    # Ask about an original if the file test passes; ask at once if the path cannot be tested.
    function Add-Original([string]$mode, [string]$p, [string]$p2, [bool]$unknown, [bool]$cd) {
        $shown = $p
        if ($mode -eq 'D') { $shown = $p2 }
        $probe = $shown
        if ($mode -eq 'N') { $probe = $p.TrimEnd('\', '/') + '/x' }
        if (-not (Test-Protected $probe)) { return }
        if ($unknown -or ($p -match '[*?\[%$]') -or ($p2 -match '[*?\[%$]') -or ($cd -and -not (Test-Rooted $p))) {
            Add-Finding 'ask' 'A2' $shown
            return
        }
        if (Test-Hit $mode $p $p2) { Add-Finding 'ask' 'A2' $shown }
    }
    function Test-EncodedFlag([string]$t) {
        $t = $t.ToLowerInvariant()
        if (-not ($t.StartsWith('-') -or $t.StartsWith('/'))) { return $false }
        $f = $t.TrimStart('-', '/')
        if ($f.Length -eq 0) { return $false }
        if ($f -eq 'ec') { return $true }
        return 'encodedcommand'.StartsWith($f)
    }
    function Test-HasIex([string]$t) { return ($t -match '(^|[^a-z0-9_-])(iex|invoke-expression)([^a-z0-9_-]|$)') }
    function Test-RunAsText([string]$t) { return ($t -match '-verb[: ]+["'']?runas') }

    # @@ WORDS
    function New-DaafValue([string]$text, [bool]$unknown) {
        return [pscustomobject]@{ Text = $text; Unknown = $unknown }
    }
    function Get-ValueItems($e) {
        $items = New-Object System.Collections.Generic.List[object]
        $tn = $e.GetType().Name
        if ($tn -eq 'ArrayLiteralAst') {
            foreach ($x in $e.Elements) { foreach ($y in (Get-ValueItems $x)) { $items.Add($y) } }
        } elseif ($tn -eq 'StringConstantExpressionAst') {
            $items.Add((New-DaafValue ([string]$e.Value) $false))
        } elseif ($tn -eq 'ExpandableStringExpressionAst') {
            $items.Add((New-DaafValue ([string]$e.Value) ($e.NestedExpressions.Count -gt 0)))
        } else {
            $items.Add((New-DaafValue ([string]$e.Extent.Text) $true))
        }
        return , $items
    }
    # The arguments of a command, in order: each with Text, IsParam, Name (parameter name), Items (values).
    function Get-Words($c) {
        $list = New-Object System.Collections.Generic.List[object]
        $els = $c.CommandElements
        for ($i = 1; $i -lt $els.Count; $i++) {
            $e = $els[$i]
            if ($e.GetType().Name -eq 'CommandParameterAst') {
                $argItems = $null
                if ($null -ne $e.Argument) { $argItems = Get-ValueItems $e.Argument }
                $list.Add([pscustomobject]@{ Text = [string]$e.Extent.Text; IsParam = $true; Name = ([string]$e.ParameterName).ToLowerInvariant(); Items = $argItems })
            } else {
                $items = Get-ValueItems $e
                $texts = @($items | ForEach-Object { $_.Text })
                $list.Add([pscustomobject]@{ Text = ($texts -join ','); IsParam = $false; Name = ''; Items = $items })
            }
        }
        return , $list
    }
    # The arguments as plain strings, in the case they were typed (callers lower-case where they need to).
    function Get-Texts($words) {
        $t = New-Object System.Collections.Generic.List[string]
        foreach ($w in $words) {
            if ($w.IsParam -and $null -ne $w.Items) {
                $t.Add('-' + $w.Name)
                foreach ($it in $w.Items) { $t.Add([string]$it.Text) }
            } else { $t.Add([string]$w.Text) }
        }
        return , $t
    }
    function Resolve-Param($spec, [string]$n) {
        if ($spec.A.ContainsKey($n)) { return [pscustomobject]@{ Name = $spec.A[$n]; IsSwitch = $false } }
        foreach ($v in ($spec.V + $script:CommonValue)) { if ($v -eq $n) { return [pscustomobject]@{ Name = $v; IsSwitch = $false } } }
        foreach ($s in ($spec.S + $script:CommonSwitch)) { if ($s -eq $n) { return [pscustomobject]@{ Name = $s; IsSwitch = $true } } }
        foreach ($v in $spec.V) { if ($v.StartsWith($n)) { return [pscustomobject]@{ Name = $v; IsSwitch = $false } } }
        foreach ($s in $spec.S) { if ($s.StartsWith($n)) { return [pscustomobject]@{ Name = $s; IsSwitch = $true } } }
        foreach ($s in $script:CommonSwitch) { if ($s.StartsWith($n)) { return [pscustomobject]@{ Name = $s; IsSwitch = $true } } }
        return [pscustomobject]@{ Name = $n; IsSwitch = $false }
    }
    # Bind a cmdlet's arguments to parameter names; returns Named (name -> list of value items).
    function Split-Args($spec, $words) {
        $named = @{}
        $pos = New-Object System.Collections.Generic.List[object]
        $i = 0
        while ($i -lt $words.Count) {
            $w = $words[$i]
            if ($w.IsParam -and $w.Name -ne '' -and $w.Name -ne '-') {
                $r = Resolve-Param $spec $w.Name
                if (-not $named.ContainsKey($r.Name)) { $named[$r.Name] = New-Object System.Collections.Generic.List[object] }
                if ($null -ne $w.Items) {
                    foreach ($it in $w.Items) { $named[$r.Name].Add($it) }
                } elseif ($r.IsSwitch) {
                    $named[$r.Name].Add((New-DaafValue '' $false))
                } elseif ($i + 1 -lt $words.Count -and -not $words[$i + 1].IsParam) {
                    foreach ($it in $words[$i + 1].Items) { $named[$r.Name].Add($it) }
                    $i++
                }
                $i++
                continue
            }
            $pos.Add($w)
            $i++
        }
        $k = 0
        foreach ($pname in $spec.P) {
            if ($named.ContainsKey($pname)) { continue }
            if ($k -lt $pos.Count) {
                $named[$pname] = New-Object System.Collections.Generic.List[object]
                foreach ($it in $pos[$k].Items) { $named[$pname].Add($it) }
                $k++
            }
        }
        return [pscustomobject]@{ Named = $named; Pos = $pos }
    }
    function Get-Values($parsed, [string[]]$names) {
        $out = New-Object System.Collections.Generic.List[object]
        foreach ($n in $names) {
            if ($parsed.Named.ContainsKey($n)) { foreach ($it in $parsed.Named[$n]) { if ($it.Text -ne '') { $out.Add($it) } } }
        }
        return , $out
    }

    # @@ SHARED_RULES (installers and git, used for PowerShell commands and cmd /c bodies)
    function Get-InstallHit([string]$b, $t, [string]$shown) {
        $t = @($t | ForEach-Object { ([string]$_).ToLowerInvariant() })
        $nonopt = @($t | Where-Object { -not ($_.StartsWith('-') -or $_.StartsWith('/')) })
        $a1 = ''; $a2 = ''
        if ($nonopt.Count -ge 1) { $a1 = $nonopt[0] }
        if ($nonopt.Count -ge 2) { $a2 = $nonopt[1] }
        $j = (@($t) -join ' ')
        if ($b -match '^pip[0-9.]*$' -and ($a1 -eq 'install' -or $a1 -eq 'uninstall')) { return "$shown $a1" }
        if ($b -match '^(python[0-9.]*|py)$' -and ($j -match 'pip[0-9.]* +(install|uninstall)' -or $j -match 'ensurepip')) { return "$shown -m pip" }
        if ($b -match '^(conda|mamba|micromamba)$' -and ($a1 -match '^(install|create|remove|update|uninstall)$' -or $a2 -match '^(install|create|remove|update)$')) { return "$shown $a1" }
        if ($b -eq 'uv' -and (($a1 -eq 'pip' -and ($a2 -eq 'install' -or $a2 -eq 'uninstall' -or $a2 -eq 'sync')) -or $a1 -eq 'add' -or $a1 -eq 'sync' -or ($a1 -eq 'tool' -and $a2 -eq 'install'))) { return "uv $a1" }
        if ($b -eq 'uvx' -and $a1 -ne '') { return 'uvx' }
        if ($b -eq 'pipx' -and ($a1 -eq 'install' -or $a1 -eq 'run')) { return "pipx $a1" }
        if ($b -eq 'poetry' -and $a1 -match '^(install|add|update)$') { return "poetry $a1" }
        if (($b -eq 'pdm' -or $b -eq 'pixi') -and $a1 -match '^(install|add)$') { return "$b $a1" }
        if ($b -eq 'npm' -and ($a1 -eq 'install' -or $a1 -eq 'i' -or $a1 -eq 'ci')) { return "npm $a1" }
        if ($b -eq 'npx' -and $a1 -ne '') { return 'npx' }
        if ($b -eq 'brew' -and $a1 -match '^(install|upgrade|reinstall)$') { return "brew $a1" }
        if ($b -eq 'winget' -and $a1 -match '^(install|upgrade)$') { return "winget $a1" }
        if (($b -eq 'choco' -or $b -eq 'scoop') -and $a1 -eq 'install') { return "$shown install" }
        if ($b -eq 'msiexec') { return 'msiexec' }
        if ($script:InstallCmdlets -contains $b) { return $shown }
        if ($b -eq 'r' -and $a1 -eq 'cmd' -and $a2 -eq 'install') { return 'R CMD INSTALL' }
        if (($b -eq 'r' -or $b -eq 'rscript') -and $j -match $script:RInstallTokens) { return "$shown with an install call" }
        return ''
    }
    function Get-GitHit($t) {
        $t = @($t)
        $k = 0
        while ($k -lt $t.Count) {
            $w = $t[$k]
            if ($w -ceq '-C' -or $w -eq '-c' -or $w -eq '--git-dir' -or $w -eq '--work-tree' -or $w -eq '--namespace') { $k += 2; continue }
            if ($w.StartsWith('-')) { $k++; continue }
            break
        }
        if ($k -ge $t.Count) { return '' }
        $sub = $t[$k]; $hit = ''; $staged = $false; $wtree = $false; $delf = $false; $forcef = $false
        for ($j = $k + 1; $j -lt $t.Count; $j++) {
            $w = $t[$j]
            if ($sub -eq 'reset' -and $w -eq '--hard') { $hit = 'reset --hard' }
            if ($sub -eq 'clean' -and ($w -eq '--force' -or ($w -match '^-[a-z]*f' -and -not $w.StartsWith('--')))) { $hit = 'clean -f' }
            if ($sub -eq 'checkout' -and ($w -eq '--' -or $w -eq '.' -or $w -eq '-f' -or $w -eq '--force')) { $hit = "checkout $w" }
            if ($sub -eq 'restore' -and ($w -eq '--staged' -or $w -ceq '-S')) { $staged = $true }
            if ($sub -eq 'restore' -and ($w -eq '--worktree' -or $w -ceq '-W')) { $wtree = $true }
            if ($sub -eq 'push' -and ($w.StartsWith('--force') -or ($w -match '^-[a-z]*f[a-z]*$' -and -not $w.StartsWith('--')) -or $w.StartsWith('+'))) { $hit = 'push --force' }
            if ($sub -eq 'branch') {
                if ($w -cmatch '^-[a-zA-Z]*D' -and -not $w.StartsWith('--')) { $hit = 'branch -D' }
                if ($w -ceq '-d' -or $w -eq '--delete') { $delf = $true }
                if ($w -eq '-f' -or $w -eq '--force') { $forcef = $true }
            }
            if ($sub -eq 'stash' -and $j -eq $k + 1 -and ($w -eq 'drop' -or $w -eq 'clear')) { $hit = "stash $w" }
        }
        if ($sub -eq 'restore' -and (-not $staged -or $wtree)) { $hit = 'restore' }
        if ($sub -eq 'branch' -and $delf -and $forcef) { $hit = 'branch -D' }
        return $hit
    }
    function Test-CopyDest($sources, $dest, [bool]$cd) {
        if ($null -eq $dest) { return }
        Add-Original 'F' $dest.Text '' $dest.Unknown $cd
        $d0 = $dest.Text.TrimEnd('\', '/')
        if ($d0 -eq '') { $d0 = $dest.Text }
        $anyFile = $false
        foreach ($s in $sources) {
            $lf = Get-Leaf $s.Text
            # A wildcard or a variable can name any file: ask if the folder already holds files.
            if ($lf -eq '' -or $lf -match '[*?\[%$]') { $anyFile = $true; continue }
            Add-Original 'D' $dest.Text ($d0 + '\' + $lf) $dest.Unknown $cd
        }
        if ($anyFile) { Add-Original 'N' $dest.Text '' $dest.Unknown $cd }
    }
    # The folder that tar -x (-C) or unzip (-d) unpacks into, or '' (tar.exe ships with Windows 10 and 11).
    function Get-ExtractDest([string]$b, $t) {
        $t = @($t)
        $dest = ''; $x = $false; $keep = $false
        if ($b -eq 'tar') {
            for ($i = 0; $i -lt $t.Count; $i++) {
                $w = [string]$t[$i]
                if ($w -ceq '--extract' -or ($i -eq 0 -and $w -cmatch '^[a-zA-Z]*x') -or ($w -cmatch '^-[a-zA-Z]*x' -and -not $w.StartsWith('--'))) { $x = $true }
                if (($w -ceq '-C' -or $w -eq '--directory') -and $i + 1 -lt $t.Count) { $dest = [string]$t[$i + 1]; $i++; continue }
                if ($w -like '--directory=*') { $dest = $w.Substring(12) }
                if ($w -ceq '-k' -or $w -eq '--keep-old-files' -or $w -eq '--skip-old-files') { $keep = $true }
            }
            if (-not $x -or $keep) { return '' }
            return $dest
        }
        if ($b -eq 'unzip') {
            for ($i = 0; $i -lt $t.Count; $i++) {
                $w = [string]$t[$i]
                if ($w -ceq '-d' -and $i + 1 -lt $t.Count) { $dest = [string]$t[$i + 1]; $i++; continue }
                if ($w -cmatch '^-[a-zA-Z]*n' -and -not $w.StartsWith('--')) { $keep = $true }
            }
            if ($keep) { return '' }
            return $dest
        }
        return ''
    }

    # @@ CMD_BODY (one level: the text after cmd /c or /k)
    function Split-CmdBody([string]$t) {
        $segs = New-Object System.Collections.Generic.List[object]
        $st = @{ Word = (New-Object System.Text.StringBuilder); Started = $false; Redir = ''; Cur = $null }
        $st.Cur = [pscustomobject]@{ Words = (New-Object System.Collections.Generic.List[string]); Redirs = (New-Object System.Collections.Generic.List[string]) }
        $flush = {
            if ($st.Started) {
                $text = $st.Word.ToString()
                if ($st.Redir -eq 'w') { $st.Cur.Redirs.Add($text) }
                elseif ($st.Redir -ne 'r') { $st.Cur.Words.Add($text) }
                $st.Redir = ''
            }
            [void]$st.Word.Clear()
            $st.Started = $false
        }
        $inq = $false
        $i = 0
        $n = $t.Length
        while ($i -lt $n) {
            $ch = $t[$i]
            if ($inq) {
                if ($ch -eq '"') { $inq = $false } else { [void]$st.Word.Append($ch) }
                $i++; continue
            }
            if ($ch -eq '"') { $inq = $true; $st.Started = $true; $i++; continue }
            if ($ch -eq '^' -and $i + 1 -lt $n) { [void]$st.Word.Append($t[$i + 1]); $st.Started = $true; $i += 2; continue }
            if ($ch -eq ' ' -or $ch -eq "`t") { & $flush; $i++; continue }
            if ($ch -eq '&' -or $ch -eq '|') {
                & $flush
                $segs.Add($st.Cur)
                $st.Cur = [pscustomobject]@{ Words = (New-Object System.Collections.Generic.List[string]); Redirs = (New-Object System.Collections.Generic.List[string]) }
                if ($i + 1 -lt $n -and $t[$i + 1] -eq $ch) { $i++ }
                $i++; continue
            }
            if ($ch -eq '>' -or $ch -eq '<') {
                if ($st.Started -and $st.Word.ToString() -match '^[0-9]$') { [void]$st.Word.Clear(); $st.Started = $false } else { & $flush }
                if ($ch -eq '>' -and $i + 1 -lt $n -and $t[$i + 1] -eq '>') { $i++ }
                if ($i + 1 -lt $n -and $t[$i + 1] -eq '&') {
                    $i += 2
                    while ($i -lt $n -and [char]::IsDigit($t[$i])) { $i++ }
                    continue
                }
                if ($ch -eq '>') { $st.Redir = 'w' } else { $st.Redir = 'r' }
                $i++; continue
            }
            [void]$st.Word.Append($ch); $st.Started = $true; $i++
        }
        & $flush
        $segs.Add($st.Cur)
        return , $segs
    }
    function Test-CmdBody([string]$body, [bool]$cdBefore) {
        $cd = $cdBefore
        foreach ($sg in (Split-CmdBody $body)) {
            foreach ($r in $sg.Redirs) {
                if ($r -ne '' -and $r.ToLowerInvariant() -ne 'nul') { Add-Original 'F' $r '' (Test-Unreadable $r) $cd }
            }
            if ($sg.Words.Count -eq 0) { continue }
            $wa = @($sg.Words)
            $b = Get-Plain $wa[0]
            $rest = @()
            if ($wa.Count -gt 1) { $rest = @($wa[1..($wa.Count - 1)]) }
            $lower = @($rest | ForEach-Object { $_.ToLowerInvariant() })
            $flags = @($lower | Where-Object { $_.StartsWith('/') })
            $plain = @($rest | Where-Object { -not $_.StartsWith('/') })
            $joined = ($lower -join ' ')
            if (Test-HasIex ($sg.Words -join ' ')) { Add-Finding 'deny' 'D2' ''; continue }
            if ($b -eq 'cd' -or $b -eq 'chdir' -or $b -eq 'pushd') { $cd = $true; continue }
            if ($b -eq 'runas' -or $b -eq 'sudo' -or $b -eq 'gsudo') { Add-Finding 'deny' 'D3' ''; continue }
            if ($b -eq 'powershell' -or $b -eq 'pwsh') {
                foreach ($x in $lower) { if (Test-EncodedFlag $x) { Add-Finding 'deny' 'D2' ''; break } }
                if (Test-RunAsText $joined) { Add-Finding 'deny' 'D3' '' }
                continue
            }
            if ($b -eq 'del' -or $b -eq 'erase' -or $b -eq 'rd' -or $b -eq 'rmdir') {
                $rec = (@($flags | Where-Object { $_.Contains('/s') }).Count -gt 0)
                if ($rec) {
                    $bad = $null
                    if ($plain.Count -eq 0) { $bad = '(no folder named)' }
                    foreach ($p in $plain) { if ((Test-Unreadable $p) -or -not (Test-Scratch $p)) { $bad = $p; break } }
                    if ($null -ne $bad) { Add-Finding 'ask' 'A1' $bad }
                }
                foreach ($p in $plain) { Add-Original 'E' $p '' (Test-Unreadable $p) $cd }
                continue
            }
            if ($b -eq 'copy' -or $b -eq 'xcopy' -or $b -eq 'move') {
                if ($plain.Count -ge 2) {
                    $srcs = @(); foreach ($p in $plain[0..($plain.Count - 2)]) { $srcs += (New-DaafValue $p (Test-Unreadable $p)) }
                    $dst = $plain[$plain.Count - 1]
                    if ($b -eq 'move') { foreach ($s in $srcs) { Add-Original 'E' $s.Text '' $s.Unknown $cd } }
                    Test-CopyDest $srcs (New-DaafValue $dst (Test-Unreadable $dst)) $cd
                }
                continue
            }
            if ($b -eq 'ren' -or $b -eq 'rename') {
                if ($plain.Count -ge 1) { Add-Original 'E' $plain[0] '' (Test-Unreadable $plain[0]) $cd }
                continue
            }
            if ($b -eq 'robocopy') {
                if ((@($flags | Where-Object { $_ -eq '/mir' -or $_ -eq '/purge' }).Count -gt 0)) {
                    $d = '(robocopy destination)'
                    if ($plain.Count -ge 2) { $d = $plain[1] }
                    if ($plain.Count -lt 2 -or (Test-Unreadable $d) -or -not (Test-Scratch $d)) { Add-Finding 'ask' 'A1' $d }
                }
                if ($plain.Count -ge 2) { Add-Original 'N' $plain[1] '' (Test-Unreadable $plain[1]) $cd }
                continue
            }
            $xd = Get-ExtractDest $b $rest
            if ($xd -ne '') { Add-Original 'N' $xd '' (Test-Unreadable $xd) $cd; continue }
            if ($b -eq 'git') {
                $g = Get-GitHit $rest
                if ($g -ne '') { Add-Finding 'ask' 'A4' $g }
                continue
            }
            $ih = Get-InstallHit $b $lower (Get-Leaf $wa[0])
            if ($ih -ne '') { Add-Finding 'ask' 'A3' $ih }
        }
    }

    # @@ WALK
    function Get-MemberName($ime) {
        $m = $ime.Member
        if ($m.GetType().Name -eq 'StringConstantExpressionAst') { return ([string]$m.Value).ToLowerInvariant() }
        return ([string]$m.Extent.Text).ToLowerInvariant()
    }
    function Test-DownloadAst($node) {
        if ($node.GetType().Name -eq 'CommandAst' -and $script:Downloaders -contains (Get-Base ([string]$node.GetCommandName()))) { return $true }
        $hits = $node.FindAll({ param($x) $x.GetType().Name -eq 'CommandAst' -or $x.GetType().Name -eq 'InvokeMemberExpressionAst' }, $true)
        foreach ($h in $hits) {
            if ($h.GetType().Name -eq 'CommandAst') {
                if ($script:Downloaders -contains (Get-Base ([string]$h.GetCommandName()))) { return $true }
            } elseif (@('downloadstring', 'downloadfile', 'downloaddata', 'openread') -contains (Get-MemberName $h)) { return $true }
        }
        return $false
    }
    function Test-StdinInterp($el) {
        if ($el.GetType().Name -ne 'CommandAst') { return $false }
        $b = Get-Base ([string]$el.GetCommandName())
        if ($b -eq 'invoke-expression') { return $true }
        $t = Get-Texts (Get-Words $el)
        if ($b -eq 'powershell' -or $b -eq 'pwsh') {
            for ($i = 0; $i -lt $t.Count; $i++) {
                $w = $t[$i]
                if ($w -eq '-') { return $true }
                if (-not ($w.StartsWith('-') -or $w.StartsWith('/'))) { return $false }
                if ($w -match '^[-/](c|co|com|comm|comma|comman|command|f|fi|fil|file)$') { return ($i + 1 -lt $t.Count -and $t[$i + 1] -eq '-') }
            }
            return $true
        }
        if ($b -eq 'cmd') { return (@($t | Where-Object { $_ -match '^/[ck]' }).Count -eq 0) }
        if ($script:Interpreters -contains $b -or $b -match '^python[0-9.]*$') {
            foreach ($w in $t) {
                if ($w -eq '-' -or $w -eq '-s') { return $true }
                if ($w -eq '-c' -or $w -eq '-m' -or $w -eq '-e' -or $w -eq '--eval') { return $false }
                if (-not $w.StartsWith('-')) { return $false }
            }
            return $true
        }
        return $false
    }
    function Test-RunsFile($c, [string]$leaf) {
        $name = [string]$c.GetCommandName()
        if ($name -ne '' -and (Get-Leaf $name).ToLowerInvariant() -eq $leaf) { return $true }
        $b = Get-Base $name
        $w = Get-Words $c
        if ($b -eq 'start-process' -or $b -eq 'invoke-item') {
            $pa = Split-Args $script:Specs[$b] $w
            foreach ($it in (Get-Values $pa @('filepath', 'path', 'literalpath'))) { if ((Get-Leaf $it.Text).ToLowerInvariant() -eq $leaf) { return $true } }
            return $false
        }
        $t = Get-Texts $w
        if ($b -eq 'msiexec') { foreach ($x in $t) { if ((Get-Leaf $x) -eq $leaf) { return $true } }; return $false }
        if ($b -eq 'powershell' -or $b -eq 'pwsh') {
            for ($i = 0; $i -lt $t.Count - 1; $i++) { if ($t[$i] -match '^[-/](f|fi|fil|file)$' -and (Get-Leaf $t[$i + 1]) -eq $leaf) { return $true } }
            return $false
        }
        if ($b -eq 'cmd') {
            for ($i = 0; $i -lt $t.Count - 1; $i++) { if ($t[$i] -match '^/[ck]$') { $first = ($t[$i + 1] -split ' ')[0]; return ((Get-Leaf $first) -eq $leaf) } }
            return $false
        }
        if ($script:Interpreters -contains $b -or $b -match '^python[0-9.]*$') {
            foreach ($x in $t) { if (-not $x.StartsWith('-')) { return ((Get-Leaf $x) -eq $leaf) } }
        }
        return $false
    }
    function Test-Command($c, [int]$level, [bool]$cd) {
        $name = [string]$c.GetCommandName()
        if ($name -eq '') { return }
        $b = Get-Base $name
        $w = Get-Words $c
        $t = Get-Texts $w

        # D3 elevation
        if (@('runas', 'sudo', 'gsudo') -contains $b) { Add-Finding 'deny' 'D3' ''; return }
        if ($b -eq 'start-process') {
            foreach ($x in $t) { if ($x -eq 'runas') { Add-Finding 'deny' 'D3' ''; return } }
        }
        # D1 / D2: running text as code
        if ($b -eq 'invoke-expression') {
            $dl = $false
            for ($i = 1; $i -lt $c.CommandElements.Count; $i++) { if (Test-DownloadAst $c.CommandElements[$i]) { $dl = $true } }
            if ($dl) { Add-Finding 'deny' 'D1' '' } else { Add-Finding 'deny' 'D2' '' }
            return
        }
        if ($b -eq 'powershell' -or $b -eq 'pwsh') {
            $body = New-Object System.Collections.Generic.List[string]
            $inBody = $false
            for ($i = 0; $i -lt $w.Count; $i++) {
                $x = $w[$i]
                if ($inBody) { $body.Add([string]$x.Text); continue }
                $tl = ([string]$x.Text).ToLowerInvariant()
                if ($x.IsParam -and $null -ne $x.Items) { $tl = '-' + $x.Name }
                if (Test-EncodedFlag $tl) { Add-Finding 'deny' 'D2' ''; return }
                if ($tl -match '^[-/](c|co|com|comm|comma|comman|command)$') {
                    $inBody = $true
                    if ($x.IsParam -and $null -ne $x.Items) { foreach ($it in $x.Items) { $body.Add([string]$it.Text) } }
                    continue
                }
                if ($tl -match '^[-/](f|fi|fil|file)$') { break }
                if ($tl.StartsWith('-') -or $tl.StartsWith('/')) {
                    $fn = $tl.TrimStart('-', '/')
                    $takesValue = ($script:PsValueAliases -contains $fn)
                    if (-not $takesValue -and $fn.Length -ge 2) { foreach ($v in $script:PsValueFlags) { if ($v.StartsWith($fn)) { $takesValue = $true } } }
                    if ($takesValue -and $null -eq $x.Items) { $i++ }
                    continue
                }
                $inBody = $true
                $body.Add([string]$x.Text)
            }
            if ($body.Count -gt 0) {
                $bt = ($body -join ' ')
                if ($level -eq 0) { Invoke-Checks $bt 1 $cd }
                else {
                    if (Test-HasIex $bt) { Add-Finding 'deny' 'D2' '' }
                    if (Test-RunAsText $bt) { Add-Finding 'deny' 'D3' '' }
                }
            }
            return
        }
        if ($b -eq 'cmd') {
            $body = $null
            for ($i = 0; $i -lt $w.Count; $i++) {
                $tl = ([string]$w[$i].Text).ToLowerInvariant()
                if ($tl -eq '/c' -or $tl -eq '/k') {
                    $parts = @()
                    for ($j = $i + 1; $j -lt $w.Count; $j++) { $parts += [string]$w[$j].Text }
                    $body = ($parts -join ' ')
                    break
                }
            }
            if ($null -ne $body) {
                if ($level -eq 0) { Test-CmdBody $body $cd }
                else {
                    if (Test-HasIex $body) { Add-Finding 'deny' 'D2' '' }
                    if ($body -match '(^|[^a-z0-9_.-])runas([^a-z0-9_]|$)') { Add-Finding 'deny' 'D3' '' }
                }
            }
            return
        }

        # A1 / A2 deletes, moves, copies and writers
        if ($b -eq 'remove-item') {
            $pa = Split-Args $script:Specs[$b] $w
            $targets = Get-Values $pa @('path', 'literalpath')
            if ($pa.Named.ContainsKey('recurse')) {
                $bad = $null
                if ($targets.Count -eq 0) { $bad = '(items from the pipeline)' }
                foreach ($x in $targets) { if ($x.Unknown -or (Test-Unreadable $x.Text) -or -not (Test-Scratch $x.Text)) { $bad = $x.Text; break } }
                if ($null -ne $bad) { Add-Finding 'ask' 'A1' $bad }
            }
            foreach ($x in $targets) { Add-Original 'E' $x.Text '' $x.Unknown $cd }
            return
        }
        if ($b -eq 'move-item' -or $b -eq 'copy-item') {
            $pa = Split-Args $script:Specs[$b] $w
            $src = Get-Values $pa @('path', 'literalpath')
            $dst = Get-Values $pa @('destination')
            if ($b -eq 'move-item') { foreach ($x in $src) { Add-Original 'E' $x.Text '' $x.Unknown $cd } }
            if ($dst.Count -gt 0) { Test-CopyDest $src $dst[0] $cd }
            return
        }
        if ($b -eq 'rename-item') {
            $pa = Split-Args $script:Specs[$b] $w
            foreach ($x in (Get-Values $pa @('path', 'literalpath'))) { Add-Original 'E' $x.Text '' $x.Unknown $cd }
            return
        }
        if (@('set-content', 'add-content', 'clear-content', 'export-csv', 'out-file', 'tee-object') -contains $b) {
            $pa = Split-Args $script:Specs[$b] $w
            foreach ($x in (Get-Values $pa @('path', 'literalpath', 'filepath'))) { Add-Original 'F' $x.Text '' $x.Unknown $cd }
            return
        }
        if ($b -eq 'robocopy') {
            $plain = @($t | Where-Object { -not $_.StartsWith('/') })
            if ((@($t | Where-Object { $_ -eq '/mir' -or $_ -eq '/purge' }).Count -gt 0)) {
                $d = '(robocopy destination)'
                if ($plain.Count -ge 2) { $d = $plain[1] }
                if ($plain.Count -lt 2 -or (Test-Unreadable $d) -or -not (Test-Scratch $d)) { Add-Finding 'ask' 'A1' $d }
            }
            if ($plain.Count -ge 2) { Add-Original 'N' $plain[1] '' (Test-Unreadable $plain[1]) $cd }
            return
        }
        if ($b -eq 'expand-archive') {
            $pa = Split-Args $script:Specs[$b] $w
            if ($pa.Named.ContainsKey('force')) {
                foreach ($x in (Get-Values $pa @('destinationpath'))) { Add-Original 'N' $x.Text '' $x.Unknown $cd }
            }
            return
        }
        if ($b -eq 'tar' -or $b -eq 'unzip') {
            $xd = Get-ExtractDest $b $t
            if ($xd -ne '') { Add-Original 'N' $xd '' (Test-Unreadable $xd) $cd }
            return
        }
        # A4 destructive git
        if ($b -eq 'git') {
            $g = Get-GitHit $t
            if ($g -ne '') { Add-Finding 'ask' 'A4' $g }
            return
        }
        # A3 installs
        $shown = Get-Leaf $name
        if ($shown.ToLowerInvariant().EndsWith('.exe')) { $shown = $shown.Substring(0, $shown.Length - 4) }
        $ih = Get-InstallHit $b $t $shown
        if ($ih -ne '') { Add-Finding 'ask' 'A3' $ih }
    }

    # @@ PARSE
    function Get-Ast([string]$text) {
        $tokens = $null; $errors = $null
        $ast = [System.Management.Automation.Language.Parser]::ParseInput($text, [ref]$tokens, [ref]$errors)
        if ($errors.Count -gt 0) {
            # Windows PowerShell 5.1 does not know the && and || chain operators of PowerShell 7: read them as ;
            $chars = $text.ToCharArray()
            $changed = $false
            foreach ($tk in $tokens) {
                if ([string]$tk.Kind -eq 'AndAnd' -or [string]$tk.Kind -eq 'OrOr') {
                    for ($k = $tk.Extent.StartOffset; $k -lt $tk.Extent.EndOffset; $k++) { $chars[$k] = ' ' }
                    $chars[$tk.Extent.StartOffset] = ';'
                    $changed = $true
                }
            }
            $fixed = New-Object string (, $chars)
            if (-not $changed -and ($text.Contains('&&') -or $text.Contains('||'))) { $fixed = $text.Replace('&&', '; ').Replace('||', '; '); $changed = $true }
            if ($changed) {
                $tokens2 = $null; $errors2 = $null
                $ast2 = [System.Management.Automation.Language.Parser]::ParseInput($fixed, [ref]$tokens2, [ref]$errors2)
                if ($errors2.Count -eq 0) { return $ast2 }
            }
            $script:Partial = $true
        }
        return $ast
    }
    function Invoke-Checks([string]$text, [int]$level, [bool]$inheritCd) {
        $ast = Get-Ast $text
        $cmds = @($ast.FindAll({ param($x) $x.GetType().Name -eq 'CommandAst' }, $true))
        $cdAt = New-Object System.Collections.Generic.List[int]
        foreach ($c in $cmds) {
            $bb = Get-Base ([string]$c.GetCommandName())
            if ($bb -eq 'set-location' -or $bb -eq 'push-location') { $cdAt.Add($c.Extent.StartOffset) }
        }
        $cdBefore = {
            param([int]$offset)
            if ($inheritCd) { return $true }
            foreach ($o in $cdAt) { if ($o -lt $offset) { return $true } }
            return $false
        }

        # D1: a download piped into something that runs what it reads
        foreach ($pl in @($ast.FindAll({ param($x) $x.GetType().Name -eq 'PipelineAst' }, $true))) {
            $els = $pl.PipelineElements
            for ($i = 0; $i -lt $els.Count - 1; $i++) {
                if (Test-DownloadAst $els[$i]) {
                    for ($j = $i + 1; $j -lt $els.Count; $j++) { if (Test-StdinInterp $els[$j]) { Add-Finding 'deny' 'D1' ''; break } }
                }
            }
        }
        # D2: [scriptblock]::Create(...); and files that a download in this command saved
        $downloads = New-Object System.Collections.Generic.List[object]
        foreach ($ime in @($ast.FindAll({ param($x) $x.GetType().Name -eq 'InvokeMemberExpressionAst' }, $true))) {
            $mn = Get-MemberName $ime
            if ($mn -eq 'create' -and $ime.Expression.Extent.Text -match 'scriptblock') { Add-Finding 'deny' 'D2' '' }
            if ($mn -eq 'downloadfile' -and $null -ne $ime.Arguments -and $ime.Arguments.Count -ge 2) {
                foreach ($it in (Get-ValueItems $ime.Arguments[1])) { $downloads.Add([pscustomobject]@{ Leaf = (Get-Leaf $it.Text).ToLowerInvariant(); End = $ime.Extent.EndOffset }) }
            }
        }
        foreach ($c in $cmds) {
            $bb = Get-Base ([string]$c.GetCommandName())
            if ($script:Downloaders -contains $bb) {
                $pa = Split-Args $script:Specs[$bb] (Get-Words $c)
                $names = @('outfile')
                if ($bb -eq 'start-bitstransfer') { $names = @('destination') }
                foreach ($it in (Get-Values $pa $names)) {
                    $lf = (Get-Leaf $it.Text).ToLowerInvariant()
                    if ($lf -ne '') { $downloads.Add([pscustomobject]@{ Leaf = $lf; End = $c.Extent.EndOffset }) }
                }
                foreach ($rd in $c.Redirections) {
                    if ($rd.GetType().Name -ne 'FileRedirectionAst') { continue }
                    if (@('Output', 'All') -notcontains [string]$rd.FromStream) { continue }
                    foreach ($it in (Get-ValueItems $rd.Location)) {
                        $lf = (Get-Leaf $it.Text).ToLowerInvariant()
                        if ($lf -ne '') { $downloads.Add([pscustomobject]@{ Leaf = $lf; End = $c.Extent.EndOffset }) }
                    }
                }
            }
        }
        foreach ($d in $downloads) {
            foreach ($c in $cmds) {
                if ($c.Extent.StartOffset -ge $d.End -and (Test-RunsFile $c $d.Leaf)) { Add-Finding 'deny' 'D1' ''; break }
            }
        }
        # A2: redirection targets (> and >>, never 2>&1)
        foreach ($r in @($ast.FindAll({ param($x) $x.GetType().Name -eq 'FileRedirectionAst' }, $true))) {
            foreach ($it in (Get-ValueItems $r.Location)) {
                if ($it.Text -eq '$null' -or $it.Text -eq '') { continue }
                Add-Original 'F' $it.Text '' $it.Unknown (& $cdBefore $r.Extent.StartOffset)
            }
        }
        # Everything else, command by command
        foreach ($c in $cmds) { Test-Command $c $level (& $cdBefore $c.Extent.StartOffset) }
    }

    # @@ READ_INPUT
    $stdin = [Console]::OpenStandardInput()
    $ms = New-Object System.IO.MemoryStream
    $stdin.CopyTo($ms)
    $bytes = $ms.ToArray()
    if ($bytes.Length -eq 0 -or $bytes.Length -gt 400000) { exit 0 }
    $raw = [System.Text.Encoding]::UTF8.GetString($bytes)
    if ($raw.Length -gt 0 -and [int]$raw[0] -eq 0xFEFF) { $raw = $raw.Substring(1) }
    $hookIn = $raw | ConvertFrom-Json
    if ($null -eq $hookIn -or [string]$hookIn.tool_name -ne 'PowerShell') { exit 0 }
    if ($null -eq $hookIn.tool_input) { exit 0 }
    $cmd = [string]$hookIn.tool_input.command
    if ([string]::IsNullOrEmpty($cmd) -or $cmd.Length -gt 50000) { exit 0 }
    $script:Cwd = [string]$hookIn.cwd

    try {
        $pp = Join-Path $PSScriptRoot 'protected-paths.txt'
        if (Test-Path -LiteralPath $pp) {
            foreach ($line in [System.IO.File]::ReadAllLines($pp)) {
                $f = (Get-Norm $line.Trim())
                if ($f -eq '' -or $f.StartsWith('#')) { continue }
                $f = ($f -replace '^\./', '') -replace '^/+', ''
                if (-not $f.EndsWith('/')) { $f = $f + '/' }
                $script:Frags.Add($f)
            }
        }
    } catch { }
    if ($script:Frags.Count -eq 0) { $script:Frags.Add('data/raw/'); $script:Frags.Add('inputs/') }

    Invoke-Checks $cmd 0 $false

    # @@ DECIDE
    $deny = $null; $ask = $null
    foreach ($f in $script:Findings) {
        if ($f.Kind -eq 'deny' -and $null -eq $deny) { $deny = $f }
        if ($f.Kind -eq 'ask' -and $null -eq $ask) { $ask = $f }
    }
    function Get-Shown([string]$d) {
        if ($d.Length -gt 120) { $d = $d.Substring(0, 117) + '...' }
        return $d
    }
    $messages = @{
        'D1' = 'daaf-lite blocked this: it downloads code and runs it straight away, which this kit never allows. Do not look for another way to run it. Tell the user what you wanted to install and why, and suggest the official installer or IT.'
        'D2' = 'daaf-lite blocked this: it runs hidden (encoded) code that nobody can review. Do not retry it another way. Write the command out in plain text, or save it as a script file, and explain it to the user.'
        'D3' = 'daaf-lite blocked this: it asks for administrator rights, which this kit never uses. Do not retry it another way. Tell the user what change you think is needed so they can make it or ask IT.'
        'A1' = 'daaf-lite: this deletes the folder {0} and everything in it, outside scripts/scratch/. There may be no undo. Choose Yes only if you asked for this; otherwise choose No and ask Claude why it wanted it gone.'
        'A2' = 'daaf-lite: this would change, move or delete {0}, which counts as an original (in data/raw/ or inputs/, or an existing workbook or document, even one a script made). Choose Yes only if you asked for this; otherwise choose No and ask Claude to write a new file under output/.'
        'A3' = 'daaf-lite: this installs, updates or removes software ({0}). That changes this computer and may need IT approval. Choose Yes only if you want this done now.'
        'A4' = 'daaf-lite: this git command can throw away work or history ({0}). Choose Yes only if you meant it; a safer route is to commit or copy the files first.'
        'PARTIAL' = 'daaf-lite: this command could not be fully read, and part of it looks like it downloads and runs code, runs hidden code or asks for administrator rights. Choose Yes only if you understand the command and asked for it.'
    }
    $decision = ''; $reason = ''
    if ($null -ne $deny) {
        if ($script:Partial) { $decision = 'ask'; $reason = $messages['PARTIAL'] }
        else { $decision = 'deny'; $reason = $messages[$deny.Id] }
    } elseif ($null -ne $ask) {
        $decision = 'ask'; $reason = $messages[$ask.Id].Replace('{0}', (Get-Shown $ask.Detail))
    }
    if ($env:DAAF_LITE_GUARD_DEBUG -eq '1') {
        $did = ''
        if ($null -ne $deny) { $did = $deny.Id } elseif ($null -ne $ask) { $did = $ask.Id }
        [Console]::Error.WriteLine("daaf-lite guard.ps1: decision=$decision id=$did partial=$($script:Partial)")
    }
    if ($decision -eq '') { exit 0 }

    # @@ OUTPUT (ASCII only: every other character is written as \uXXXX)
    $sb = New-Object System.Text.StringBuilder
    foreach ($ch in $reason.ToCharArray()) {
        $code = [int]$ch
        if ($ch -eq '"') { [void]$sb.Append('\"') }
        elseif ($ch -eq '\') { [void]$sb.Append('\\') }
        elseif ($code -lt 32 -or $code -gt 126) { [void]$sb.Append(('\u{0:x4}' -f $code)) }
        else { [void]$sb.Append($ch) }
    }
    $json = '{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"' + $decision + '","permissionDecisionReason":"' + $sb.ToString() + '"}}'
    [Console]::Out.Write($json)
    [Console]::Out.Flush()
    exit 0
} catch {
    if ($env:DAAF_LITE_GUARD_DEBUG -eq '1') {
        [Console]::Error.WriteLine('daaf-lite guard.ps1: error (failing open): ' + $_.Exception.Message + ' at line ' + $_.InvocationInfo.ScriptLineNumber)
    }
    exit 0
}
exit 0
