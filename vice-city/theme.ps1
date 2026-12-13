# Keep vice-city next to launcher.cmd. Close the launcher before installing or restoring.
param([switch]$Restore)
$ErrorActionPreference = 'Stop'
$bin = Join-Path (Split-Path $PSScriptRoot) 'bin'
$file = Join-Path $bin 'launcher2.ps1'
$backup = "$file.vice-original"
$stock = '232926F35738317830AB36B0E3FB1CA8060C4D22FFE37FFCBA76F687DACFC640'
$current = (Get-FileHash $file).Hash
$helpers = 'vice-launch.ps1','larp-vice.exe','save-manager.ps1','save-manager-ui.ps1'
if ($Restore) {
    if ((Get-FileHash $backup).Hash -ne $stock -or $current -ne (Get-Content "$backup.hash" -Raw).Trim()) {
        throw 'Launcher changed. Restore the matching version manually.'
    }
    $previous = "$file.$([guid]::NewGuid()).tmp"
    [IO.File]::Replace($backup, $file, $previous)
    Remove-Item -LiteralPath $previous
    Remove-Item -LiteralPath "$backup.hash"
    foreach ($name in $helpers) {
        $path = Join-Path $bin $name
        $source = Join-Path $PSScriptRoot $name
        if ((Test-Path $path) -and (Test-Path $source) -and (Get-FileHash $path).Hash -eq (Get-FileHash $source).Hash) {
            Remove-Item -LiteralPath $path
        }
    }
    Write-Output 'Original launcher restored.'
    return
}
# The 4.7.3 controls editor depends on the matching Classic and Modern layouts.
if ((Get-FileHash -LiteralPath (Join-Path $bin 'launcher-options.json')).Hash -ne '81104ED4E0DDB9AFEF59BDC450F79EE347F91FD2DC9951E6251A86BB0D27AB17') {
    throw 'Install the original AMD 4.7.3 Windows package first.'
}
if ($current -ne $stock) { throw 'Requires the unmodified Windows AMD 4.7.3 launcher.' }
if ((Test-Path $backup) -and (Get-FileHash $backup).Hash -ne $stock) { throw 'Unexpected backup file.' }
$content = [IO.File]::ReadAllText((Join-Path $PSScriptRoot 'launcher2.ps1'))
foreach ($asset in 'vice-logo.png','vice-sunset.png') {
    if (!(Test-Path (Join-Path $PSScriptRoot $asset))) { throw "Missing $asset" }
}
$temp = "$file.$([guid]::NewGuid()).tmp"
$added = @()
try {
    foreach ($name in $helpers) {
        $source = Join-Path $PSScriptRoot $name
        $path = Join-Path $bin $name
        if (!(Test-Path -LiteralPath $source -PathType Leaf)) { throw "Missing $name. Build the companion and copy the full vice-city folder beside launcher.cmd." }
        if (Test-Path -LiteralPath $path) { throw "Existing $name in bin. Restore your previous version first." }
        [IO.File]::Copy($source, $path, $false)
        $added += $path
    }
    [IO.File]::WriteAllText($temp, $content, [Text.UTF8Encoding]::new($true))
    Set-Content "$backup.hash" (Get-FileHash $temp).Hash -Encoding ASCII
    [IO.File]::Replace($temp, $file, $backup)
} catch {
    foreach ($path in $added) { Remove-Item -LiteralPath $path }
    throw
} finally {
    if (Test-Path $temp) { Remove-Item -LiteralPath $temp }
}
Write-Output 'Vice City theme installed. Open launcher.cmd.'
