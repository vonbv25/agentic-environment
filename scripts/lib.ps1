# Shared by install.ps1 and check.ps1: what this repository manages, and the content each file should have.

$Repo = Split-Path -Parent $PSScriptRoot
$HomeDir = [Environment]::GetFolderPath('UserProfile')
$Docs = [Environment]::GetFolderPath('MyDocuments')
$LocalApp = [Environment]::GetFolderPath('LocalApplicationData')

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
# Each item: Group, Target, and Content (a script block returning what the target should contain).
function Get-ManagedItems {
    $items = [System.Collections.Generic.List[object]]::new()
    function Add([string]$Group, [string]$Target, [scriptblock]$Content) {
        $items.Add([pscustomobject]@{ Group = $Group; Target = $Target; Content = $Content })
    }
    function FromRepo([string]$Rel) { $p = Join-Path $Repo $Rel; return { Read-Text $p }.GetNewClosure() }

    Add 'terminal' (Join-Path $HomeDir '.wezterm.lua') (FromRepo 'config/wezterm/wezterm.lua')
    Add 'shell'    (Join-Path $HomeDir '.config/starship.toml') (FromRepo 'config/starship/starship.toml')
    Add 'shell'    (Join-Path $Docs 'PowerShell/Microsoft.PowerShell_profile.ps1') (FromRepo 'config/powershell/profile.ps1')
    Add 'editor'   (Join-Path $LocalApp 'nvim/init.lua') (FromRepo 'config/nvim/init.lua')

    $claude = Join-Path $HomeDir '.claude'
    Add 'claude' (Join-Path $claude 'AGENTS.md') (FromRepo 'agents/AGENTS.md')
    Add 'claude' (Join-Path $claude 'CLAUDE.md') (FromRepo 'agents/claude/CLAUDE.md')
    Add 'claude' (Join-Path $claude 'RTK.md') (FromRepo 'agents/claude/RTK.md')
    Add 'claude' (Join-Path $claude 'settings.json') (FromRepo 'agents/claude/settings.json')

    $codex = Join-Path $HomeDir '.codex'
    $shared = Join-Path $Repo 'agents/AGENTS.md'
    $codexRtk = Join-Path $Repo 'agents/codex/RTK.md'
    Add 'codex' (Join-Path $codex 'AGENTS.md') ({ Join-Text @((Read-Text $shared), (Read-Text $codexRtk)) }.GetNewClosure())
    Add 'codex' (Join-Path $codex 'RTK.md') (FromRepo 'agents/codex/RTK.md')
    Add 'codex' (Join-Path $codex 'hooks.json') (FromRepo 'agents/codex/hooks.json')
    $codexCfg = Join-Path $codex 'config.toml'
    $codexBase = Join-Path $Repo 'agents/codex/config.base.toml'
    Add 'codex' $codexCfg ({ Merge-CodexConfig (Read-Text $codexBase) (Read-Text $codexCfg) }.GetNewClosure())

    $skillsDir = Join-Path $Repo 'skills'
    foreach ($skill in (Get-ChildItem -LiteralPath $skillsDir -Directory -ErrorAction SilentlyContinue)) {
        foreach ($file in (Get-ChildItem -LiteralPath $skill.FullName -File -Recurse)) {
            $rel = $file.FullName.Substring($skillsDir.Length).TrimStart('\', '/')
            $src = $file.FullName
            foreach ($root in @((Join-Path $claude 'skills'), (Join-Path $codex 'skills'))) {
                Add 'skills' (Join-Path $root $rel) ({ Read-Text $src }.GetNewClosure())
            }
        }
    }
    return $items
}

function Get-ItemState($Item) {
    $want = & $Item.Content
    $have = Read-Text $Item.Target
    $norm = { param($t) (([string]$t) -split "`n" | Where-Object { $_.Trim() -ne "" }) -join "`n" }
    $state = if ($null -eq $have) { 'missing' } elseif ((& $norm $have) -eq (& $norm $want)) { 'same' } else { 'differs' }
    return [pscustomobject]@{ Group = $Item.Group; Target = $Item.Target; State = $state; Want = $want; Have = $have }
}
