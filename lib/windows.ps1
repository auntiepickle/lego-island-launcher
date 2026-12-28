# LEGO Island on Windows 10 and 11. Works in Windows PowerShell 5.1, needs no
# administrator rights, and writes only inside this folder, plus a desktop
# shortcut if you ask for one. Started by play.cmd and install.cmd.
param([string]$Do = 'play')
$ErrorActionPreference = 'Stop'
$Here  = Split-Path -Parent $PSScriptRoot
$Data  = Join-Path $Here 'data'
$Cd    = Join-Path $Data 'cd'             # Linux uses the same copy
$Ini   = Join-Path $Data 'isle.ini'
$Saves = Join-Path $Here 'saves'
$Exe   = Join-Path $Here 'bin\windows-x64\isle.exe'
$DllSha = '14645225BBE81212E9BC1919CD8A692B81B8622ABB6561280D99B0FC4151CE17'     # English 1.1

function Find-Image {
    foreach ($d in (Join-Path $Here 'disc'), $Here) {
        if (Test-Path -LiteralPath $d) {
            $f = Get-ChildItem -LiteralPath $d -File | Where-Object { $_.Extension -in '.iso', '.img', '.bin', '.zip' -and $_.Length -gt 100MB } | Select-Object -First 1
            if ($f) { return $f.FullName }
        }
    }
}
function Test-Ready { (Test-Path -LiteralPath (Join-Path $Cd '.ok')) -and (Test-Path -LiteralPath (Join-Path $Cd 'DATA\disk\LEGO\data\WORLD.WDB')) }
function Test-PC {
    $bad = @()
    if (-not [Environment]::Is64BitOperatingSystem) { $bad += 'This needs 64-bit Windows.' }
    foreach ($f in 'msvcp140.dll', 'vcruntime140.dll', 'vcruntime140_1.dll') {
        if (-not (Test-Path -LiteralPath "$env:SystemRoot\System32\$f")) { $bad += 'The Microsoft Visual C++ runtime is missing. Get it from Microsoft: https://aka.ms/vs/17/release/vc_redist.x64.exe'; break }
    }
    if (-not (Test-Ready)) {
        if (-not (Find-Image)) { $bad += "Put your LEGO Island disc image (.iso, .img, .bin or .zip) in: $(Join-Path $Here 'disc')" }
        if (-not $Here.StartsWith('\\')) {
            $drive = New-Object IO.DriveInfo ([IO.Path]::GetPathRoot($Here))
            if ($drive.AvailableFreeSpace -lt 1300MB) { $bad += 'Needs 1.3 GB free on this drive.' }
        }
    }
    return ,$bad
}
function Invoke-Setup {
    if (Test-Ready) { return }
    $bad = Test-PC
    if ($bad.Count) { throw ($bad -join "`n") }
    $img = Find-Image; $new = "$Cd.new"
    foreach ($d in $new, $Cd) { if (Test-Path -LiteralPath $d) { Remove-Item -LiteralPath $d -Recurse -Force } }
    New-Item -ItemType Directory -Force $Data, $Saves | Out-Null
    Write-Host "* Copying the game from the disc image: $(Split-Path -Leaf $img)"
    & (Join-Path $Here 'bin\cdfiles.exe') $img $new | Out-Null
    if ($LASTEXITCODE) { throw 'Could not read the disc image.' }
    $dll = Join-Path $new 'DATA\disk\LEGO1.DLL'
    if (-not (Test-Path -LiteralPath $dll)) { Remove-Item -LiteralPath $new -Recurse -Force; throw 'This is a CD image, but not the LEGO Island disc.' }
    if ((Get-FileHash -LiteralPath $dll -Algorithm SHA256).Hash -ne $DllSha) { Write-Host 'This is not the English version 1.1 that the game program was made for. It may not work.' -ForegroundColor Yellow }
    Set-Content -LiteralPath (Join-Path $new '.ok') -Value 'ok' -Encoding ASCII
    Move-Item -LiteralPath $new -Destination $Cd
    Write-Host '* Ready'
}

# Sets one line in the [isle] part of the settings file; the rest stays as it is.
$Utf8 = New-Object Text.UTF8Encoding $false
function Set-Ini([string]$Key, [string]$Value) {
    $line = "$Key = `"$Value`""; $here = $false; $done = $false; $out = New-Object Collections.Generic.List[string]
    foreach ($l in [IO.File]::ReadAllLines($Ini, $Utf8)) {
        if ($l.StartsWith('[')) { if ($here -and -not $done) { $out.Add($line); $done = $true }; $here = $l.StartsWith('[isle]') }
        if ($here -and ($l -replace '\s*=.*', '') -eq $Key) { if (-not $done) { $out.Add($line); $done = $true }; continue }
        $out.Add($l)
    }
    if (-not $done) { if (-not $here) { $out.Add('[isle]') }; $out.Add($line) }
    [IO.File]::WriteAllLines($Ini, $out, $Utf8)
}
# The folder may have moved since the last start, so its places are written again.
function Set-Places {
    New-Item -ItemType Directory -Force $Saves | Out-Null
    if (-not (Test-Path -LiteralPath $Ini)) { [IO.File]::WriteAllLines($Ini, [string[]]('[isle]', 'full screen = "true"', 'msaa = "4"'), $Utf8) }
    Set-Ini 'diskpath' ((Join-Path $Cd 'DATA\disk') -replace '\\', '/')
    Set-Ini 'cdpath' ($Cd -replace '\\', '/')
    Set-Ini 'savepath' ($Saves -replace '\\', '/')
}
function Test-GameRuns { [bool](Get-Process -Name 'isle' -ErrorAction SilentlyContinue) }
function Start-Game([string]$Full) {
    Invoke-Setup
    $bad = Test-PC
    if ($bad.Count) { throw ($bad -join "`n") }
    if (Test-GameRuns) { throw 'LEGO Island is already running.' }
    Set-Places
    if ($Full) { Set-Ini 'full screen' $Full }
    if ($Full -eq 'false') { Set-Ini 'horizontal resolution' '1280'; Set-Ini 'vertical resolution' '720' }
    $p = Start-Process -FilePath $Exe -ArgumentList '--ini', "`"$Ini`"" -WorkingDirectory (Split-Path $Exe) -PassThru
    $p.WaitForExit()
}

function Show-Check {
    $bad = Test-PC; $img = Find-Image
    Write-Host "Disc image: $(if ($img) { Split-Path -Leaf $img } else { 'none (only needed for setup)' })"
    Write-Host "Game: $(if (Test-Ready) { 'installed' } else { 'not installed yet' })"
    Write-Host "Saved players: $(@(Get-ChildItem -LiteralPath $Saves -Filter 'G*.GS' -File -ErrorAction SilentlyContinue).Count) in saves\"
    if ($bad.Count) { $bad | ForEach-Object { Write-Host "  $_" }; return 1 }
    Write-Host 'All good.'; return 0
}
function Invoke-Reset {
    if (Test-GameRuns) { throw 'Close the game first.' }
    if (Test-Path -LiteralPath $Data) { Remove-Item -LiteralPath $Data -Recurse -Force }
    Write-Host 'Removed the copied game and the settings. Your saves are still in saves\.'
}
# Updating works in a git clone, and only when nobody edited the scripts.
function Test-CanUpdate { (Get-Command git -ErrorAction SilentlyContinue) -and (Test-Path -LiteralPath (Join-Path $Here '.git')) }
function Invoke-Update {
    if (-not (Test-CanUpdate)) { throw 'This folder was not made with git clone. Download the newest version instead; your saves and disc folders can be copied over.' }
    & git -C $Here pull --ff-only | Out-Host
    if ($LASTEXITCODE) { throw 'Could not update. Nothing was changed.' }
    Write-Host 'Up to date.'
}
function Get-Shortcut { Join-Path ([Environment]::GetFolderPath('Desktop')) 'LEGO Island.lnk' }
function Add-Shortcut {
    $s = (New-Object -ComObject WScript.Shell).CreateShortcut((Get-Shortcut))
    $s.TargetPath = Join-Path $Here 'play.cmd'; $s.WorkingDirectory = $Here; $s.WindowStyle = 7; $s.IconLocation = "$Exe,0"
    $s.Save(); Write-Host 'Added LEGO Island to your desktop.'
}
function Get-MainMenu {
    if (Test-Ready) { ,@('Play LEGO Island', { Start-Game }); ,@('Play in a window', { Start-Game 'false' }); ,@('Play full screen', { Start-Game 'true' }) }
    else { ,@('Set up LEGO Island', { Invoke-Setup }) }
    if (Test-Path -LiteralPath (Get-Shortcut)) { ,@('Remove the desktop shortcut', { Remove-Item -LiteralPath (Get-Shortcut) }) }
    else { ,@('Add a desktop shortcut', { Add-Shortcut }) }
    if (Test-CanUpdate) { ,@('Get the newest version', { Invoke-Update }) }
    ,@('Check for problems', { Show-Check | Out-Null })
    if (Test-Path -LiteralPath $Data) { ,@('Reset (keeps your saves)', { if ((Read-Host 'Remove the copied game and the settings from this folder? Saves stay. [y/N]') -match '^[yY]') { Invoke-Reset } }) }
}
function Show-Menu {
    while ($true) {
        $m = @(Get-MainMenu)
        Write-Host "`n  LEGO Island`n  -----------"
        for ($i = 0; $i -lt $m.Count; $i++) { Write-Host "  $($i + 1)) $($m[$i][0])" }
        Write-Host "  q) Quit`n"
        $a = Read-Host '  Choose'
        if ($a -match '^[qQ]') { return }
        if ($a -match '^[1-9][0-9]?$' -and [int]$a -le $m.Count) { try { & $m[[int]$a - 1][1] } catch { Write-Host $_.Exception.Message -ForegroundColor Yellow } }
    }
}

try {
    switch ($Do.TrimStart('-').ToLower()) {
        'play'   { Start-Game }
        'setup'  { Invoke-Setup }
        'full'   { Start-Game 'true' }
        'window' { Start-Game 'false' }
        'check'  { exit (Show-Check) }
        'update' { Invoke-Update }
        'reset'  { Invoke-Reset }
        'menu'   { Show-Menu }
        default  { Write-Host "play.cmd [--setup | --full | --window | --check | --update | --reset]`ninstall.cmd   the menu"; exit 2 }
    }
} catch {
    Write-Host $_.Exception.Message -ForegroundColor Yellow
    if ($Do -ne 'menu' -and [Environment]::UserInteractive -and -not $env:LEGOISLAND_NOPAUSE) { Read-Host 'Press Enter to close' | Out-Null }
    exit 1
}
