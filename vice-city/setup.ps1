# Windows PowerShell 5.1. Install.cmd supplies -Interactive.
[CmdletBinding()]
param(
    [string]$InstallRoot,
    [switch]$Interactive,
    [switch]$DetectOnly,
    [string[]]$SearchRoot,
    [switch]$NoShortcut,
    [string]$ShortcutDirectory
)
$ErrorActionPreference = 'Stop'
$package = $PSScriptRoot
$parent = Split-Path -Parent $package
$required = @(
    'shadow-fixes.ps1',
    'shadow-fixes\manifest.json',
    'shadow-fixes\002e93a6cc2aa355.compute.dxil',
    'shadow-fixes\0e64f14fae060d04.compute.dxil',
    'shadow-fixes\191ecaed66eea3b1.compute.dxil',
    'shadow-fixes\96ccb14ef981fd85.compute.dxil',
    'shadow-fixes\b8f3f7979d6bbc50.compute.dxil',
    'shadow-fixes\dbdbf36298727135.compute.dxil',
    'shadow-fixes\eae3498e6553afa8.compute.dxil',
    'Install.cmd','setup.ps1','theme.ps1','launcher2.ps1','vice-launch.ps1',
    'save-manager.ps1','save-manager-ui.ps1','larp-vice.exe','vice-city.ico',
    'vice-logo.png','vice-sunset.png',
    'n8\0908c3a85098c08c.compute.dxil',
    'n8\2dc364df5d3278b8.compute.dxil',
    'n8\940c2635dc1312f4.compute.dxil',
    'n8\34fb51b8a0312e82.compute.dxil',
    'n8\a25ed0e3d4d521ba.compute.dxil',
    'n8\b1317a69b11072be.compute.dxil',
    'n8\eae3498e6553afa8.compute.dxil',
    'n8\f0c91b4d2578f5bf.compute.dxil',
    'LICENSE.txt','README.md'
)
$parameters = @{ NoShortcut = $NoShortcut; ShortcutDirectory = $ShortcutDirectory }
function Get-Problem([string]$Root) {
    if (!(Test-Path -LiteralPath (Join-Path $Root 'launcher.cmd') -PathType Leaf)) {
        return 'Select the LARP AMD 4.7.4 folder containing launcher.cmd and bin.'
    }
    $bin = Join-Path $Root 'bin'
    foreach ($name in 'larp.exe','launcher2.ps1','launcher-options.json') {
        if (!(Test-Path -LiteralPath (Join-Path $bin $name) -PathType Leaf)) {
            return "Missing bin\$name. Extract the full AMD 4.7.4 Windows release first."
        }
    }
    if (Test-Path -LiteralPath (Join-Path $bin 'launcher2.ps1.vice-original')) {
        return 'Vice City UI is already installed. Restore the earlier theme with its own theme.ps1 -Restore before upgrading.'
    }
    if ((Get-FileHash -LiteralPath (Join-Path $bin 'launcher2.ps1')).Hash -ne '70C18AE9B09A7BB2F0A32D9EDDFB4DB4DE5E7E67085D74E3268982334D67D873' -or
        (Get-FileHash -LiteralPath (Join-Path $bin 'launcher-options.json')).Hash -ne '81104ED4E0DDB9AFEF59BDC450F79EE347F91FD2DC9951E6251A86BB0D27AB17') {
        return 'The launcher files do not match stock LARP AMD 4.7.4. Restore the previous theme or select a clean installation.'
    }
}
function Find-Installations {
    $seen = @{}
    $places = $SearchRoot
    if (!$places) {
        $places = @($parent, (Split-Path -Parent $parent), [Environment]::GetFolderPath('DesktopDirectory'),
            (Join-Path $env:USERPROFILE 'Downloads'), [Environment]::GetFolderPath('MyDocuments'))
    }
    foreach ($place in $places) {
        if (!$place -or !(Test-Path -LiteralPath $place -PathType Container)) { continue }
        $placesHere = @((Get-Item -LiteralPath $place))
        if ($placesHere[0].Parent) {
            $placesHere += @(Get-ChildItem -LiteralPath $place -Directory -ErrorAction SilentlyContinue)
        }
        foreach ($dir in $placesHere) {
            if (($dir.Attributes -band [IO.FileAttributes]::ReparsePoint) -or $seen[$dir.FullName]) { continue }
            $seen[$dir.FullName] = $true
            try {
                if (!(Get-Problem $dir.FullName)) { $dir.FullName }
            } catch { continue }
        }
    }
}
function Select-Installation {
    Add-Type -AssemblyName System.Windows.Forms
    [System.Windows.Forms.Application]::EnableVisualStyles()
    $choices = @(Find-Installations)
    $title = 'Vice City UI 1.5.8   |   Build N8'
    $picker = New-Object System.Windows.Forms.FolderBrowserDialog
    $picker.ShowNewFolderButton = $false
    $picker.Description = 'Choose your LARP AMD 4.7.4 folder containing launcher.cmd and bin.'
    try {
        $candidate = $null
        if ($choices.Count -eq 1) { $candidate = $choices[0] }
        elseif ($choices.Count -gt 1) {
            $picker.SelectedPath = Split-Path -Parent $choices[0]
            $picker.Description = 'Several installations found. Select the LARP folder you want to use.'
        }
        while ($true) {
            if (!$candidate) {
                if ($picker.ShowDialog() -ne 'OK') { return }
                $candidate = $picker.SelectedPath
            }
            $problem = Get-Problem $candidate
            if ($problem) {
                [void][Windows.Forms.MessageBox]::Show($problem, $title, 'OK', 'Warning')
            } else {
                $message = "Install Vice City UI (Standard) here?`n`n$candidate`n`nClose the game and launcher first. Choose No to browse for a different folder."
                $answer = [Windows.Forms.MessageBox]::Show($message, $title, 'YesNoCancel', 'Question')
                if ($answer -eq 'Yes') { return $candidate }
                if ($answer -eq 'Cancel') { return }
            }
            $candidate = $null
        }
    } finally { $picker.Dispose() }
}
if ($DetectOnly) { Find-Installations; return }
if (!$InstallRoot) {
    if ((Test-Path -LiteralPath (Join-Path $parent 'launcher.cmd')) -and (Split-Path -Leaf $package) -eq 'vice-city') {
        $InstallRoot = $parent
    } elseif ($Interactive) {
        $InstallRoot = Select-Installation
        if (!$InstallRoot) { Write-Output 'Installation cancelled.'; return }
    } else { throw 'Run Install.cmd or specify -InstallRoot with the folder containing launcher.cmd.' }
}
$InstallRoot = (Get-Item -LiteralPath $InstallRoot).FullName
$problem = Get-Problem $InstallRoot
if ($problem) { throw $problem }
$target = Join-Path $InstallRoot 'vice-city'
foreach ($name in $required) {
    $source = Join-Path $package $name
    if (!(Test-Path -LiteralPath $source -PathType Leaf)) { throw "Missing $name. Extract the complete release ZIP." }
}
$copied = $package -ne $target
if ($copied) {
    if (Test-Path -LiteralPath $target) {
        throw "The folder $target already exists. Use Install.cmd inside it or back it up and move it aside before installing."
    }
    $stage = Join-Path $InstallRoot ('.vice-setup-' + [guid]::NewGuid())
    [void][IO.Directory]::CreateDirectory($stage)
    $written = @()
    try {
        foreach ($name in $required) {
            $to = Join-Path $stage $name
            [void][IO.Directory]::CreateDirectory((Split-Path -Parent $to))
            [IO.File]::Copy((Join-Path $package $name),$to,$false)
            $written += $to
        }
        [IO.Directory]::Move($stage,$target)
    } catch {
        foreach ($path in $written) { [IO.File]::Delete($path) }
        foreach ($child in [IO.Directory]::GetDirectories($stage)) { [IO.Directory]::Delete($child) }
        [IO.Directory]::Delete($stage)
        throw
    }
}
Write-Output "Installing in $InstallRoot"
try {
    & (Join-Path $target 'theme.ps1') @parameters
} catch {
    if ($copied -and !(Test-Path -LiteralPath (Join-Path $InstallRoot 'bin\launcher2.ps1.vice-original'))) {
        foreach ($name in $required) {
            $to = Join-Path $target $name
            if ((Get-FileHash -LiteralPath $to).Hash -eq (Get-FileHash -LiteralPath (Join-Path $package $name)).Hash) { [IO.File]::Delete($to) }
        }
        foreach ($child in [IO.Directory]::GetDirectories($target)) {
            if (![IO.Directory]::GetFileSystemEntries($child).Length) { [IO.Directory]::Delete($child) }
        }
        if (![IO.Directory]::GetFileSystemEntries($target).Length) { [IO.Directory]::Delete($target) }
    }
    throw
}
