# Shared by install.ps1 and check.ps1: what this repository manages, and the content each file should have.

$Repo = Split-Path -Parent $PSScriptRoot
if ($env:AGENTIC_ENV_HOME) {
    # Practice or test run: treat this folder as the home folder (Documents and AppData\Local inside it).
    $HomeDir = $env:AGENTIC_ENV_HOME
    $Docs = Join-Path $HomeDir 'Documents'
    $LocalApp = Join-Path $HomeDir 'AppData/Local'
    $RoamingApp = Join-Path $HomeDir 'AppData/Roaming'
} else {
    $HomeDir = [Environment]::GetFolderPath('UserProfile')
    $Docs = [Environment]::GetFolderPath('MyDocuments')
    $LocalApp = [Environment]::GetFolderPath('LocalApplicationData')
    $RoamingApp = [Environment]::GetFolderPath('ApplicationData')
}

function Read-Text([string]$Path) {
    if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) { return $null }
    return ([System.IO.File]::ReadAllText($Path)) -replace "`r`n", "`n"
}

function Join-Text([string[]]$Parts) {
    return (($Parts | ForEach-Object { $_.TrimEnd("`n") }) -join "`n`n") + "`n"
}

# --- Codex config.toml: shared settings from the repo, machine-specific parts kept from the live file ------
function Split-Toml([string]$Text) {
    $pre = [System.Collections.Generic.List[string]]::new()
    $tables = [ordered]@{}
    $current = $null
    foreach ($line in ($Text -split "`n")) {
        if ($line -match '^\s*\[') {
            $current = $line.Trim()
            $tables[$current] = [System.Collections.Generic.List[string]]::new()
        } elseif ($null -eq $current) {
            $pre.Add($line)
        } else {
            $tables[$current].Add($line)
        }
    }
    return @{ Pre = $pre; Tables = $tables }
}

function Get-TomlKey([string]$Line) {
    if ($Line -match '^\s*([A-Za-z0-9_."-]+)\s*=') { return $Matches[1] }
    return $null
}

function Merge-CodexConfig([string]$Base, [string]$Live) {
    # Top-level keys and tables in the repo win; every other key and table in the live file is kept
    # (notify, [marketplaces.*], [projects.*]). Values must be single-line, as Codex writes them.
    $b = Split-Toml $Base
    $l = if ($Live) { Split-Toml $Live } else { @{ Pre = @(); Tables = [ordered]@{} } }
    $baseKeys = @($b.Pre | ForEach-Object { Get-TomlKey $_ } | Where-Object { $_ })
    $pre = @($b.Pre | Where-Object { $_.Trim() -ne '' -and -not $_.TrimStart().StartsWith('#') })
    $pre += @($l.Pre | Where-Object { ($k = Get-TomlKey $_) -and ($baseKeys -notcontains $k) })
    $blocks = @(($pre -join "`n"))
    foreach ($name in $b.Tables.Keys) {
        $body = @($b.Tables[$name] | Where-Object { $_.Trim() -ne '' })
        $blocks += (@($name) + $body) -join "`n"
    }
    foreach ($name in $l.Tables.Keys) {
        if ($b.Tables.Contains($name)) { continue }
        $body = @($l.Tables[$name] | Where-Object { $_.Trim() -ne '' })
        $blocks += (@($name) + $body) -join "`n"
    }
    return ($blocks -join "`n`n") + "`n"
}

# --- the managed files ---------------------------------------------------------------------------------
# Each item: Group, Target, and how to build what the target should contain: Kind 'copy' (Sources[0]),
# 'join' (all Sources, one after another) or 'codex-config' (Sources[0] merged into the live target).
# Plain data, not script blocks: closures cannot see this file's functions when the scripts are run
# with & from an open PowerShell, which made every repo version come back empty.
function Get-ManagedItems {
    $items = [System.Collections.Generic.List[object]]::new()
    function Add([string]$Group, [string]$Target, [object[]]$Content) {
        $items.Add([pscustomobject]@{ Group = $Group; Target = $Target; Kind = $Content[0]; Sources = @($Content[1..($Content.Count - 1)]) })
    }
    function FromRepo([string]$Rel) { return @('copy', (Join-Path $Repo $Rel)) }

    Add 'terminal' (Join-Path $HomeDir '.wezterm.lua') (FromRepo 'config/wezterm/wezterm.lua')
    Add 'shell'    (Join-Path $HomeDir '.config/starship.toml') (FromRepo 'config/starship/starship.toml')
    Add 'shell'    (Join-Path $Docs 'PowerShell/Microsoft.PowerShell_profile.ps1') (FromRepo 'config/powershell/profile.ps1')
    Add 'terminal' (Join-Path $RoamingApp 'herdr/config.toml') (FromRepo 'config/herdr/config.toml')
    Add 'editor'   (Join-Path $LocalApp 'nvim/init.lua') (FromRepo 'config/nvim/init.lua')
    Add 'editor'   (Join-Path $LocalApp 'nvim/lazy-lock.json') (FromRepo 'config/nvim/lazy-lock.json')

    $claude = Join-Path $HomeDir '.claude'
    Add 'claude' (Join-Path $claude 'AGENTS.md') (FromRepo 'agents/AGENTS.md')
    Add 'claude' (Join-Path $claude 'CLAUDE.md') (FromRepo 'agents/claude/CLAUDE.md')
    Add 'claude' (Join-Path $claude 'RTK.md') (FromRepo 'agents/claude/RTK.md')
    Add 'claude' (Join-Path $claude 'settings.json') (FromRepo 'agents/claude/settings.json')

    $codex = Join-Path $HomeDir '.codex'
    $shared = Join-Path $Repo 'agents/AGENTS.md'
    $codexRtk = Join-Path $Repo 'agents/codex/RTK.md'
    Add 'codex' (Join-Path $codex 'AGENTS.md') @('join', $shared, $codexRtk)
    Add 'codex' (Join-Path $codex 'RTK.md') (FromRepo 'agents/codex/RTK.md')
    Add 'codex' (Join-Path $codex 'hooks.json') (FromRepo 'agents/codex/hooks.json')
    $codexCfg = Join-Path $codex 'config.toml'
    $codexBase = Join-Path $Repo 'agents/codex/config.base.toml'
    Add 'codex' $codexCfg @('codex-config', $codexBase)

    $skillsDir = Join-Path $Repo 'skills'
    foreach ($skill in (Get-ChildItem -LiteralPath $skillsDir -Directory -ErrorAction SilentlyContinue)) {
        foreach ($file in (Get-ChildItem -LiteralPath $skill.FullName -File -Recurse)) {
            if ($file.FullName.Substring($skill.FullName.Length) -match '^[\\/]evals[\\/]') { continue }   # tests stay in the repo
            $rel = $file.FullName.Substring($skillsDir.Length).TrimStart('\', '/')
            $src = $file.FullName
            foreach ($root in @((Join-Path $claude 'skills'), (Join-Path $codex 'skills'))) {
                Add 'skills' (Join-Path $root $rel) @('copy', $src)
            }
        }
    }
    return $items
}

function Get-WantedContent($Item) {
    $missing = @($Item.Sources | Where-Object { -not (Test-Path -LiteralPath $_ -PathType Leaf) })
    if ($missing) { throw "Repository file missing: $($missing -join ', ')" }
    $text = switch ($Item.Kind) {
        'copy'         { Read-Text $Item.Sources[0] }
        'join'         { Join-Text @($Item.Sources | ForEach-Object { Read-Text $_ }) }
        'codex-config' { Merge-CodexConfig (Read-Text $Item.Sources[0]) (Read-Text $Item.Target) }
        default        { throw "Unknown kind '$($Item.Kind)' for $($Item.Target)" }
    }
    if ([string]::IsNullOrWhiteSpace($text)) { throw "Refusing to use empty content for $($Item.Target)" }
    return $text
}

function Get-ItemState($Item) {
    $want = Get-WantedContent $Item
    $have = Read-Text $Item.Target
    $norm = { param($t) (([string]$t) -split "`n" | Where-Object { $_.Trim() -ne "" }) -join "`n" }
    $state = if ($null -eq $have) { 'missing' } elseif ((& $norm $have) -eq (& $norm $want)) { 'same' } else { 'differs' }
    return [pscustomobject]@{ Group = $Item.Group; Target = $Item.Target; State = $state; Want = $want; Have = $have }
}
