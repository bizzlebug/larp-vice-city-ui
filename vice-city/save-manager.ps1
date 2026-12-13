# Vice City UI save archives, Windows PowerShell 5.1. GPL-3.0.
# Dot-source after setting $Root to the folder containing launcher.cmd.
# Only the two save trees move. Display names, notes and JSON never supply paths.
$script:saveHome = [IO.Path]::GetFullPath($Root)
$script:saveLibrary = [IO.Path]::Combine($saveHome, 'save-archives')
$script:saveLive = [IO.Path]::Combine($saveHome, 'data', '7952987A')
$script:savePending = [IO.Path]::Combine($saveLibrary, '.restore-pending')

function Test-SavePath([string]$Path) {
    try { $attr = [IO.File]::GetAttributes($Path) }
    catch [IO.DirectoryNotFoundException] { return $false }
    catch [IO.FileNotFoundException] { return $false }
    if ($attr -band [IO.FileAttributes]::ReparsePoint) {
        throw "Save Manager cannot follow links or junctions. Check $Path"
    }
    return $true
}

function Get-SaveRestoreWarning {
    try {
        # A linked installation can still launch normally. Restrict archive writes
        # to ordinary paths in Get-SaveBlocker, independently of this play guard.
        if (Test-SavePath $savePending) {
            return "A save restore is incomplete. Keep the game closed. Preserve the active saves, the automatic backup and $savePending before recovering the previous saves and storage together."
        }
    } catch { return $_.Exception.Message }
}

function Get-SaveBlocker {
    $warning = Get-SaveRestoreWarning
    if ($warning) { return $warning }
    # Stock and separately packaged LARP runtimes can share the same profile.
    if (Get-Process -Name 'larp','larp-*' -ErrorAction SilentlyContinue) {
        return 'Close the game and any shader preparation or benchmark before managing saves.'
    }
    try {
        $configPath = [IO.Path]::Combine($saveHome, 'launcher.ini')
        if (Test-SavePath $configPath) {
            foreach ($line in [IO.File]::ReadAllLines($configPath)) {
                if ($line -match '^\s*advanced\s*=\s*(.*)$' -and
                    $Matches[1] -match '(?:^|;)\s*(?:LARP_)?DATA_DIR\s*=') {
                    return 'Advanced switches override DATA_DIR. Save Manager only works with the standard data folder. Remove that override and save your settings first.'
                }
            }
        }
        foreach ($path in $saveHome, $saveLibrary, "$saveHome\data", $saveLive, "$saveLive\saves", "$saveLive\storage") {
            if ((Test-SavePath $path) -and ![IO.Directory]::Exists($path)) { return "Expected a folder at $path" }
        }
    } catch { return $_.Exception.Message }
}

function Assert-SaveIdle {
    $reason = Get-SaveBlocker
    if ($reason) { throw $reason }
}

function Enter-SaveLock {
    Assert-SaveIdle
    [void][IO.Directory]::CreateDirectory($saveLibrary)
    $path = "$saveLibrary\.save-manager.lock"
    [void](Test-SavePath $path)
    try { [IO.File]::Open($path, 'OpenOrCreate', 'ReadWrite', 'None') }
    catch { throw 'Save Manager is busy or cannot write to the save-archives folder.' }
}

function Assert-SaveLabel([string]$Name, [string]$Notes) {
    if (!$Name.Trim() -or $Name.Length -gt 100 -or $Name -match '[\x00-\x1f]') {
        throw 'Give this archive a name of 1 to 100 characters on one line.'
    }
    if ($Notes.Length -gt 1000 -or $Notes.Contains([char]0)) { throw 'Notes must be 1,000 characters or fewer.' }
}

function Get-SavePathForId([string]$Id) {
    if ($Id -notmatch '\A[0-9a-f]{32}\z') { throw 'Invalid archive ID.' }
    [void](Test-SavePath $saveHome)
    [void](Test-SavePath $saveLibrary)
    $path = "$saveLibrary\$Id"
    if (!(Test-SavePath $path) -or ![IO.Directory]::Exists($path)) { throw 'This archive is missing. Refresh the list.' }
    return $path
}

# Enumerate the actual trees one level at a time to reject links before descending.
# Directories, including empty ones, are part of the digest. A live summary can
# skip the hashing pass to keep the launcher's Controls and Play pages responsive.
function Measure-SavePair([string]$Base, [switch]$Verify, [string]$CopyTo) {
    $todo = New-Object 'System.Collections.Generic.Stack[string]'
    $rows = New-Object 'System.Collections.Generic.List[string]'
    $dirs = New-Object 'System.Collections.Generic.Stack[string]'
    $slots = @{}
    $files = 0
    $bytes = 0L
    $latest = [DateTime]::MinValue
    $todo.Push('storage')
    $todo.Push('saves')
    $sha = [Security.Cryptography.SHA256]::Create()
    try {
        while ($todo.Count) {
            $rel = $todo.Pop()
            $src = "$Base\$rel"
            if (!(Test-SavePath $src) -or ![IO.Directory]::Exists($src)) { throw "Missing save folder $rel." }
            if ($CopyTo) {
                [void][IO.Directory]::CreateDirectory("$CopyTo\$rel")
                $dirs.Push($rel)
            }
            if ($Verify) { $rows.Add("D $rel") }
            foreach ($item in ([IO.DirectoryInfo]::new($src)).GetFileSystemInfos()) {
                if (($item.Attributes -band [IO.FileAttributes]::ReparsePoint) -or $item.Name -match '[. ]$|[:/\\]') {
                    throw "Unexpected link or file name in $rel. No saves were replaced."
                }
                $child = "$rel\$($item.Name)"
                if ($item.Attributes -band [IO.FileAttributes]::Directory) {
                    $todo.Push($child)
                    continue
                }
                $files++
                $bytes += $item.Length
                if ($child -like 'saves\*' -and $child -notmatch '\\(?:v\d+\.new|[^\\]*\.gone)\\') {
                    if ($item.LastWriteTimeUtc -gt $latest) { $latest = $item.LastWriteTimeUtc }
                    if ($child -match '\\(SARC\d{4})(?:~|\\|$)') { $slots[$Matches[1].ToUpperInvariant()] = $true }
                }
                if ($Verify) {
                    $stream = [IO.File]::OpenRead($item.FullName)
                    try { $digest = [Convert]::ToBase64String($sha.ComputeHash($stream)) }
                    finally { $stream.Dispose() }
                    $rows.Add("F $digest $child")
                }
                if ($CopyTo) { [IO.File]::Copy($item.FullName, "$CopyTo\$child", $false) }
            }
        }
        while ($dirs.Count) {
            $rel = $dirs.Pop()
            [IO.Directory]::SetLastWriteTimeUtc("$CopyTo\$rel", [IO.Directory]::GetLastWriteTimeUtc("$Base\$rel"))
        }
        $fingerprint = ''
        if ($Verify) {
            $rows.Sort([StringComparer]::Ordinal)
            $encoded = [Text.Encoding]::UTF8.GetBytes([string]::Join([char]0, $rows.ToArray()))
            $fingerprint = [BitConverter]::ToString($sha.ComputeHash($encoded)).Replace('-','')
        }
        [pscustomobject]@{
            Files=$files; Bytes=$bytes; Slots=[string[]]@($slots.Keys | Sort-Object)
            LastWriteUtc=$(if ($latest -ne [DateTime]::MinValue) { $latest.ToString('o') } else { '' })
            Sha256=$fingerprint
        }
    } finally { $sha.Dispose() }
}

function Get-LiveSaveInfo {
    foreach ($path in $saveHome, "$saveHome\data", $saveLive) {
        if (!(Test-SavePath $path)) { return $null }
    }
    $saves = Test-SavePath "$saveLive\saves"
    $storage = Test-SavePath "$saveLive\storage"
    if (!$saves -and !$storage) { return $null }
    if (!$saves -or !$storage) { throw 'Only one of saves and storage is present. Both folders are required to protect the current profile.' }
    Measure-SavePair $saveLive
}

function Read-SaveMetadata([string]$Id) {
    $path = Get-SavePathForId $Id
    foreach ($part in 'saves','storage') {
        if (!(Test-SavePath "$path\$part") -or ![IO.Directory]::Exists("$path\$part")) {
            throw "This archive is missing its $part folder."
        }
    }
    $file = "$path\archive.json"
    if (!(Test-SavePath $file) -or ([IO.FileInfo]::new($file)).Length -gt 262144) { throw 'Missing or invalid archive metadata.' }
    $record = [IO.File]::ReadAllText($file) | ConvertFrom-Json -ErrorAction Stop
    if ($record -is [array] -or $record.Version -ne 1 -or $record.Id -ne $Id -or $record.Sha256 -notmatch '\A[0-9A-F]{64}\z' -or
        $record.Name -isnot [string] -or $record.Notes -isnot [string] -or $record.Automatic -isnot [bool] -or
        !$record.CreatedUtc -or !$record.LastWriteUtc -or [long]$record.Files -lt 1 -or [long]$record.Bytes -lt 0) {
        throw 'Invalid archive metadata.'
    }
    foreach ($slot in $record.Slots) {
        if ($slot -notmatch '\ASARC\d{4}\z') { throw 'Invalid archive slot details.' }
    }
    Assert-SaveLabel $record.Name $record.Notes
    foreach ($field in 'CreatedUtc','LastWriteUtc') {
        $record.$field = ([DateTimeOffset]$record.$field).UtcDateTime.ToString('o')
    }
    $record.Slots = [string[]]@($record.Slots)
    $record
}

function Write-SaveMetadata([string]$Folder, $Record) {
    $target = "$Folder\archive.json"
    $temp = "$Folder\$([guid]::NewGuid().ToString('N')).tmp"
    $text = ConvertTo-Json -InputObject $Record -Depth 4
    [IO.File]::WriteAllText($temp, $text, [Text.UTF8Encoding]::new($false))
    if (Test-SavePath $target) { [IO.File]::Replace($temp, $target, [NullString]::Value) }
    else { [IO.File]::Move($temp, $target) }
}

function Get-SaveArchives {
    if (!(Test-SavePath $saveHome) -or !(Test-SavePath $saveLibrary)) { return }
    $records = foreach ($dir in ([IO.DirectoryInfo]::new($saveLibrary)).GetDirectories()) {
        if ($dir.Name -notmatch '\A[0-9a-f]{32}\z') { continue }
        try { Read-SaveMetadata $dir.Name }
        catch {
            [pscustomobject]@{
                Id=$dir.Name; Name='Unreadable archive'; Notes=''; Error=$_.Exception.Message
                Files=0; Bytes=0L; Slots=[string[]]@(); CreatedUtc=''; LastWriteUtc=''; Automatic=$false
            }
        }
    }
    $records | Sort-Object CreatedUtc -Descending
}

function Move-SaveDirectory([string]$Source, [string]$Destination) {
    [IO.Directory]::Move($Source, $Destination)
}

function New-SaveStage {
    $path = "$saveLibrary\.stage-$([guid]::NewGuid().ToString('N'))"
    if (Test-SavePath $path) { throw 'Staging folder already exists.' }
    [void][IO.Directory]::CreateDirectory($path)
    $path
}

function Clear-SaveStage([string]$Stage) {
    # Only ever remove a private, temporary staging folder under this installation.
    # The pending recovery folder and completed backups are never cleanup targets.
    try {
        $dir = [IO.DirectoryInfo]::new($Stage)
        if ($dir.Parent.FullName -ne $saveLibrary -or $dir.Name -notmatch '\A\.stage-[a-f0-9]{32}\z') { throw 'Unrecognised staging path.' }
        if ((Test-SavePath $saveLibrary) -and (Test-SavePath $dir.FullName)) {
            $dir.Delete($true)
        }
    } catch { Write-Warning "Save Manager left staging files at $Stage. $($_.Exception.Message)" }
}

function Copy-SaveSnapshot([string]$Name, [string]$Notes, [bool]$Automatic) {
    Assert-SaveLabel $Name $Notes
    if (!(Get-LiveSaveInfo)) { throw 'No active saves were found.' }
    $stage = New-SaveStage
    try {
        $info = Measure-SavePair $saveLive -Verify -CopyTo $stage
        if (!$info.LastWriteUtc) { throw 'No save files were found in the saves folder.' }
        if ((Measure-SavePair $stage -Verify).Sha256 -ne $info.Sha256 -or
            (Measure-SavePair $saveLive -Verify).Sha256 -ne $info.Sha256) {
            throw 'The saves changed during the copy. Close the game and try again.'
        }
        $record = [pscustomobject]@{
            Version=1; Id=[guid]::NewGuid().ToString('N'); Name=$Name.Trim(); Notes=$Notes
            CreatedUtc=[DateTime]::UtcNow.ToString('o'); LastWriteUtc=$info.LastWriteUtc
            Files=$info.Files; Bytes=$info.Bytes; Slots=$info.Slots; Automatic=$Automatic; Sha256=$info.Sha256
        }
        Write-SaveMetadata $stage $record
        Assert-SaveIdle
        Move-SaveDirectory $stage "$saveLibrary\$($record.Id)"
        $record
    } finally { Clear-SaveStage $stage }
}

function New-SaveArchive([string]$Name, [string]$Notes = '') {
    $ErrorActionPreference = 'Stop'
    $lock = Enter-SaveLock
    try { Copy-SaveSnapshot $Name $Notes $false }
    finally { $lock.Dispose() }
}

function Rename-SaveArchive([string]$Id, [string]$Name, [string]$Notes = '') {
    $ErrorActionPreference = 'Stop'
    $lock = Enter-SaveLock
    try {
        $record = Read-SaveMetadata $Id
        if (!$PSBoundParameters.ContainsKey('Notes')) { $Notes = $record.Notes }
        Assert-SaveLabel $Name $Notes
        $record.Name = $Name.Trim()
        $record.Notes = $Notes
        Write-SaveMetadata (Get-SavePathForId $Id) $record
        $record
    } finally { $lock.Dispose() }
}

function Restore-SaveArchive([string]$Id) {
    $ErrorActionPreference = 'Stop'
    $stage = $null
    $lock = Enter-SaveLock
    try {
        $record = Read-SaveMetadata $Id
        $stage = New-SaveStage
        $incoming = Measure-SavePair (Get-SavePathForId $Id) -Verify -CopyTo $stage
        if (!$incoming.LastWriteUtc -or $incoming.Sha256 -ne $record.Sha256 -or
            $incoming.Files -ne $record.Files -or $incoming.Bytes -ne $record.Bytes -or
            (Measure-SavePair $stage -Verify).Sha256 -ne $record.Sha256) {
            throw 'Archive integrity check failed. The active saves have not been changed.'
        }
        $backup = $null
        if (Get-LiveSaveInfo) {
            $stamp = [DateTime]::Now.ToString('yyyy-MM-dd HH:mm:ss')
            $created = ([DateTimeOffset]$record.CreatedUtc).LocalDateTime.ToString('yyyy-MM-dd HH:mm:ss')
            $backup = Copy-SaveSnapshot "Before restore - $stamp" "Before restoring $($record.Name) (archived $created)." $true
            if ((Measure-SavePair $saveLive -Verify).Sha256 -ne $backup.Sha256) {
                throw 'Active saves changed after the backup. Restore cancelled.'
            }
        }
        Assert-SaveIdle
        [void][IO.Directory]::CreateDirectory($saveLive)
        [void][IO.Directory]::CreateDirectory("$stage\previous")
        # A visible marker across both swaps blocks play on interruption. Stage,
        # backup and live directories are on the same volume. No file merging.
        Move-SaveDirectory $stage $savePending
        $moved = @()
        $placed = @()
        try {
            if ($backup) {
                foreach ($part in 'saves','storage') {
                    Move-SaveDirectory "$saveLive\$part" "$savePending\previous\$part"
                    $moved += $part
                }
                if ((Measure-SavePair "$savePending\previous" -Verify).Sha256 -ne $backup.Sha256) {
                    throw 'The active saves changed during restore.'
                }
            }
            foreach ($part in 'saves','storage') {
                Move-SaveDirectory "$savePending\$part" "$saveLive\$part"
                $placed += $part
            }
            if ((Measure-SavePair $saveLive -Verify).Sha256 -ne $record.Sha256) { throw 'The restored files failed verification.' }
            Move-SaveDirectory $savePending $stage
        } catch {
            $cause = $_.Exception.Message
            try {
                foreach ($part in $placed) { Move-SaveDirectory "$saveLive\$part" "$savePending\$part" }
                foreach ($part in $moved) { Move-SaveDirectory "$savePending\previous\$part" "$saveLive\$part" }
                Move-SaveDirectory $savePending $stage
            } catch { throw (Get-SaveRestoreWarning) }
            throw "Restore cancelled. The previous saves remain active. $cause"
        }
        $backup
    } finally {
        if ($stage) { Clear-SaveStage $stage }
        $lock.Dispose()
    }
}
