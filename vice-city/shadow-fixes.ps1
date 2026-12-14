# Called after optional ray-guard selection, only for stock replacements.
# The runtime accepts a single folder, so keep its sidecars and every other
# shader together. No stock, ray-guard or previously published file is edited.
param(
    [Parameter(Mandatory=$true)][string]$InstallRoot,
    [string]$RayGuardDirectory = ''
)
$ErrorActionPreference = 'Stop'
$InstallRoot = [IO.Path]::GetFullPath($InstallRoot)
$assets = Join-Path $PSScriptRoot 'shadow-fixes'
$cache = Join-Path $InstallRoot 'cache'
$source = Join-Path $InstallRoot 'bin\shader-replace'
$counter = 'eae3498e6553afa8.compute.dxil'
$fixes = @(
    '002e93a6cc2aa355.compute.dxil', '0e64f14fae060d04.compute.dxil',
    '191ecaed66eea3b1.compute.dxil', '96ccb14ef981fd85.compute.dxil',
    'b8f3f7979d6bbc50.compute.dxil', 'dbdbf36298727135.compute.dxil', $counter
)

function Assert-ShadowDirectory([string]$Path) {
    $item = Get-Item -Force -LiteralPath $Path
    if (!$item.PSIsContainer -or ($item.Attributes -band [IO.FileAttributes]::ReparsePoint)) {
        throw "Expected a normal shadow shader directory: $Path"
    }
}

function Assert-ShadowSet([string]$Directory, [hashtable]$Digests) {
    Assert-ShadowDirectory $Directory
    $items = @(Get-ChildItem -Force -LiteralPath $Directory)
    if ($items.Count -ne $Digests.Count) {
        throw "Incomplete or unexpected AMD 4.7.3 shadow shader set in $Directory"
    }
    foreach ($f in $items) {
        if ($f.PSIsContainer -or ($f.Attributes -band [IO.FileAttributes]::ReparsePoint) -or
            !$Digests.ContainsKey($f.Name) -or
            (Get-FileHash -LiteralPath $f.FullName -Algorithm SHA256).Hash -ne $Digests[$f.Name]) {
            throw "Unexpected or modified shadow shader file: $($f.FullName)"
        }
    }
}

Assert-ShadowDirectory $assets
$manifest = Join-Path $assets 'manifest.json'
$digest = (Get-FileHash -LiteralPath $manifest -Algorithm SHA256).Hash
$index = Get-Content -LiteralPath $manifest -Raw -Encoding UTF8 | ConvertFrom-Json
$base = @{}
foreach ($p in $index.stock.PSObject.Properties) {
    if ($p.Name -cnotmatch '\A[0-9a-f]{16}\.(compute|pixel|vertex|mesh)\.(dxil|interface|views)\z' -or
        $p.Value -cnotmatch '\A[0-9a-f]{64}\z') {
        throw 'Invalid stock shader entry in the shadow fix manifest.'
    }
    $base.Add($p.Name, $p.Value)
}
$changes = @($index.shadows.PSObject.Properties.Name)
if ($base.Count -ne 156 -or $base.ContainsKey($counter) -or $changes.Count -ne $fixes.Count -or
    (Compare-Object -CaseSensitive $fixes $changes)) {
    throw 'Expected the AMD 4.7.3 shadow fix manifest for #1266.'
}
$payload = @{ 'manifest.json' = $digest }
foreach ($name in $fixes) {
    $hash = $index.shadows.$name
    if ($hash -cnotmatch '\A[0-9a-f]{64}\z' -or $hash -eq $base[$name] -or
        ($name -ne $counter -and !$base.ContainsKey($name))) {
        throw "Invalid shadow shader entry: $name"
    }
    $payload[$name] = $hash
}
Assert-ShadowSet $assets $payload

$variant = 'stock'
if ($RayGuardDirectory) {
    # ray-guard.ps1 already verified the stock inputs and published this
    # selection. Accept only the three known changes for these same inputs.
    $guardManifest = Join-Path $PSScriptRoot 'ray-guard\manifest.json'
    $variant = (Get-FileHash -LiteralPath $guardManifest -Algorithm SHA256).Hash.Substring(0,16)
    $source = Join-Path $cache "vice-ray-guard-$variant"
    if ([IO.Path]::GetFullPath($RayGuardDirectory) -ne $source) {
        throw 'Shadow fixes accept only the standard ray guard shader directory.'
    }
    $guard = Get-Content -LiteralPath $guardManifest -Raw -Encoding UTF8 | ConvertFrom-Json
    $wanted = 'b58eb3ca6ee46427.compute.dxil','3592426e3e9142d8.compute.dxil','6d7fe7745ab9c6d8.compute.dxil'
    if (Compare-Object -CaseSensitive $wanted @($guard.guarded.PSObject.Properties.Name)) {
        throw 'Unexpected ray guard manifest.'
    }
    foreach ($name in $wanted) {
        if (!$base.ContainsKey($name) -or $guard.stock.$name -ne $base[$name] -or
            $guard.guarded.$name -cnotmatch '\A[0-9a-f]{64}\z' -or $guard.guarded.$name -eq $base[$name]) {
            throw "Invalid ray guard replacement: $name"
        }
        $base[$name] = $guard.guarded.$name
    }
}
Assert-ShadowSet $source $base
$expected = $base.Clone()
foreach ($name in $fixes) { $expected[$name] = $payload[$name] }

[void][IO.Directory]::CreateDirectory($cache)
Assert-ShadowDirectory $cache
$target = Join-Path $cache "vice-shadows-$($digest.Substring(0,16))-$variant"
if (!(Test-Path -LiteralPath $target)) {
    $temp = Join-Path $cache "vice-shadows-build-$([guid]::NewGuid().ToString('N'))"
    [void][IO.Directory]::CreateDirectory($temp)
    try {
        foreach ($name in $expected.Keys) {
            $from = if ($name -in $fixes) { $assets } else { $source }
            [IO.File]::Copy((Join-Path $from $name), (Join-Path $temp $name), $false)
        }
        Assert-ShadowSet $temp $expected
        try { [IO.Directory]::Move($temp, $target) }
        catch { if (!(Test-Path -LiteralPath $target -PathType Container)) { throw } }
    } finally {
        if (Test-Path -LiteralPath $temp -PathType Container) {
            foreach ($name in $expected.Keys) { [IO.File]::Delete((Join-Path $temp $name)) }
            [IO.Directory]::Delete($temp, $false)
        }
    }
}
Assert-ShadowSet $target $expected
$target
