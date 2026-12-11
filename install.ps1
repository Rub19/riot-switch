param([string]$AppCode, [switch]$Uninstall, [switch]$Quiet)
$ErrorActionPreference = 'Stop'
$dir = "$env:LOCALAPPDATA\Programs\RiotSwitch"
$menu = "$([Environment]::GetFolderPath('Programs'))\Riot Switch.lnk"
$startup = "$([Environment]::GetFolderPath('Startup'))\Riot Switch.lnk"
$reg = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\RiotSwitch'
if (-not $AppCode -and -not $Uninstall) { $AppCode = [IO.File]::ReadAllText("$PSScriptRoot\RiotSwitch.ps1", [Text.Encoding]::UTF8) }
$version = if ($AppCode -match "\`$version = '([^']+)'") { $Matches[1] } else { '?' }

$old = if (Test-Path "$dir\RiotSwitch.ps1") { if ((Get-Content "$dir\RiotSwitch.ps1" -Raw -Encoding UTF8) -match "\`$version = '([^']+)'") { $Matches[1] } else { 'ancienne' } }
$keepStartup = (-not $old) -or (Test-Path $startup)

Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" |
    Where-Object { $_.CommandLine -match 'riot-?switch\.ps1' -and $_.ProcessId -ne $PID } |
    ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
Start-Sleep -Milliseconds 800

Remove-Item $menu, $startup -ErrorAction SilentlyContinue
Remove-Item $dir -Recurse -Force -ErrorAction SilentlyContinue

if ($Uninstall) {
    Remove-Item $reg -Recurse -ErrorAction SilentlyContinue
    Write-Host 'Riot Switch est désinstallé.'
    Write-Host "Tes comptes sont gardés dans $env:APPDATA\RiotSwitch (supprime ce dossier pour tout effacer)."
    Start-Sleep 4
    return
}

if ($old) { Write-Host "Mise à jour de Riot Switch $old vers $version..." } else { Write-Host "Installation de Riot Switch $version..." }
New-Item -ItemType Directory -Force $dir | Out-Null
$bom = New-Object Text.UTF8Encoding $true
[IO.File]::WriteAllText("$dir\RiotSwitch.ps1", $AppCode, $bom)
[IO.File]::WriteAllText("$dir\uninstall.ps1", $MyInvocation.MyCommand.ScriptBlock.ToString(), $bom)
[IO.File]::WriteAllText("$dir\RiotSwitch.vbs", @"
Set a = WScript.Arguments: s = "": If a.Count > 0 Then s = " -Show"
CreateObject("WScript.Shell").Run "powershell -NoProfile -ExecutionPolicy Bypass -STA -WindowStyle Hidden -File ""$dir\RiotSwitch.ps1""" & s, 0, False
"@, [Text.Encoding]::Unicode)
& powershell -NoProfile -ExecutionPolicy Bypass -STA -File "$dir\RiotSwitch.ps1" -ExportIcon "$dir\RiotSwitch.ico"

$sh = New-Object -ComObject WScript.Shell
foreach ($l in @($menu) + $(if ($keepStartup) { $startup })) {
    $s = $sh.CreateShortcut($l)
    $s.TargetPath = "$env:WINDIR\System32\wscript.exe"
    $s.Arguments = "`"$dir\RiotSwitch.vbs`"" + $(if ($l -eq $menu) { ' show' } else { '' })
    $s.IconLocation = "$dir\RiotSwitch.ico,0"
    $s.Description = 'Basculer entre tes comptes Riot'
    $s.Save()
}

New-Item $reg -Force | Out-Null
$vals = @{
    DisplayName = 'Riot Switch'; DisplayVersion = $version; DisplayIcon = "$dir\RiotSwitch.ico"; InstallLocation = $dir
    UninstallString = "powershell -NoProfile -ExecutionPolicy Bypass -File `"$dir\uninstall.ps1`" -Uninstall"
}
foreach ($k in $vals.Keys) { Set-ItemProperty $reg $k $vals[$k] }
Set-ItemProperty $reg NoModify 1 -Type DWord; Set-ItemProperty $reg NoRepair 1 -Type DWord

Start-Process "$env:WINDIR\System32\wscript.exe" -ArgumentList "`"$dir\RiotSwitch.vbs`"$(if (-not $Quiet) { ' show' })"
$n = @(Get-ChildItem "$env:APPDATA\RiotSwitch" -Directory -ErrorAction SilentlyContinue | Where-Object { -not $_.Name.StartsWith('.') }).Count
Write-Host "C'est fait : Riot Switch $version est lancé (icône près de l'heure, Ctrl+Alt+R). Comptes gardés : $n."
Start-Sleep 4
