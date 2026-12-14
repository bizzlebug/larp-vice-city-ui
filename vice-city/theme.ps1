# Keep vice-city next to launcher.cmd. Close the launcher before installing or restoring.
param([switch]$Restore, [switch]$Trainer, [switch]$NoShortcut, [string]$ShortcutDirectory)
$ErrorActionPreference = 'Stop'
$bin = Join-Path (Split-Path $PSScriptRoot) 'bin'
$file = Join-Path $bin 'launcher2.ps1'
$backup = "$file.vice-original"
$stock = '232926F35738317830AB36B0E3FB1CA8060C4D22FFE37FFCBA76F687DACFC640'
$current = (Get-FileHash -LiteralPath $file).Hash
$helpers = 'vice-city.ico','vice-launch.ps1','larp-vice.exe','save-manager.ps1','save-manager-ui.ps1'
$marker = "$backup.trainer"
$pluginDir = Join-Path $bin 'vice-menu-input'
if (($Restore -and (Test-Path -LiteralPath $marker)) -or ($Trainer -and !$Restore)) {
    $helpers += 'trainer-ui.ps1','trainer-launch.ps1','larp-trainer-menu.exe'
    $helpers += @('ViceMenu.asi','ViceHook.dll','LICENSE','LICENSE-nativedb','MinHook-LICENSE.txt','Kerosene-LICENSE.txt','NOTICE.md','vehicle-list.md') | ForEach-Object { "vice-menu-input\$_" }
}
function Set-ViceShortcut([string]$Name,[string]$ScriptFile) {
    if ($NoShortcut) { return }
    try {
        $dir = $ShortcutDirectory
        if (!$dir) { $dir = [Environment]::GetFolderPath('DesktopDirectory') }
        if (!$dir -or !(Test-Path -LiteralPath $dir -PathType Container)) { throw 'Shortcut folder unavailable' }
        $shell = New-Object -ComObject WScript.Shell
        $target = Join-Path $env:WINDIR 'System32\WindowsPowerShell\v1.0\powershell.exe'
        $parameters = '-NoProfile -ExecutionPolicy Bypass -STA -File "' + (Join-Path $bin $ScriptFile) + '"'
        $icon = Join-Path $bin 'vice-city.ico'
        $homeDir = Split-Path $bin
        $label = "$Name (Vice City UI 1.5.6)"
        $available = $null
        foreach ($i in 1..50) {
            $suffix = if ($i -eq 1) { '' } else { " ($i)" }
            $path = Join-Path $dir "$Name$suffix.lnk"
            if (!(Test-Path -LiteralPath $path)) {
                if (!$available) { $available = $path }
                continue
            }
            $lnk = $shell.CreateShortcut($path)
            if ($lnk.Description -eq $label -and $lnk.TargetPath -eq $target -and $lnk.Arguments -ceq $parameters -and
                $lnk.WorkingDirectory -eq $homeDir -and ($lnk.IconLocation -replace ',\s*0$','') -eq $icon) {
                if ($Restore) { Remove-Item -LiteralPath $path }
                return
            }
        }
        if ($Restore) { return }
        if (!$available) { throw 'No free shortcut name' }
        $lnk = $shell.CreateShortcut($available)
        $lnk.TargetPath = $target
        $lnk.Arguments = $parameters
        $lnk.IconLocation = "$icon,0"
        $lnk.Description = $label
        $lnk.WorkingDirectory = $homeDir
        $lnk.Save()
        Write-Output "Created $available"
    } catch { Write-Warning "Shortcut $Name could not be updated. Use the launcher command file. $_" }
}
function Update-ViceShortcuts {
    Set-ViceShortcut 'LARP Vice City M3' 'launcher2.ps1'
    if ($helpers -contains 'trainer-ui.ps1') { Set-ViceShortcut 'LARP Vice City M3 Trainer' 'trainer-ui.ps1' }
}
if ($Restore) {
    if ((Get-FileHash -LiteralPath $backup).Hash -ne $stock -or $current -ne (Get-Content -LiteralPath "$backup.hash" -Raw).Trim()) {
        throw 'Launcher changed. Restore the matching version manually.'
    }
    $previous = "$file.$([guid]::NewGuid()).tmp"
    [IO.File]::Replace($backup, $file, $previous)
    Remove-Item -LiteralPath $previous
    Remove-Item -LiteralPath "$backup.hash"
    foreach ($name in $helpers) {
        $path = Join-Path $bin $name
        $source = Join-Path $PSScriptRoot $name
        if ((Test-Path -LiteralPath $path) -and (Test-Path -LiteralPath $source) -and (Get-FileHash -LiteralPath $path).Hash -eq (Get-FileHash -LiteralPath $source).Hash) {
            Remove-Item -LiteralPath $path
        }
    }
    if (Test-Path -LiteralPath $marker) {
        Remove-Item -LiteralPath $marker
        if ((Test-Path -LiteralPath $pluginDir) -and !(Get-ChildItem -LiteralPath $pluginDir -Force)) {
            Remove-Item -LiteralPath $pluginDir
        }
    }
    Update-ViceShortcuts
    Write-Output 'Original launcher restored.'
    return
}
# Verify both the options table and launcher in the official Windows release.
if ((Get-FileHash -LiteralPath (Join-Path $bin 'launcher-options.json')).Hash -ne '81104ED4E0DDB9AFEF59BDC450F79EE347F91FD2DC9951E6251A86BB0D27AB17') {
    throw 'Install the original AMD 4.7.3 Windows package first.'
}
if ($current -ne $stock) { throw 'Requires the unmodified Windows AMD 4.7.3 launcher.' }
if ((Test-Path -LiteralPath $backup) -and (Get-FileHash -LiteralPath $backup).Hash -ne $stock) { throw 'Unexpected backup file.' }
$content = [IO.File]::ReadAllText((Join-Path $PSScriptRoot 'launcher2.ps1'))
foreach ($asset in 'vice-logo.png','vice-sunset.png') {
    if (!(Test-Path -LiteralPath (Join-Path $PSScriptRoot $asset))) { throw "Missing $asset" }
}
$temp = "$file.$([guid]::NewGuid()).tmp"
if (Test-Path -LiteralPath $marker) { throw 'Existing trainer marker. Restore the previous installation first.' }
if ($Trainer -and (Test-Path -LiteralPath $pluginDir)) { throw 'Existing vice-menu-input directory. Use a fresh installation.' }
$added = @()
try {
    if ($Trainer) {
        [void](New-Item -ItemType Directory -Path $pluginDir)
        [void](New-Item -ItemType File -Path $marker)
        $added += $marker
    }
    foreach ($name in $helpers) {
        $source = Join-Path $PSScriptRoot $name
        $path = Join-Path $bin $name
        if (!(Test-Path -LiteralPath $source -PathType Leaf)) { throw "Missing $name. Use the full release ZIP or build the companion from source." }
        if (Test-Path -LiteralPath $path) { throw "Existing $name in bin. Restore your previous version first." }
        [IO.File]::Copy($source, $path, $false)
        $added += $path
    }
    [IO.File]::WriteAllText($temp, $content, [Text.UTF8Encoding]::new($true))
    Set-Content -LiteralPath "$backup.hash" (Get-FileHash -LiteralPath $temp).Hash -Encoding ASCII
    [IO.File]::Replace($temp, $file, $backup)
} catch {
    foreach ($path in $added) { Remove-Item -LiteralPath $path }
    if ($Trainer -and (Test-Path -LiteralPath $pluginDir) -and !(Get-ChildItem -LiteralPath $pluginDir -Force)) {
        Remove-Item -LiteralPath $pluginDir
    }
    throw
} finally {
    if (Test-Path -LiteralPath $temp) { Remove-Item -LiteralPath $temp }
}
Update-ViceShortcuts
Write-Output 'Vice City theme installed. Open launcher.cmd.'

