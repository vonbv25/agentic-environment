<#
.SYNOPSIS
  Put this repository's configuration in place. Every file it replaces is backed up first.
.DESCRIPTION
  Copies (does not link) each managed file to where its tool reads it. Codex's config.toml is merged: the
  repo's settings win, and the machine's own parts (notify, marketplaces, trusted projects) are kept.
  Never touches credentials, histories, sessions, Herdr-managed hook scripts or Codex's default.rules.
.EXAMPLE
  ./scripts/install.ps1 -DryRun            # show what would change
  ./scripts/install.ps1 -Only claude,codex # just the agent settings
  ./scripts/install.ps1                    # everything
#>
param(
    [switch]$DryRun,
    [string[]]$Only        # terminal, shell, editor, claude, codex, skills
)
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'lib.ps1')
if ($Only) { $Only = @($Only | ForEach-Object { $_ -split ',' } | ForEach-Object { $_.Trim() } | Where-Object { $_ }) }

$stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
$backupRoot = Join-Path $HomeDir ".agentic-environment-backups/$stamp"
$changed = 0

foreach ($item in (Get-ManagedItems)) {
    if ($Only -and $Only -notcontains $item.Group) { continue }
    $s = Get-ItemState $item
    if ($s.State -eq 'same') { Write-Host ("same      {0}" -f $s.Target); continue }
    $verb = if ($s.State -eq 'missing') { 'create' } else { 'update' }
    $changed++
    if ($DryRun) { Write-Host ("would {0} {1}" -f $verb, $s.Target); continue }
    if ($s.State -eq 'differs') {
        $rel = $s.Target.Substring([Math]::Min($HomeDir.Length, $s.Target.Length)).TrimStart('\', '/')
        if (-not $s.Target.StartsWith($HomeDir)) { $rel = $s.Target -replace '[:\\/]+', '_' }
        $bak = Join-Path $backupRoot $rel
        New-Item -ItemType Directory -Force -Path (Split-Path -Parent $bak) | Out-Null
        Copy-Item -LiteralPath $s.Target -Destination $bak
    }
    New-Item -ItemType Directory -Force -Path (Split-Path -Parent $s.Target) | Out-Null
    $text = $s.Want
    if ($s.Target -match '\.ps1$') { $text = $text -replace "`n", "`r`n" }     # PowerShell files keep CRLF
    [System.IO.File]::WriteAllText($s.Target, $text, [System.Text.UTF8Encoding]::new($false))
    Write-Host ("{0,-9} {1}" -f "${verb}d", $s.Target)
}

if ($DryRun) { Write-Host "`nDry run: $changed file(s) would change. Nothing was written." }
elseif ($changed) { Write-Host "`n$changed file(s) changed. Backups: $backupRoot" }
else { Write-Host "`nNothing to do: this machine already matches the repository." }
