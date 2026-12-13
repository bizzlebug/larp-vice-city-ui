# Save Manager page for the standard and story-mode launchers. Archive edits are
# committed by the buttons on this page, independently of the settings footer.
$script:archiveEditor = $null
$script:archiveNotice = ''
$script:archiveFilter = 'All'
$script:archivePage = 0
$script:archiveSearch = ''
$script:archiveIndex = $null

function Format-SaveStamp($iso) {
    if (!$iso) { return 'Unknown date' }
    try { ([DateTimeOffset]::Parse([string]$iso)).ToLocalTime().ToString('d MMM yyyy, HH:mm:ss') }
    catch { 'Unknown date' }
}
function Format-SaveSize([long]$bytes) {
    if ($bytes -ge 1GB) { return ('{0:0.00} GB' -f ($bytes / 1GB)) }
    if ($bytes -ge 1MB) { return ('{0:0.0} MB' -f ($bytes / 1MB)) }
    if ($bytes -ge 1KB) { return ('{0:0} KB' -f ($bytes / 1KB)) }
    "$bytes B"
}
function Format-SaveDetails($item) {
    $parts = @()
    if ($item.Slots) { $parts += ($item.Slots -join ', ') }
    $parts += $(if ($item.Files -eq 1) { '1 file' } else { "$($item.Files) files" })
    $parts += Format-SaveSize $item.Bytes
    $parts -join $dot
}
function New-ArchiveAction($caption, $item, [scriptblock]$action) {
    $btn = Btn $caption $item $action
    $btn.Background = $accent
    $btn.BorderBrush = $accent
    $btn.Foreground = Brush '#171124'
    $btn.FontWeight = 'SemiBold'
    $btn.MinHeight = 38
    $btn
}
function Add-ArchiveMessage([string]$message, $colour) {
    $t = Text $message 14 $colour 'Medium'
    $t.Margin = '0,8,0,12'
    [void]$ui.Content.Children.Add($t)
}
function Reset-ArchiveView([string]$message = '') {
    $script:archiveEditor = $null
    $script:archiveNotice = $message
    $script:archivePage = 0
    $script:archiveIndex = $null
    $script:archiveFilter = 'All'
    if ($ui.Search.Text) { $ui.Search.Text = '' } else { Render }
}
function Start-ArchiveEditor($item) {
    $script:archiveNotice = ''
    $script:archiveEditor = @{
        Item = $item
        Name = $(if ($item) { $item.Name } else { 'Playthrough - ' + (Get-Date -Format 'dd MMM yyyy, HH-mm') })
        Notes = $(if ($item) { $item.Notes } else { '' })
    }
    Render
    [void]$script:archiveEditor.NameBox.Focus()
    $script:archiveEditor.NameBox.SelectAll()
}
function Submit-ArchiveEditor {
    $draft = $script:archiveEditor
    $title = $draft.Name.Trim()
    if (!$title) { $draft.Error.Text = 'Enter a name for this archive.'; return }
    try {
        $win.Cursor = [Windows.Input.Cursors]::Wait
        if ($draft.Item) {
            $result = Rename-SaveArchive -Id $draft.Item.Id -Name $title -Notes $draft.Notes
            $notice = 'Updated "' + $result.Name + '". The saved game files are unchanged.'
        } else {
            $result = New-SaveArchive -Name $title -Notes $draft.Notes
            $notice = 'Archived "' + $result.Name + '". Your current game is unchanged.'
        }
    } catch {
        $draft.Error.Text = $_.Exception.Message
        return
    } finally { $win.ClearValue([Windows.FrameworkElement]::CursorProperty) }
    Reset-ArchiveView $notice
}
function Confirm-ArchiveRestore($item) {
    $when = Format-SaveStamp $item.CreatedUtc
    $msg = "Restore ""$($item.Name)"" from $when?" + [Environment]::NewLine + [Environment]::NewLine +
        "This replaces all current save slots and profile storage. Save Manager will back up your current files first. You can restore that automatic backup to undo this change."
    [Windows.MessageBox]::Show($win,$msg,'Restore all saves','YesNo','Warning','No') -eq 'Yes'
}
function Invoke-ArchiveRestore($item) {
    if (!(Confirm-ArchiveRestore $item)) { return }
    try {
        $win.Cursor = [Windows.Input.Cursors]::Wait
        $undo = Restore-SaveArchive -Id $item.Id
        $notice = 'Restored "' + $item.Name + '".'
        if ($undo) { $notice += ' To undo this, restore "' + $undo.Name + '" under Automatic.' }
    } catch {
        $notice = 'Restore stopped. ' + $_.Exception.Message
        $script:archiveIndex = $null
        if ($Shot) { throw }
        Say $notice
        Render
        return
    } finally { $win.ClearValue([Windows.FrameworkElement]::CursorProperty) }
    Reset-ArchiveView $notice
}
function Show-ArchiveEditor {
    $draft = $script:archiveEditor
    $new = !$draft.Item
    $c = $ui.Content
    $heading = if ($new) { 'Archive current saves' } else { 'Rename archive and edit notes' }
    $sub = if ($new) { 'This copies every slot and the matching profile storage. Give this point in your playthrough a name you will recognise.' }
           else { 'Archived ' + (Format-SaveStamp $draft.Item.CreatedUtc) + $dot + (Format-SaveDetails $draft.Item) }
    $h = Text $heading 20 $ink 'SemiBold'
    $h.Margin = '0,10,0,6'
    [void]$c.Children.Add($h)
    [void]$c.Children.Add((Text $sub 14 $muted))
    [void]$c.Children.Add((Heading 'Archive name'))
    $box = New-Object Windows.Controls.TextBox
    $box.Style = $win.Resources['Box']
    $box.Text = $draft.Name
    $box.MaxLength = 100
    $box.MinHeight = 44
    $box.FontSize = 16
    $box.Add_TextChanged({ param($sender,$event) $script:archiveEditor.Name = $sender.Text })
    [Windows.Automation.AutomationProperties]::SetName($box,'Archive name')
    $draft.NameBox = $box
    [void]$c.Children.Add($box)
    $tip = Text 'Up to 100 characters. For example, "Downtown - before the boat mission".' 13 $muted
    $tip.Margin = '0,6,0,0'
    [void]$c.Children.Add($tip)
    [void]$c.Children.Add((Heading 'Notes (optional)'))
    $notes = New-Object Windows.Controls.TextBox
    $notes.Style = $win.Resources['Box']
    $notes.Text = $draft.Notes
    $notes.MaxLength = 1000
    $notes.TextWrapping = 'Wrap'
    $notes.AcceptsReturn = $true
    $notes.VerticalScrollBarVisibility = 'Auto'
    $notes.Padding = '12,10'
    $notes.MinHeight = 112
    $notes.MaxHeight = 172
    $notes.Add_TextChanged({ param($sender,$event) $script:archiveEditor.Notes = $sender.Text })
    [Windows.Automation.AutomationProperties]::SetName($notes,'Archive notes')
    $draft.NotesBox = $notes
    [void]$c.Children.Add($notes)
    $tip = Text 'Add a mission, location, character, progress or test settings. Search finds text in names and notes. Up to 1,000 characters.' 13 $muted
    $tip.Margin = '0,6,0,0'
    [void]$c.Children.Add($tip)
    $draft.Error = Text '' 14 (Brush '#FFB67A')
    $draft.Error.Margin = '0,12,0,0'
    [void]$c.Children.Add($draft.Error)
    $actions = New-Object Windows.Controls.StackPanel
    $actions.Orientation = 'Horizontal'
    $actions.HorizontalAlignment = 'Right'
    $actions.Margin = '0,12,0,0'
    $cancel = Btn 'Cancel' $null { $script:archiveEditor = $null; Render }
    $cancel.Margin = '0,0,10,0'
    $label = if ($new) { 'Create archive' } else { 'Save changes' }
    $submit = New-ArchiveAction $label $null { Submit-ArchiveEditor }
    [void]$actions.Children.Add($cancel)
    [void]$actions.Children.Add($submit)
    [void]$c.Children.Add($actions)
}
function Show-ArchiveRow($item, $blocked) {
    $info = New-Object Windows.Controls.StackPanel
    $buttons = New-Object Windows.Controls.StackPanel
    $buttons.Orientation = 'Horizontal'
    $title = Text $item.Name 16 $ink 'SemiBold'
    [void]$info.Children.Add($title)
    if ($item.Error) {
        [void]$info.Children.Add((Text $item.Error 13 (Brush '#FFB67A')))
    } else {
        $kind = if ($item.Automatic) { 'Automatic backup' } else { 'Manual archive' }
        $colour = if ($item.Automatic) { Brush '#FDC289' } else { Brush '#8FE4DF' }
        $stamp = Text ($kind + $dot + (Format-SaveStamp $item.CreatedUtc)) 13 $colour
        $stamp.Margin = '0,4,0,2'
        [void]$info.Children.Add($stamp)
        if ($item.Notes) {
            $notes = Text $item.Notes 14 $ink
            $notes.Margin = '0,5,0,3'
            [void]$info.Children.Add($notes)
        }
        $detail = Text (Format-SaveDetails $item) 13 $muted
        $detail.ToolTip = 'Last save update: ' + (Format-SaveStamp $item.LastWriteUtc) + [Environment]::NewLine + 'Archive ID: ' + $item.Id
        [void]$info.Children.Add($detail)
        $edit = Btn 'Rename' $item { param($sender,$event) Start-ArchiveEditor $sender.Tag }
        $edit.ToolTip = 'Rename this archive or change its notes'
        $edit.Margin = '0,0,8,0'
        $restore = Btn 'Restore' $item { param($sender,$event) Invoke-ArchiveRestore $sender.Tag }
        $restore.Foreground = $accent
        $restore.ToolTip = 'Back up current progress and restore this archive'
        $edit.IsEnabled = $restore.IsEnabled = !$blocked
        [void]$buttons.Children.Add($edit)
        [void]$buttons.Children.Add($restore)
    }
    [void]$ui.Content.Children.Add((Frame-Row $info $buttons '0,16'))
}

function Show-SaveManager([string]$query) {
    if ($script:archiveEditor) { Show-ArchiveEditor; return }
    $c = $ui.Content
    $blocked = Get-SaveBlocker
    $live = $null
    if (!$blocked) {
        try { $live = Get-LiveSaveInfo }
        catch { $blocked = $_.Exception.Message }
    }
    if ($script:archiveNotice) { Add-ArchiveMessage $script:archiveNotice (Brush '#8FE4DF') }
    $details = New-Object Windows.Controls.StackPanel
    $headline = if ($blocked) { 'Archive actions paused' } elseif ($live -and $live.LastWriteUtc) { 'Current saves' } else { 'No current saves found' }
    [void]$details.Children.Add((Text $headline 18 $accent 'SemiBold'))
    if ($blocked) {
        $summary = $blocked
    } elseif ($live -and $live.LastWriteUtc) {
        $summary = 'Last updated ' + (Format-SaveStamp $live.LastWriteUtc) + $dot + (Format-SaveDetails $live)
    } else {
        $summary = 'Save in the game and close it, then refresh this page. You can also restore a previous archive.'
    }
    $sub = Text $summary 13 $muted
    $sub.Margin = '0,5,0,0'
    [void]$details.Children.Add($sub)
    $start = New-ArchiveAction '+ New archive' $null { Start-ArchiveEditor $null }
    $start.IsEnabled = [bool](!$blocked -and $live -and $live.LastWriteUtc)
    $panel = Frame-Row $details $start '18,16'
    $panel.Background = Brush '#302039'; $panel.BorderBrush = Brush '#5D3357'
    $panel.BorderThickness = '1'; $panel.CornerRadius = '8'; $panel.Margin = '0,0,0,16'
    [void]$c.Children.Add($panel)

    $bar = New-Object Windows.Controls.DockPanel
    $bar.LastChildFill = $false
    $refresh = Btn 'Refresh' $null { $script:archiveIndex = $null; $script:archiveNotice = ''; Render } -Small
    [Windows.Controls.DockPanel]::SetDock($refresh, 'Right')
    [void]$bar.Children.Add($refresh)
    $explore = Btn 'Open folder' $null {
        try {
            if ((Test-SavePath $saveHome) -and (Test-SavePath $saveLibrary)) {
                Start-Process -FilePath 'explorer.exe' -ArgumentList ('"' + $saveLibrary + '"')
            }
        } catch { Say $_.Exception.Message }
    } -Small
    $explore.Margin = '0,0,8,0'
    $explore.IsEnabled = [IO.Directory]::Exists($saveLibrary)
    $explore.ToolTip = $saveLibrary
    [Windows.Controls.DockPanel]::SetDock($explore, 'Right')
    [void]$bar.Children.Add($explore)
    $filter = Segs @(@('All','All'),@('Manual','Manual'),@('Automatic','Automatic')) $script:archiveFilter {
        param($sender,$event) $script:archiveFilter = $sender.Tag; $script:archivePage = 0; Render
    }
    [void]$bar.Children.Add($filter)
    [void]$c.Children.Add($bar)
    try {
        if ($null -eq $script:archiveIndex) { $script:archiveIndex = @(Get-SaveArchives) }
    } catch { Add-ArchiveMessage $_.Exception.Message (Brush '#FFB67A'); return }
    if ($query -ne $script:archiveSearch) { $script:archivePage = 0; $script:archiveSearch = $query }
    $results = @($script:archiveIndex | Where-Object {
        if ($script:archiveFilter -eq 'Manual' -and $_.Automatic) { return $false }
        if ($script:archiveFilter -eq 'Automatic' -and !$_.Automatic) { return $false }
        if (!$query) { return $true }
        $terms = @($_.Name, $_.Notes, ($_.Slots -join ' '), (Format-SaveStamp $_.CreatedUtc), $_.Id) -join ' '
        $terms.IndexOf($query, [StringComparison]::OrdinalIgnoreCase) -ge 0
    })
    $count = $results.Count
    if (!$count) {
        if (!$script:archiveIndex.Count) {
            $head = 'Keep a named copy of your progress'
            $body = 'Choose New archive before a mission or a test. Give it a name and add notes so you can find it later. Restoring an archive replaces every slot together and backs up the current progress first.'
        } else {
            $head = 'No matching archives'
            $body = 'Try a different name, note or save ID, or select All to include automatic backups.'
        }
        $empty = New-Object Windows.Controls.StackPanel
        $empty.Margin = '28,46,28,30'
        $empty.MaxWidth = 540
        $h = Text $head 18 $ink 'SemiBold'; $h.TextAlignment = 'Center'
        $help = Text $body 14 $muted; $help.TextAlignment = 'Center'; $help.Margin = '0,10,0,0'
        [void]$empty.Children.Add($h); [void]$empty.Children.Add($help); [void]$c.Children.Add($empty)
        return
    }
    $pageSize = 12
    $pages = [int][Math]::Ceiling($count / $pageSize)
    $script:archivePage = [Math]::Min($script:archivePage, $pages - 1)
    $first = $pageSize * $script:archivePage
    $end = [Math]::Min($count, ($first + $pageSize))
    $label = if ($count -eq 1) { '1 archive' } else { "$count archives" }
    if ($pages -gt 1) { $label += $dot + "Showing $($first+1) to $end" }
    [void]$c.Children.Add((Heading ($label + $dot + 'Newest first')))
    for ($i=$first; $i -lt $end; $i++) { Show-ArchiveRow $results[$i] $blocked }
    if ($pages -gt 1) {
        $go = New-Object Windows.Controls.StackPanel
        $go.Orientation = 'Horizontal'; $go.HorizontalAlignment = 'Right'
        $prev = Btn 'Previous' $null { $script:archivePage--; Render }
        $next = Btn 'Next' $null { $script:archivePage++; Render }
        $prev.IsEnabled = $first -gt 0; $next.IsEnabled = $end -lt $count; $prev.Margin = '0,0,8,0'
        [void]$go.Children.Add($prev); [void]$go.Children.Add($next); [void]$c.Children.Add($go)
    }
}
