param([string]$Notes = '')
$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot
$out = & "$PSScriptRoot\build.ps1"
$v = [regex]::Match([IO.File]::ReadAllText("$PSScriptRoot\RiotSwitch.ps1"), "\`$version = '([^']+)'").Groups[1].Value
if (git status --porcelain) { git add -A; git commit -m "Riot Switch $v" }
git push origin HEAD
gh release create "v$v" "$out" --repo Rub19/riot-switch --title "Riot Switch $v" --notes $(if ($Notes) { $Notes } else { "Télécharge **Installer.Riot.Switch.$v.cmd** et double-clique dessus. Tes comptes sont gardés." })
"Publié : v$v"
