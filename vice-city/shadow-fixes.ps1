param([Parameter(Mandatory=$true)][string]$InstallRoot,[switch]$N8)
$ErrorActionPreference='Stop'
$manifest=Join-Path $PSScriptRoot 'shadow-fixes\manifest.json'
$m=Get-Content -LiteralPath $manifest -Raw | ConvertFrom-Json
$files=@{}
function Read-Layer($folder,$layer) {
    foreach ($item in $layer.PSObject.Properties) {
        if ($item.Name -ne [IO.Path]::GetFileName($item.Name)) { throw 'Invalid shader name' }
        $file=Join-Path $folder $item.Name
        if ((Get-FileHash -LiteralPath $file).Hash -ne $item.Value) { throw "Unexpected shader file $file" }
        $files[$item.Name]=@($file,$item.Value)
    }
}
Read-Layer (Join-Path $InstallRoot 'bin\shader-replace') $m.stock
Read-Layer (Join-Path $PSScriptRoot 'shadow-fixes') $m.shadow
if ($N8) { Read-Layer (Join-Path $PSScriptRoot 'n8') $m.n8 }
$cache=Join-Path $InstallRoot 'cache'
[void][IO.Directory]::CreateDirectory($cache)
$dest=Join-Path $cache ("vice158-$N8-"+(Get-FileHash $manifest).Hash.Substring(0,16))
if (!(Test-Path -LiteralPath $dest)) {
    $tmp="$dest.$([guid]::NewGuid()).tmp"
    [void][IO.Directory]::CreateDirectory($tmp)
    foreach ($name in $files.Keys) { [IO.File]::Copy($files[$name][0],(Join-Path $tmp $name)) }
    [IO.Directory]::Move($tmp,$dest)
}
if ([IO.Directory]::GetFileSystemEntries($dest).Length -ne $files.Count) { throw "Unexpected content in $dest" }
foreach ($name in $files.Keys) {
    if ((Get-FileHash -LiteralPath (Join-Path $dest $name)).Hash -ne $files[$name][1]) { throw "Shader cache mismatch for $name" }
}
$dest
