param([string]$Launcher = 'launcher2.ps1')
$ErrorActionPreference='Stop'
# This test runs inside the disposable installation created by its Python harness.
if (!(Test-Path -LiteralPath (Join-Path $PSScriptRoot '.test-install'))) {throw 'Expected a disposable installation'}
. (Join-Path $PSScriptRoot $Launcher) -NoStart -Shot unused.png -TestSet 'state:console=x'
function Say($text) { throw $text }
function Find-Widget($e,$type,$name){
    if ($e -is $type -and $e.Content -eq $name) {return $e}
    foreach($child in [Windows.LogicalTreeHelper]::GetChildren($e)){
        if ($child -is [Windows.DependencyObject]) {
            $found=Find-Widget $child $type $name
            if ($found){return $found}
        }
    }
}
function Invoke-Click([string]$label) {
    $b=Find-Widget $ui.Content ([Windows.Controls.Button]) $label
    if (!$b -or !$b.IsEnabled) {throw "Button missing or disabled: $label"}
    $b.RaiseEvent([System.Windows.RoutedEventArgs]::new([System.Windows.Controls.Button]::ClickEvent))
}
function Set-Filter([string]$label){
    $b=Find-Widget $ui.Content ([Windows.Controls.RadioButton]) $label
    if (!$b){throw "Missing filter $label"}
    $b.IsChecked=$true
}
$script:allowRestore=$false
function Confirm-ArchiveRestore($item){ $script:allowRestore }
$nav=$ui.Nav.Children | Where-Object Tag -eq 'Save Manager'
$nav.IsChecked=$true
if ($ui.Title.Text -ne 'Save Manager') {throw 'navigation failed'}
$before=(Measure-SavePair $saveLive -Verify).Sha256
Invoke-Click '+ New archive'
$script:archiveEditor.NameBox.Text=' '
Invoke-Click 'Create archive'
if (!$script:archiveEditor.Error.Text) {throw 'missing validation'}
$script:archiveEditor.NameBox.Text='First drive'
$script:archiveEditor.NotesBox.Text='Before the traffic test'
Invoke-Click 'Create archive'
$entries=@(Get-SaveArchives)
if ($entries.Count -ne 1 -or $entries[0].Name -ne 'First drive') {throw "create failed $($script:archiveEditor.Error.Text)"}
Invoke-Click 'Rename'
$script:archiveEditor.NameBox.Text='Cancelled'
Invoke-Click 'Cancel'
if ((Get-SaveArchives).Name -ne 'First drive'){throw 'cancel renamed the archive'}
Invoke-Click 'Rename'
$script:archiveEditor.NameBox.Text='City drive - 40%'
$script:archiveEditor.NotesBox.Text="Bridge at night"+[Environment]::NewLine+"Switches off"
Invoke-Click 'Save changes'
$one=Get-SaveArchives
if ($one.Name -ne 'City drive - 40%' -or $one.Notes -notmatch 'Switches off') {throw 'edit failed'}
$ui.Search.Text='unknown archive'
if (Find-Widget $ui.Content ([Windows.Controls.Button]) 'Restore'){throw 'filter missed'}
$ui.Search.Text='BRIDGE AT NIGHT'
if (!(Find-Widget $ui.Content ([Windows.Controls.Button]) 'Restore')){throw 'notes search failed'}
$ui.Search.Text=''
foreach($part in 'storage','saves'){ [IO.File]::WriteAllText("$saveLive\$part\extra-test-file", 'newer') }
$after=(Measure-SavePair $saveLive -Verify).Sha256
Invoke-Click 'Restore'
if ((Measure-SavePair $saveLive -Verify).Sha256 -ne $after -or @(Get-SaveArchives).Count -ne 1){throw 'decline failed'}
$script:allowRestore=$true
Invoke-Click 'Restore'
if ((Measure-SavePair $saveLive -Verify).Sha256 -ne $before -or @(Get-SaveArchives).Count -ne 2){throw 'restore failed'}
Set-Filter 'Automatic'
if ($script:archiveFilter -ne 'Automatic'){throw 'filter failed'}
Invoke-Click 'Restore'
if ((Measure-SavePair $saveLive -Verify).Sha256 -ne $after){throw 'undo failed'}
Set-Filter 'Manual'
Invoke-Click 'Refresh'
if ((Get-SaveArchives | Where-Object Automatic).Count -ne 2){throw 'backups missing'}
if ($script:archiveFilter -ne 'Manual'){throw 'manual filter reset'}
$ui.Search.Text='City drive'
if (!(Find-Widget $ui.Content ([Windows.Controls.Button]) 'Rename')){throw 'title search failed'}
$ui.Search.Text=''
$nav=$ui.Nav.Children | Where-Object Tag -eq 'Play'
$nav.IsChecked=$true
if (!$ui.Search.IsEnabled -or $ui.SearchHint.Text -ne 'Search all options'){throw 'search not reset'}
$ui.Search.Text='save manager'
Invoke-Click 'Open'
if ($ui.Title.Text -ne 'Save Manager'){throw 'settings search shortcut failed'}
# Exercise paging without duplicating a potentially large real profile on disk.
Set-Filter 'All'
$script:archiveIndex = @(1..17 | ForEach-Object {
    $sample = $entries[0].PSObject.Copy()
    $sample.Name = "Sample number $_"
    $sample
})
Render
Invoke-Click 'Next'
if ($script:archivePage -ne 1) {throw 'second page failed'}
Invoke-Click 'Previous'
Invoke-Click 'Next'
$ui.Search.Text='Sample number 17'
if ($script:archivePage -ne 0 -or !(Find-Widget $ui.Content ([Windows.Controls.Button]) 'Rename')) {throw 'search across pages failed'}
'PASS create, edit, cancel, search, restore confirmation paths, backup, undo, navigation and pagination'
