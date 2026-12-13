# Called only by the experimental ray guard. A single replacement folder
# supersedes the executable's entire folder, including its sidecars.
param([Parameter(Mandatory=$true)][string]$InstallRoot)
$ErrorActionPreference = 'Stop'
$stock = Join-Path $InstallRoot 'bin\shader-replace'
$assets = Join-Path $PSScriptRoot 'ray-guard'
$manifest = Join-Path $assets 'manifest.json'
if (!(Test-Path -LiteralPath $manifest -PathType Leaf)) {
    throw 'Ray guard files are missing. Install the complete Vice City UI 1.5.3 package or turn off Ray tracing input checks.'
}
$index = Get-Content -LiteralPath $manifest -Raw -Encoding UTF8 | ConvertFrom-Json
$keys = @($index.stock.PSObject.Properties.Name)
$changes = @($index.guarded.PSObject.Properties.Name)
$wanted = 'b58eb3ca6ee46427.compute.dxil','3592426e3e9142d8.compute.dxil','6d7fe7745ab9c6d8.compute.dxil'
if ($keys.Count -ne 156 -or $changes.Count -ne 3 -or (Compare-Object $wanted $changes) -or
    @($keys | Where-Object { $_ -notmatch '^[a-z0-9._-]+\.(dxil|views|interface)$' }).Count -or
    @($wanted | Where-Object { $_ -notin $keys }).Count) {
    throw 'Unsupported ray guard manifest. Reinstall the 4.7.3 version of the launcher.'
}
function Assert-RayFile([string]$File, [string]$Digest) {
    if (!(Test-Path -LiteralPath $File -PathType Leaf) -or (Get-FileHash -LiteralPath $File -Algorithm SHA256).Hash -ne $Digest) {
        throw "Ray guard requires matching AMD 4.7.3 shaders. Missing or modified file: $File. Turn off Ray tracing input checks to use your current set."
    }
}
function Assert-RayFolder([string]$Directory, [bool]$UseGuard) {
    $items = @(Get-ChildItem -LiteralPath $Directory -Force)
    if ($items.Count -ne $keys.Count -or @($items | Where-Object { $_.PSIsContainer -or ($_.Attributes -band [IO.FileAttributes]::ReparsePoint) }).Count) {
        throw "Ray guard requires the unmodified AMD 4.7.3 shader set. Check $Directory or turn off Ray tracing input checks."
    }
    foreach ($name in $keys) {
        $digest = if ($UseGuard -and $name -in $changes) { $index.guarded.$name } else { $index.stock.$name }
        Assert-RayFile (Join-Path $Directory $name) $digest
    }
}
Assert-RayFolder $stock $false
foreach ($name in $changes) { Assert-RayFile (Join-Path $assets $name) $index.guarded.$name }

# Keep the original shader tree untouched. Publish a complete verified folder
# in one rename. A failed build never becomes the selected replacement set.
$version = (Get-FileHash -LiteralPath $manifest -Algorithm SHA256).Hash.Substring(0,16)
$cache = Join-Path $InstallRoot 'cache'
$target = Join-Path $cache "vice-ray-guard-$version"
if (!(Test-Path -LiteralPath $target)) {
    $temp = Join-Path $cache "vice-ray-build-$([guid]::NewGuid().ToString('N'))"
    [void][IO.Directory]::CreateDirectory($temp)
    try {
        foreach ($name in $keys) {
            $from = if ($name -in $changes) { $assets } else { $stock }
            [IO.File]::Copy((Join-Path $from $name), (Join-Path $temp $name), $false)
        }
        Assert-RayFolder $temp $true
        try { [IO.Directory]::Move($temp, $target) }
        catch { if (!(Test-Path -LiteralPath $target -PathType Container)) { throw } }
    } finally {
        if (Test-Path -LiteralPath $temp -PathType Container) {
            foreach ($name in $keys) { [IO.File]::Delete((Join-Path $temp $name)) }
            [IO.Directory]::Delete($temp, $false)
        }
    }
}
Assert-RayFolder $target $true
$target

