[CmdletBinding()]
param([string]$InstallRoot,[switch]$Rollback)
$ErrorActionPreference='Stop'
if(!$InstallRoot){
    Add-Type -AssemblyName System.Windows.Forms
    $dialog=New-Object Windows.Forms.FolderBrowserDialog
    $dialog.Description='Choose your standard 1.5.8, 1.5.9 or Preview 1 folder containing launcher.cmd, bin and vice-city'
    $dialog.ShowNewFolderButton=$false
    try {
        if($dialog.ShowDialog() -ne 'OK'){return}
        $InstallRoot=$dialog.SelectedPath
    } finally { $dialog.Dispose() }
}
$root=(Get-Item -LiteralPath $InstallRoot).FullName
function Digest([string]$file){ (Get-FileHash -LiteralPath $file -Algorithm SHA256).Hash }
$hashes=@{
    'launcher2.ps1'='93F8ACDDCDF11CE8CCABC083D5625A8A7FB89A5F449CCA73B9DB02A4166F5092'
    'vice-launch.ps1'='871CAC74C8162B756467E6EC3504DC60CDC79DA924CA56A1657B392345D10741'
}
$backup=Join-Path $root 'vice-city-ui-before-160-preview2'
$prior=if($Rollback){$backup}else{$root}
$version='1.5.8'
if((Digest "$prior/bin/launcher2.ps1") -eq 'AB09601D7C358409D3341C81FD65E563D3E29E53DDE38EA1FFD6A942BC040577'){
    $version='1.5.9'
    $hashes=@{
        'launcher2.ps1'='AB09601D7C358409D3341C81FD65E563D3E29E53DDE38EA1FFD6A942BC040577'
        'vice-launch.ps1'='E9C829D074AF32819A0FCB0EAE09C17C33770D16D2E7B16BE95524B5D9055AB1'
    }
}
if((Digest "$prior/bin/launcher2.ps1") -eq 'B8ABE6BA89A6C3FA4F905117DA8135D41169E8334760CAD5B8E0341968F52D6A'){
    $version='1.6.0 Preview 1'
    $hashes=@{'launcher2.ps1'='B8ABE6BA89A6C3FA4F905117DA8135D41169E8334760CAD5B8E0341968F52D6A';'vice-launch.ps1'='1E2F340A6C0903A0AB539EC82C19B2B6F98F5CBD87B7E913454CD3E6B017D936'}
}
$guard='bin\launcher2.ps1.vice-original.hash'
$files=@()
foreach($dir in 'bin','vice-city'){
    if((Get-Item -LiteralPath "$root\$dir").Attributes -band [IO.FileAttributes]::ReparsePoint){throw 'Linked directories are not supported.'}
    if((Digest "$root\$dir\larp-vice.exe") -ne '1D7C3E0B74B17CBDC57FE70755AEC5C000482E1128EA3213D342BC50140B5D27'){throw 'Requires the standard 1.5.8 runtime. No changes made.'}
    foreach($name in $hashes.Keys){
        $path="$dir\$name"
        $expected=if($Rollback){Digest "$PSScriptRoot\vice-city\$name"}else{$hashes[$name]}
        if((Digest "$root\$path") -ne $expected){throw "Unexpected version or edits to $path. No changes made."}
        if($Rollback -and (Digest "$backup\$path") -ne $hashes[$name]){throw "Invalid backup of $path."}
        $files+=$path
    }
}
if((Get-Content -LiteralPath "$root\$guard" -Raw).Trim() -ne (Digest "$root\bin\launcher2.ps1")){throw 'Launcher restore hash mismatch.'}
if($Rollback -and (Get-Content -LiteralPath "$backup\$guard" -Raw).Trim() -ne $hashes['launcher2.ps1']){throw 'Backup hash mismatch.'}
if(Get-Process -Name larp-vice,larp -ErrorAction SilentlyContinue){throw 'Close the game before updating or restoring.'}
foreach($flag in 'spotify\managed.txt','leonida-1.18\session.txt'){
    if(Test-Path -LiteralPath "$root\vice-city\$flag"){throw 'A plugin session is pending. Close the game normally before updating or restoring.'}
}
foreach($name in $hashes.Keys){
    $errors=$null
    [void][System.Management.Automation.Language.Parser]::ParseFile("$PSScriptRoot\vice-city\$name",[ref]$null,[ref]$errors)
    if($errors){throw "Invalid package script $name"}
}
$files+=$guard
if(!$Rollback -and (Test-Path -LiteralPath $backup)){
    foreach($path in $files){
        if((Digest "$backup\$path") -ne (Digest "$root\$path")){throw 'A different backup exists. Nothing overwritten.'}
    }
}
$undo=if($Rollback){Join-Path $root ("vice-city-ui-before-rollback-"+[guid]::NewGuid())}else{$backup}
if(!(Test-Path -LiteralPath $undo)){
    foreach($dir in 'bin','vice-city'){[void][IO.Directory]::CreateDirectory("$undo\$dir")}
    foreach($path in $files){[IO.File]::Copy("$root\$path","$undo\$path",$false)}
}
try{
    foreach($path in $files){
        if($path -eq $guard -and !$Rollback){
            Set-Content -LiteralPath "$root\$guard" -Value (Digest "$root\bin\launcher2.ps1") -Encoding ASCII
            continue
        }
        $from=if($Rollback){"$backup\$path"}else{Join-Path "$PSScriptRoot\vice-city" (Split-Path $path -Leaf)}
        [IO.File]::Copy($from,"$root\$path",$true)
        if((Digest $from) -ne (Digest "$root\$path")){throw "Copy failed for $path"}
    }
} catch {
    foreach($path in $files){[IO.File]::Copy("$undo\$path","$root\$path",$true)}
    throw
}
if($Rollback){"Restored the original $version scripts."}else{'Updated the launcher to 1.6.0 Preview 2. Use your existing shortcut.'}
