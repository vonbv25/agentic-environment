# Initialize Starship
Invoke-Expression (&starship init powershell)

# Enable inline suggestions
Set-PSReadLineOption -PredictionSource History
Set-PSReadLineOption -PredictionViewStyle InlineView

# Accept suggestions with Ctrl+F
Set-PSReadLineKeyHandler -Chord Ctrl+f -Function AcceptSuggestion

function gs { git status }
function ga { git add . }
function gc { git commit -m @args }
function gp { git push }
function gl { git pull }
function gd { git diff }
function gb { git branch }
function gco { git checkout @args }
function gmain { git switch main }
function .. { Set-Location .. }
# Constellary CLI from any folder (inside a project folder it picks that project)
function constellary { uv run --project "C:\Users\vonbv\Projects\constellary" constellary @args }
function factory { uv run --project "C:\Users\vonbv\Projects\constellary" factory @args }
