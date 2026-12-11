$ErrorActionPreference = 'Stop'
$utf8 = [Text.Encoding]::UTF8
$app = [IO.File]::ReadAllText("$PSScriptRoot\RiotSwitch.ps1", $utf8)
$setup = [IO.File]::ReadAllText("$PSScriptRoot\install.ps1", $utf8)
$v = [regex]::Match($app, "\`$version = '([^']+)'").Groups[1].Value
$head = @'
@echo off
title Riot Switch
set "RS_SELF=%~f0"
powershell -NoProfile -ExecutionPolicy Bypass -STA -Command "$f = [IO.File]::ReadAllText($env:RS_SELF, [Text.Encoding]::UTF8); $p = $f -split '(?m)^##(?:APP|SETUP)##\r?$'; & ([ScriptBlock]::Create($p[2])) -AppCode $p[1].Trim()"
exit /b
'@
$body = ($head.TrimEnd() + "`r`n##APP##`r`n" + $app.TrimEnd() + "`r`n##SETUP##`r`n" + $setup.TrimEnd() + "`r`n") -replace "(?<!`r)`n", "`r`n"
New-Item -ItemType Directory -Force "$PSScriptRoot\dist" | Out-Null
Get-ChildItem "$PSScriptRoot\dist" -File | Where-Object { $_.Name -match '^(RiotSwitch-.*\.zip|Installer Riot Switch .*\.cmd)$' } | Remove-Item
$out = "$PSScriptRoot\dist\Installer Riot Switch $v.cmd"
[IO.File]::WriteAllText($out, $body, (New-Object Text.UTF8Encoding $false))
$out
