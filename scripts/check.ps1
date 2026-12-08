<#
.SYNOPSIS
  Show where this machine differs from the repository. Changes nothing.
.EXAMPLE
  ./scripts/check.ps1
  ./scripts/check.ps1 -Only claude,codex -Diff
#>
param(
    [string[]]$Only,       # terminal, shell, editor, claude, codex, skills
    [switch]$Diff          # also show the changed lines
)
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'lib.ps1')
if ($Only) { $Only = @($Only | ForEach-Object { $_ -split ',' } | ForEach-Object { $_.Trim() } | Where-Object { $_ }) }

$bad = 0
foreach ($item in (Get-ManagedItems)) {
    if ($Only -and $Only -notcontains $item.Group) { continue }
    $s = Get-ItemState $item
    $mark = @{ same = 'same   '; differs = 'DIFFERS'; missing = 'MISSING' }[$s.State]
    Write-Host ("{0}  {1,-8} {2}" -f $mark, $s.Group, $s.Target)
    if ($s.State -ne 'same') {
        $bad++
        if ($Diff -and $s.State -eq 'differs') {
            Compare-Object ($s.Have -split "`n") ($s.Want -split "`n") |
                ForEach-Object { '           {0} {1}' -f ($(if ($_.SideIndicator -eq '=>') { '+ repo   ' } else { '- machine' })), $_.InputObject }
        }
    }
}
if ($bad) { Write-Host "`n$bad file(s) differ. Install the repo's version: ./scripts/install.ps1 (try -DryRun first)." }
else { Write-Host "`nThis machine matches the repository." }
exit ([int]($bad -gt 0))
