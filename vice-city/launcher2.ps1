# Modified 2026-12-13: Vice City theme and keyboard editor. GPL-3.0. Based on iceboerg00/larp-amd amd-4.7.4.
# The new launcher window (WPF, Windows PowerShell 5.1): the Play page, the benchmark, every option of the
# in-game menu (F10), the keys, the fixes of options.ini and the tools, with a search over all options.
# The options and their values come from launcher-options.json beside this file, made from the game's
# settings table (optionen-bauen.py), so the launcher offers what F10 offers. The files written are
# data\7952987A\settings.ini, options.ini, controls.ini, game-dir.txt and launcher.ini (the console on its
# first line, then the launcher's own `key = value` lines, which launch2.ps1 reads).
#   -NoStart        Play saves and closes without starting the game
#   -OpenOn <page>  opens on that page (after a benchmark the launcher opens itself again, on Benchmark)
#   -Start          no window: runs the start script (its switches in -StartArgs, without their dashes and
#                   separated by commas), what it says goes to logs\launch.log; -BackTo <page> opens the
#                   launcher on that page afterwards. This is how the window starts the game, so that no
#                   console window opens.
#   -Shot <png>     renders the window to a picture and closes (for checking the layout); -ShotTab names the
#                   page, -ShotSearch a search, -ShotDo an action: changes | settings | first | building | changespage (clicks through the list of
#                   changes and writes what came of it to <png>.txt)
#   -TestSet <list> sets `src:key=value;...` as a click would, saves and exits without a window
#   -UpdateFrom <url> asks that address for the newest release in place of GitHub's (for tests); -TestUpdate
#                   prints what "Check for updates" would offer and exits
param([string]$Root = (Split-Path -Parent $PSScriptRoot), [switch]$NoStart, [string]$Shot = '', [string]$ShotTab = 'Play', [string]$ShotSearch = '', [string]$ShotDo = '', [string]$TestSet = '', [string]$UpdateFrom = '', [switch]$TestUpdate, [string]$OpenOn = '', [switch]$Start, [string]$StartArgs = '', [string]$BackTo = '')
$ErrorActionPreference = 'Stop'
if ($Start) {
    $logDir = Join-Path $Root 'logs'; if (-not (Test-Path $logDir)) { [void](New-Item -ItemType Directory -Path $logDir) }
    $said = Join-Path $logDir 'launch.log'
    $more = @($StartArgs -split ',' | Where-Object { $_ } | ForEach-Object { if ($_ -match '^\d+$') { $_ } else { "-$_" } })
    $ErrorActionPreference = 'Continue'
    & powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $PSScriptRoot 'vice-launch.ps1') @more *>&1 | ForEach-Object { "$_" } | Out-File -FilePath $said -Encoding utf8
    $ErrorActionPreference = 'Stop'
    # the start script ends with an `exit <code>` line once larp ran; without one it stopped before, and why is in its last lines
    $lines = @(Get-Content $said -ErrorAction SilentlyContinue)
    if (-not ($lines -match '^exit -?\d+')) {
        Add-Type -AssemblyName PresentationFramework
        $last = (@($lines | Where-Object { "$_".Trim() } | Select-Object -Last 6) -join "`n")
        [void][Windows.MessageBox]::Show("The start did not get as far as the game.`n`n$last`n`nAll of it: $said", 'larp-amd', 'OK', 'Warning')
    }
    if ($BackTo) { Start-Process powershell -WindowStyle Hidden -ArgumentList "-NoProfile -ExecutionPolicy Bypass -STA -File `"$PSCommandPath`" -Root `"$($Root.TrimEnd('\'))`" -OpenOn $BackTo" }
    return
}
# the launcher speaks English: its numbers and dates are written the same on every PC (30.2, not 30,2)
[Threading.Thread]::CurrentThread.CurrentCulture = [Globalization.CultureInfo]::InvariantCulture
Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase, System.Windows.Forms, System.IO.Compression, System.IO.Compression.FileSystem
# drawn by the processor, not the card: a window drawn by the card stayed empty on a PC whose card was in a bad way
# (seen once here, with a plain test window too), and this window has nothing a card is needed for
[Windows.Media.RenderOptions]::ProcessRenderMode = 'SoftwareOnly'
Add-Type -Namespace LarpLauncher3 -Name Native -UsingNamespace System.IO, System.Threading.Tasks -MemberDefinition @'
[DllImport("kernel32.dll")] public static extern System.IntPtr GetConsoleWindow();
[DllImport("user32.dll")] public static extern bool ShowWindow(System.IntPtr window, int show);
[DllImport("user32.dll")] public static extern uint MapVirtualKeyW(uint code, uint kind);
// A folder's size in bytes, off the window's thread (a shader cache has many thousand files).
public static long DirSize(string path) {
    long sum = 0;
    try { foreach (string f in Directory.EnumerateFiles(path, "*", SearchOption.AllDirectories)) { try { sum += new FileInfo(f).Length; } catch { } } } catch { }
    return sum;
}
public static Task<long> DirSizeAsync(string path) { return Task.Run(() => DirSize(path)); }
'@
if (-not $Shot) { [void][LarpLauncher3.Native]::ShowWindow([LarpLauncher3.Native]::GetConsoleWindow(), 0) }

$ini = Join-Path $Root 'options.ini'
$state = Join-Path $Root 'launcher.ini'
$settingsFile = Join-Path $Root 'data\7952987A\settings.ini'
$gameDirFile = Join-Path $Root 'game-dir.txt'
$controlsFile = Join-Path $Root 'controls.ini'
# Same local search order as gameinput/mouse.rs. An empty file is a valid profile.
$controlPaths = @($controlsFile, (Join-Path $Root 'data\7952987A\controls.ini'), (Join-Path $Root 'bin\controls.ini'))
$benchDir = Join-Path $Root 'data\benchmark'
# the routes given with the package, beside larp.exe; one of the data folder with the same number is played in its place
$givenDir = Join-Path $PSScriptRoot 'benchmark'
$logsDir = Join-Path $Root 'logs'
$utf8 = New-Object System.Text.UTF8Encoding($false)
. (Join-Path $PSScriptRoot 'save-manager.ps1')
. (Join-Path $PSScriptRoot 'save-manager-ui.ps1')
# the start script: launch2.ps1 where it is beside this file (it knows the launcher's own options, the
# benchmark's start and the shaders built ahead), else the package's launch.ps1
$launch = Join-Path $PSScriptRoot 'vice-launch.ps1'
if (-not (Test-Path $launch)) { $launch = Join-Path $PSScriptRoot 'launch.ps1' }
$launchKnows = (Test-Path $launch) -and ((Get-Content $launch -Raw) -match 'BenchRuns')

# --- the files: single `key = value` lines, everything else kept ---
function Read-Ini([string]$path, [string]$comment = '[;#]', [bool]$lower = $false) {
    $o = @{}
    if (Test-Path $path) {
        foreach ($line in [IO.File]::ReadAllLines($path)) {
            $t = ($line -replace "^$([char]0xFEFF)", '' -replace "$comment.*$", '').Trim()
            if (-not $t -or $t.StartsWith('[') -or $t -notmatch '=') { continue }
            $k, $v = $t -split '=', 2 | ForEach-Object { $_.Trim() }
            $o[$k.ToLowerInvariant()] = $(if ($lower) { $v.ToLowerInvariant() } else { $v })
        }
    }
    $o
}
function Write-Ini([string]$path, [System.Collections.IDictionary]$values, [string]$section = '') {
    $lines = [System.Collections.Generic.List[string]]::new()
    if (Test-Path $path) { $lines.AddRange([string[]][IO.File]::ReadAllLines($path)) }
    if ($section -and $lines.Count -eq 0) { $lines.Add($section) }
    foreach ($k in $values.Keys) {
        $set = "$k = $($values[$k])"
        $at = -1
        for ($i = 0; $i -lt $lines.Count; $i++) { if ($lines[$i] -match "^\s*$([regex]::Escape($k))\s*=") { $at = $i; break } }
        if ($at -ge 0) { $lines[$at] = $set; continue }
        $under = -1
        if ($section) { for ($i = 0; $i -lt $lines.Count; $i++) { if ($lines[$i].Trim() -eq $section) { $under = $i; break } } }
        if ($under -ge 0) { $lines.Insert($under + 1, $set) } else { $lines.Add($set) }
    }
    New-Item -ItemType Directory -Force (Split-Path $path) | Out-Null
    [IO.File]::WriteAllLines($path, [string[]]$lines, $utf8)
}
# launcher.ini: the console (x or s) on its first line, then the launcher's own options
function Read-Launcher {
    $o = @{ console = 'x' }
    if (Test-Path $state) {
        $all = @(Get-Content $state)
        if ($all.Count -and $all[0].Trim() -in 'x', 's') { $o.console = $all[0].Trim() }
        foreach ($line in ($all | Select-Object -Skip 1)) { if ($line -match '^\s*([a-z_]+)\s*=\s*(.*?)\s*$') { $o[$Matches[1]] = $Matches[2] } }
    }
    $o
}
function Write-Launcher([System.Collections.IDictionary]$values) {
    $now = Read-Launcher
    foreach ($k in $values.Keys) { $now[$k] = $values[$k] }
    $lines = @($now.console) + @($now.Keys | Where-Object { $_ -ne 'console' } | Sort-Object | ForEach-Object { "$_ = $($now[$_])" })
    [IO.File]::WriteAllLines($state, [string[]]$lines, $utf8)
}

# --- this PC, for the Play page and the system info ---
$card = try {
    $all = @(Get-CimInstance Win32_VideoController | Where-Object { $_.Name -notmatch 'Basic|Virtual|Remote' })
    $builtIn = '^(AMD )?Radeon\(TM\) Graphics$|^AMD Radeon Graphics$|Vega [0-9]+ Graphics|Intel\(R\) (UHD|HD|Iris)|^Intel\(R\) Graphics'
    $dedicated = @($all | Where-Object { $_.Name -notmatch $builtIn })
    if ($dedicated.Count -gt 0) { $dedicated | Select-Object -First 1 } else { $all | Select-Object -First 1 }
} catch { $null }
$gpu = if ($card) { $card.Name } else { 'unknown' }
$driver = if ($card) { $card.DriverVersion } else { '' }
# the card's memory: the registry's 64-bit figure (Win32_VideoController's stops at 4 GB)
$vram = 0
try {
    foreach ($k in Get-ChildItem 'HKLM:\SYSTEM\CurrentControlSet\Control\Class\{4d36e968-e325-11ce-bfc1-08002be10318}' -ErrorAction SilentlyContinue) {
        $p = Get-ItemProperty $k.PSPath -ErrorAction SilentlyContinue
        if ($p -and $p.DriverDesc -eq $gpu -and $p.'HardwareInformation.qwMemorySize') { $vram = [math]::Round($p.'HardwareInformation.qwMemorySize' / 1GB) }
    }
} catch { }
$cpu = try { Get-CimInstance Win32_Processor | Select-Object -First 1 } catch { $null }
$ram = try { [math]::Round((Get-CimInstance Win32_ComputerSystem).TotalPhysicalMemory / 1GB) } catch { 0 }
# AMD 4.7.4 only warns when the page file cannot grow and commit capacity is low.
$commitGb = try { [math]::Round((Get-CimInstance Win32_OperatingSystem).TotalVirtualMemorySize / 1MB) } catch { 0 }
$pageFixed = $false
try {
    if (-not (Get-CimInstance Win32_ComputerSystem).AutomaticManagedPagefile) {
        $pf = @(Get-CimInstance Win32_PageFileSetting)
        $pageFixed = ($pf.Count -eq 0) -or (@($pf | Where-Object { $_.MaximumSize -gt 0 }).Count -eq $pf.Count)
    }
} catch { }
$memoryShort = $pageFixed -and $commitGb -gt 0 -and $commitGb -lt 56
$vendor = if ($gpu -match 'NVIDIA|GeForce|RTX|GTX') { 'nvidia' } elseif ($gpu -match 'AMD|Radeon') { 'amd' } elseif ($gpu -match 'Intel|Arc') { 'intel' } else { 'other' }
function For-Card($r) { -not $r.soon -and (-not $r.card -or $r.card -eq $vendor) -and ($r.src -ne 'launcher' -or $launchKnows) }

# --- the options and what the files say now ---
$data = Get-Content (Join-Path $PSScriptRoot 'launcher-options.json') -Raw -Encoding UTF8 | ConvertFrom-Json
function Camera-Option($key, $label, $hint, $default) {
    [pscustomobject]@{
        k=$key; src='launcher'; l=$label; a=$hint; dflt=$default
        c=@('off','on'); restart=$true
    }
}
# Stock AMD supplies HDR10 and paper white through launcher-options.json.
foreach ($tab in $data.tabs) {
    foreach ($section in $tab.sections) {
        foreach ($row in $section.rows) {
            if ($row.src -eq 'options' -and $row.k -eq 'gpu_debug') {
                $row.a = 'Collect extra GPU crash details (DRED). This can affect performance. Turn on when collecting crash logs, or compare the same benchmark with it off.'
                $row.restart = $true
            }
            if ($row.src -eq 'options' -and $row.k -eq 'compile_threads') {
                $row.c = @('max','default','4','2')
                $row.a = 'If pipeline preparation stalls near the end, try 4 or 2 threads on the next launch. Fewer threads can slow a full build.'
                $row.restart = $true
            }
        }
    }
}
# Register the same rows for the tab, search, saved changes and reset. The
# launch script applies them per process without editing the game's profile.
$expTab = [pscustomobject]@{
    name = 'Experimental'; hidden = $true
    sections = @(
        [pscustomobject]@{
            name='Performance'; rows=@(
                (Camera-Option 'exp_balanced' 'N8 performance profile' 'Tested on Ryzen 7 9800X3D and RX 9070 XT. Keeps graphics settings unchanged. Turn off to use normal scheduling. Advanced switches can override this profile. Restart the game to apply.' 'on')
            )
        }
        [pscustomobject]@{
            name='Low latency'; rows=@(
                [pscustomobject]@{
                    src='launcher'; k='exp_latency'; l='Frame generation latency'
                    c=@('default','proxy','amd','amd4','amd31','xell'); dflt='default'; restart=$true
                    names=[pscustomobject]@{ default='Use saved settings'; proxy='FSR saved version (control)'; amd='Anti-Lag 2 + saved FSR'; amd4='Anti-Lag 2 + FSR 4 (experimental)'; amd31='Anti-Lag 2 + FSR 3.1'; xell='XeLL + XeSS' }
                    a='Select one mode for 2x frame generation. Saved FSR follows the FG version setting (Auto uses 3.1). FSR 4 may cause device removal. Set HUD in frame generation to left out. FSR 4 may lack car motion fixes. XeLL uses XeSS FG and downloads the Intel runtime once. Keep upscaling enabled. Disable MVFG first. Restart to apply.'
                }
            )
        }
        [pscustomobject]@{
            name='Game menus'; rows=@(
                (Camera-Option 'exp_menu_pointer' 'Mouse menu controls' 'Hover to highlight, click to select and use the wheel to move. Click or drag sliders. Moving the mouse after closing a menu returns control to the game.' 'off')
                (Camera-Option 'exp_native_settings' 'Native game settings' 'Rebind keys in Settings > Controller and adjust graphics in Settings > Display. After rebinding, some button prompts may need a restart to show the new keys.' 'off')
            )
        }
        [pscustomobject]@{
            name='DualSense'; rows=@(
                (Camera-Option 'exp_ds_speaker' 'DualSense speaker' 'Try phone tones on the controller over USB. Keep haptics on and press a controller button to activate. Keyboard or mouse use pauses speaker audio and vibration.' 'off')
                [pscustomobject]@{
                    src='launcher'; k='exp_ds_speaker_db'; l='Controller speaker volume'
                    a='Start at 0 dB. If audio is faint or breaks up, disable the DualSense in SignalRGB before increasing the volume. Boosting loud sounds can distort them.'
                    c=@('-12','0','6','12'); dflt='0'; restart=$true
                    names=[pscustomobject]@{ '-12'='-12 dB'; '0'='0 dB'; '6'='+6 dB'; '12'='+12 dB' }
                }
                (Camera-Option 'exp_ds_police_radio' 'Police radio on controller' 'Send police radio audio to the DualSense speaker while the controller is active.' 'off')
            )
        }
        [pscustomobject]@{
            name='Story mode and rendering'; rows=@(
                (Camera-Option 'exp_trainer' 'Story trainer · Insert' 'ViceMenu with ViceHook. Downloads the verified trainer pack if needed. Use a separate save. Turn off Spotify, Leonida and OtterRR. Skipped in benchmarks.' 'off')
                (Camera-Option 'exp_otter' 'OtterRR · local bridge only' 'Experimental. Standard builds cannot run this. Requires the OtterRR D3D12 runtime, supported local weights and FSR upscaling. Downloads OtterRR 2.0.1 on first Play. Mods disabled by default. Skipped in benchmarks.' 'off')
                (Camera-Option 'exp_otter_mods' 'Allow mods with OtterRR' 'Experimental. Loads all installed DLL and ASI mods when OtterRR is on, overriding NO_MODS. Only use trusted mods. Keep Trainer, Spotify and Leonida off.' 'off')
            )
        }
        [pscustomobject]@{
            name='Map'; rows=@(
                (Camera-Option 'exp_leonida' 'Leonida Map Tracker' 'Downloads Leonida 1.18 and ViceHook 0.10.0 for story mode. Open the pause map for setup and press N for filters. Off keeps your map data. Skipped in benchmarks.' 'off')
            )
        }
        [pscustomobject]@{
            name='Music'; rows=@(
                (Camera-Option 'exp_spotify' 'Spotify Radio' 'Download and verify c4k3ss Spotify Radio v0.3.3-rc.1 from GitHub on first Play. Open Spotify desktop first. Captures Spotify audio and controls playback. Standard play only. Restart to apply.' 'off')
            )
        }
        [pscustomobject]@{
            name='Audio'; rows=@(
                (Camera-Option 'exp_audio_offload' 'Asynchronous audio processing' 'Try this for crackling during traffic or radio playback. Moves decoding and reverb to worker threads. Turn on to adjust the defaults.' 'on')
                [pscustomobject]@{
                    src='launcher'; k='exp_apu_threads'; l='Audio decoding threads'
                    a='Workers for Opus decoding and sample rate conversion. Start with 4.'
                    c=@('1','2','4','6','8'); dflt='4'; restart=$true
                }
                [pscustomobject]@{
                    src='launcher'; k='exp_dsp_threads'; l='Reverb processing threads'
                    a='Workers for audio effects. Start with 2. Your existing reverb and volume settings still apply.'
                    c=@('1','2','3','4'); dflt='2'; restart=$true
                }
                [pscustomobject]@{
                    src='launcher'; k='exp_audio_buffer'; l='Audio buffer'
                    a='Start at 60 ms. A larger buffer can smooth out brief pauses but may add audio delay.'
                    c=@('20','40','60','80','100','120'); dflt='60'; restart=$true
                    names=[pscustomobject]@{ '20'='20 ms'; '40'='40 ms'; '60'='60 ms'; '80'='80 ms'; '100'='100 ms'; '120'='120 ms' }
                }
            )
        }
        [pscustomobject]@{
            name='Rendering'; rows=@(
                (Camera-Option 'exp_window_cull_order' 'Night window flicker fix' 'Keep building windows lit consistently at night. Compare the same skyline while slowly moving the camera.' 'on')
                (Camera-Option 'exp_indirect_draw_budget' 'Pipeline stutter reduction' 'Limit waits for eligible draws while driving. Uses your Pipeline wait value, including Full. A new object may appear a frame late.' 'on')
            )
        }
        [pscustomobject]@{
            name='Frame generation'; rows=@(
                (Camera-Option 'exp_frame_pacing' 'Even frame pacing' 'Space generated frames more evenly when base FPS varies. Works with DLSS, MVFG and LARP-paced FSR. May add a small delay.' 'off')
                [pscustomobject]@{
                    src='launcher'; k='exp_mvfg'; l='Motion vector frame generation (MVFG)'
                    a='Temporarily replace your frame generator. Start with 2x and compare motion, ghosting and input lag. Requires FSR or DLSS upscaling.'
                    c=@('off','2','3','4'); dflt='off'; restart=$true
                    names=[pscustomobject]@{ off='Off'; '2'='2x'; '3'='3x'; '4'='4x' }
                }
            )
        }
    )
}
# Only master controls count as experiments. Keep the tuning values on reset.
$expPRs = @{
    exp_menu_pointer=1189; exp_native_settings=1189; exp_ds_speaker=1174; exp_audio_offload=1161
    exp_window_cull_order=1127; exp_indirect_draw_budget=1126; exp_frame_pacing=1103; exp_mvfg=1102
}
$expRows = @($expTab.sections | ForEach-Object { $_.rows } | Where-Object { $expPRs.ContainsKey($_.k) })
$topicIds = $expPRs.Clone()
$topicIds.prompts = 1191
foreach ($row in $expTab.sections.rows) {
    if (!$row.names -and $row.c -contains 'on' -and $row.c -contains 'off') { $row | Add-Member -NotePropertyName names -NotePropertyValue ([pscustomobject]@{off='Off';on='On'}) }
}
$data.tabs = @($data.tabs) + @($expTab)
$graphicsTab = $data.tabs | Where-Object name -eq 'Graphics'
$graphicsTab.sections = @(
    [pscustomobject]@{
        name='World'
        rows=@(
            Camera-Option 'weather_fix' 'Dynamic weather fix' 'Restore changing weather and seasonal cycles if the weather gets stuck. Uses the built-in 4.7.4 fix on supported game builds.' 'off'
        )
    }
    [pscustomobject]@{
        name='Camera effects'
        rows=@(
            Camera-Option 'speed_vignette' 'Speed vignette' 'Darken the edges at high speed. Turning this off also changes exposure metering while driving fast.' 'on'
            Camera-Option 'aim_vignette' 'Aim vignette' 'Darken the edges while aiming. Turning this off also changes exposure metering while aiming.' 'on'
        )
    }
) + $graphicsTab.sections
# Companion menu shortcuts are separate from the gameplay bindings in 4.7.4.
$classicKeys = @{
    keyboard_driving = '1'; vehicle_action = 'none'; flight_mouse = 'off'
    menu_back = 'ESC'; menu_prev_tab = 'Q'; menu_next_tab = 'E'
}
foreach ($p in $data.controlsClassic.PSObject.Properties) { $classicKeys[$p.Name] = [string]$p.Value }
$gtaKeys = $classicKeys.Clone()
$gtaKeys['cover'] = 'Q'
$gtaKeys['dpad_up'] = 'UP'
$gtaKeys['enter_vehicle'] = 'F'
$gtaKeys['flight_pitch_down'] = 'DOWN, NUM8'
$gtaKeys['flight_pitch_up'] = 'UP, NUM5'
$gtaKeys['flight_roll_left'] = 'LEFT, NUM4'
$gtaKeys['flight_roll_right'] = 'RIGHT, NUM6'
$gtaKeys['flight_throttle_down'] = 'S, NUMSUBTRACT'
$gtaKeys['flight_throttle_up'] = 'W, NUMADD'
$gtaKeys['flight_yaw_left'] = 'A, NUM7'
$gtaKeys['flight_yaw_right'] = 'D, NUM9'
$gtaKeys['horn'] = 'E'
$gtaKeys['interact'] = 'E'
$gtaKeys['jump'] = 'R'
$gtaKeys['radio_wheel'] = 'Q'
$gtaKeys['right_stick_drag'] = 'MOUSE5'
$gtaKeys['view'] = 'V, M'
$controlsTab = $data.tabs | Where-Object name -eq 'Controls'
$menuGroup = $controlsTab.sections | Where-Object { $_.name -like 'Keys for menus*' }
foreach ($item in @(
    @('confirm','Confirm','Accept a menu choice. Also sends A during gameplay.'),
    @('cancel','Cancel (B)','Additional Back key. Also sends B during gameplay.'),
    @('pause','Pause shortcut','Open the pause menu with an alternate key.'),
    @('map','Map / pause shortcut','The game chooses the page. On the map, move a stick to take the cursor back. Move the mouse two pixels or click to use it again.')
)) {
    $menuGroup.rows += [pscustomobject]@{
        k=$item[0]; l=$item[1]; a=$item[2]; src='controls'; c=@(); ph=$classicKeys[$item[0]]
        phModern=$(if ($item[0] -eq 'map') { 'M' } else { $classicKeys[$item[0]] })
    }
}
$controlsTab.sections += [pscustomobject]@{
    name = 'Menu shortcuts'
    rows = @(foreach ($item in @(
        @('menu_back','Menu back','Return to the previous page. Release the key before pressing it again to leave the menu.'),
        @('menu_prev_tab','Previous menu tab','Switch to the previous tab. This key keeps its usual action during gameplay.'),
        @('menu_next_tab','Next menu tab','Switch to the next tab. This key keeps its usual action during gameplay.')
    )) {
        [pscustomobject]@{ k=$item[0]; l=$item[1]; a=$item[2]; src='controls'; c=@(); ph=$classicKeys[$item[0]]; restart=$true }
    })
}
$hints = @{
    crouch = 'Sprint on foot. Sends the left stick click.'
    enter_vehicle = 'Enter or leave a vehicle. Also activates Y interactions.'
    focus = 'Activate the special ability by clicking both sticks together.'
    handbrake = 'Hold while driving. In the wheel, shops and cinematic camera this key uses its regular binding.'
    headlights = 'Tap to toggle the lights. Uses Xbox B by default and Xbox X on Pattern 2.'
    horn = 'Hold to sound the horn. With a horn key set on Pattern 2, the on-foot left stick key no longer honks.'
    interact = 'Use a D-pad Right interaction. For Y prompts, use the vehicle entry key.'
    jump = 'Melee or contextual X action. Reload depends on the game context.'
    left_stick_drag = 'Hold and move the mouse to operate the left stick in puzzles.'
    move_down = 'Move backwards on foot. Brake or reverse when driving.'
    move_up = 'Move forward on foot. Accelerate when driving.'
    radio_wheel = 'Hold Left Arrow while driving and point with the mouse. If Q closes early, use Left Arrow. This UI update keeps the 1.5.8 input runtime.'
    reload = 'Crouch or rest on foot. Also goes back in menus.'
    right_stick_drag = 'Hold and move the mouse to operate the right stick in puzzles.'
    sprint = 'Jump or climb on foot. Also confirms in menus.'
    walk = 'Hold while moving to walk slowly.'
}
foreach ($row in $controlsTab.sections.rows) {
    if ($row.src -ne 'controls') { continue }
    $row.ph = $classicKeys[$row.k]
    if ($hints.ContainsKey($row.k)) { $row.a = $hints[$row.k] }
    $row.l = $row.l -replace '^Melee \(X\)$','Melee / contextual action (X)'
    $row.l = $row.l -replace '^Sprint / Horn \(LS\)$','Sprint (LS)'
    $row.a = $row.a -replace ' Unbound by default.*$', ''
}
$vehicleGroup = $controlsTab.sections | Where-Object { $_.rows.k -contains 'headlights' }
$vehicleGroup.rows = @(
    [pscustomobject]@{
        src='controls'; k='keyboard_driving'; l='Keyboard driving'; ph='1'; phModern='0'; c=@('0','1'); restart=$true
        names=[pscustomobject]@{ '0'='Off'; '1'='On' }
        a='Use movement keys for gas and brake. Turn this on for Pattern 2 and vehicle bindings.'
    }
    [pscustomobject]@{
        src='controls'; k='vehicle_auto_center'; l='Driving camera recenter'; ph='1'; c=@('1','auto','0'); restart=$true
        names=[pscustomobject]@{ '1'='Game default'; auto='After 1.5 s'; '0'='Free look' }
        a='Choose After 1.5 s to recenter when the mouse rests. Press F8 to see the mode. Press it again within 3 seconds to change it.'
    }
    [pscustomobject]@{
        src='launcher'; k='vehicle_layout'; l='Vehicle layout'; dflt='default'; c=@('default','pattern2'); restart=$true
        names=[pscustomobject]@{ default='Default'; pattern2='Pattern 2' }
        a='Choose Pattern 2 if you use the second control layout in the game.'
        needs=@{ id='controls:keyboard_driving'; on=@('1'); why='Turn on Keyboard driving to use this layout.' }
    }
    [pscustomobject]@{
        src='controls'; k='vehicle_action'; l='Vehicle interaction (X)'; ph='none'; c=@(); restart=$true
        a='Extra X key for Pattern 2. Assigning Shift replaces lean while driving. The game chooses the action, which can include headlights.'
        needs=@{ id='launcher:vehicle_layout'; on=@('pattern2'); why='Available on Pattern 2 with Keyboard driving on.' }
    }
) + @($vehicleGroup.rows)
$gtaKeys['flight_mouse'] = 'on'
$flightGroup = $controlsTab.sections | Where-Object { $_.rows.k -contains 'flight_pitch_up' }
$flightGroup.rows = @([pscustomobject]@{
    src='controls'; k='flight_mouse'; l='Mouse flight'; ph='off'; c=@('off','on'); restart=$true
    a='In the pilot seat, pull back to climb and move sideways to roll. Push forward to dive. Capture the mouse with F6 if needed.'
}) + @($flightGroup.rows)
# The first name found wins for a binding. Only collapse aliases for keys the user edits.
$bindingNames = @{
    sprint='a','sprint'; jump='x','jump'; reload='b','reload'; enter_vehicle='y','enter_vehicle'
    weapon_wheel='lb','weapon_wheel'; cover='rb','cover'; crouch='ls','crouch'; look_behind='rs','look_behind'
    aim_key='lt','aim_key'; shoot_key='rt','shoot_key'; menu='menu','start'; view='view','back','select'
    right_stick_mouse='rightstickmouse','right_stick_mouse'
}
foreach ($key in $classicKeys.Keys) {
    if ($key -match '^(move|dpad)_(up|down|left|right)$') { $bindingNames[$key] = ($key -replace '_',''),$key }
    if (($key -like 'flight_*' -and $key -ne 'flight_mouse') -or $key -like 'menu_*') { $bindingNames[$key] = $key,($key -replace '_','') }
}
function Read-ControlKeys([string[]]$lines) {
    $keys = @{}
    foreach ($line in $lines) {
        $pair = ($line -replace '[;#].*$', '').Trim()
        if ($pair.StartsWith('[') -or $pair -notmatch '=') { continue }
        $name, $value = $pair -split '=', 2 | ForEach-Object { $_.Trim() }
        if ($name -and $value) { $keys[$name.ToLowerInvariant()] = $value }
    }
    foreach ($key in $bindingNames.Keys) {
        foreach ($alias in $bindingNames[$key]) {
            if ($keys.ContainsKey($alias)) { $keys[$key] = $keys[$alias]; break }
        }
    }
    if ($keys.ContainsKey('keyboard_driving')) {
        $keys.keyboard_driving = if ($keys.keyboard_driving -in '1','true','on') { '1' } else { '0' }
    }
    if ($keys.ContainsKey('flight_mouse')) {
        $keys.flight_mouse = if ($keys.flight_mouse -in '1','true','on') { 'on' } else { 'off' }
    }
    if ($keys.ContainsKey('vehicle_auto_center')) {
        $keys.vehicle_auto_center = switch ($keys.vehicle_auto_center) {
            { $_ -in 'auto','delay','pc' } { 'auto' }
            { $_ -in '0','off','false','no' } { '0' }
            default { '1' }
        }
    }
    $keys
}
function Get-ControlSource {
    foreach ($path in $controlPaths) {
        if (Test-Path -LiteralPath $path -PathType Leaf) {
            return @{ path=$path; hash=(Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash }
        }
    }
    @{ path=$null; hash=$null }
}
function Format-ControlLines([string[]]$lines, [hashtable]$edited) {
    $pending = $edited.Clone()
    $names = @{}
    foreach ($k in $edited.Keys) {
        $names[$k] = $k
        foreach ($alias in $bindingNames[$k]) { $names[$alias] = $k }
    }
    # Keep layout, unknown fields and comments on imported or hand-edited files.
    foreach ($line in $lines) {
        if ($line -match '^\s*([a-z0-9_]+)\s*=[^;#]*?(\s*[;#].*)?$' -and $names.ContainsKey($Matches[1])) {
            $key = $names[$Matches[1]]
            if ($pending.ContainsKey($key)) {
                "$key = $($pending[$key])$($Matches[2])"
                $pending.Remove($key)
            } elseif ($Matches[2]) { $Matches[2].TrimStart() }
        } else { $line }
    }
    # Use the same order as the Controls page, independent of hashtable iteration.
    $fresh = -not $lines.Count
    if ($pending.ContainsKey('profile')) {
        if ($fresh) { '; Profile' }
        "profile = $($pending.profile)"
        $pending.Remove('profile')
    }
    foreach ($section in $controlsTab.sections) {
        $header = $true
        foreach ($row in $section.rows) {
            if ($row.src -ne 'controls' -or -not $pending.ContainsKey($row.k)) { continue }
            if ($fresh -and $header) {
                ''
                '; ' + ($section.name -replace ' \(several keys.*$', '')
                $header = $false
            }
            "$($row.k) = $($pending[$row.k])"
            $pending.Remove($row.k)
        }
    }
    foreach ($key in @($pending.Keys | Sort-Object)) { "$key = $($pending[$key])" }
}
function Save-ControlKeys([hashtable]$edited) {
    # Never overwrite a profile created or changed by F10 or another launcher.
    $current = Get-ControlSource
    if ($current.path -ne $controlSource.path -or $current.hash -ne $controlSource.hash) {
        throw 'Your controls changed outside this window. Reopen the launcher to load the latest bindings.'
    }
    $path = $current.path
    $lines = @()
    if ($path) { $lines = [IO.File]::ReadAllLines($path) }
    $output = [string[]]@(Format-ControlLines $lines $edited)
    $temp = "$controlsFile.$([guid]::NewGuid()).tmp"
    $backup = "$controlsFile.$([DateTime]::Now.ToString('yyyyMMdd-HHmmssfff')).bak"
    try {
        [IO.File]::WriteAllLines($temp, $output, $utf8)
        if ($path -eq $controlsFile) {
            if ($script:importedKeys) { [IO.File]::Replace($temp,$controlsFile,$backup) }
            else { [IO.File]::Replace($temp,$controlsFile,[NullString]::Value) }
        } else {
            if ($path) { [IO.File]::Copy($path,$backup,$false) }
            [IO.File]::Move($temp,$controlsFile)
        }
    } finally {
        if ([IO.File]::Exists($temp)) { [IO.File]::Delete($temp) }
    }
    $script:controlSource = Get-ControlSource
    $script:keySet = Read-ControlKeys $output
    $script:importedKeys = $false
}
function Import-ControlKeys([string]$path) {
    # Only import named bindings and driving/flight modes, leaving root-only actions alone.
    $oldKeys = Read-ControlKeys ([IO.File]::ReadAllLines($path))
    $count = 0
    foreach ($key in $classicKeys.Keys) {
        if ($oldKeys.ContainsKey($key) -and $values["controls:$key"] -ne $oldKeys[$key]) {
            $values["controls:$key"] = $oldKeys[$key]
            $count++
        }
    }
    if (-not $count) { Say 'No different bindings were found.'; return }
    $script:importedKeys = $true
    $script:capture = $null
    Update-Status
    $script:showChanges = [bool]((Changed-Ids).Count)
    Render
}
function Select-KeyPreset($preset) {
    $script:applyDriving = $true
    foreach ($key in $preset.Keys) {
        $values["controls:$key"] = $preset[$key]
    }
    $script:capture = $null
    Update-Status
    Render
}
function Show-ControlSource {
    $path = $controlSource.path
    $label = if (!$path) { 'Built-in defaults' } elseif ($path -eq $controlsFile) { 'controls.ini  (LARP folder)' }
             else { $path.Substring($Root.TrimEnd('\').Length + 1) }
    $details = New-Object Windows.Controls.StackPanel
    $buttons = New-Object Windows.Controls.WrapPanel
    $tip = 'Save changes to create controls.ini in the LARP folder.'
    if ($path -eq $controlsFile) {
        $tip = 'Edits are saved here. Restart the game to apply changes.'
        foreach ($candidate in $controlPaths) {
            if ($candidate -eq $path -or !(Test-Path -LiteralPath $candidate -PathType Leaf)) { continue }
            $folder = if ($candidate -eq $controlPaths[1]) { 'data' } else { 'bin' }
            $btn = Btn "Import from $folder" $candidate {
                param($sender,$event)
                try { Import-ControlKeys $sender.Tag } catch { Say $_.Exception.Message }
            } -Small
            $btn.ToolTip = $candidate
            $btn.Margin = '6,0,0,0'
            [void]$buttons.Children.Add($btn)
            $tip = 'Import older bindings to review them. Save backs up the active file. Discard cancels the import.'
        }
    } elseif ($path) {
        $tip = 'Your first control edit saves a copy in the LARP folder and backs up the original. This file stays unchanged.'
    }
    if ($values['launcher:advanced'] -match '(?:^|;)\s*(?:LARP_)?CONTROLS_INI\s*=\s*[^;\s]') {
        $tip = 'Advanced switches specify a separate controls file. The editor only changes the local profile shown here.'
        $label = "Local profile   $label"
    } else { $label = "Active controls   $label" }
    $name = Text $label 15 $accent 'SemiBold'
    $name.ToolTip = $path
    [void]$details.Children.Add($name)
    $hint = Text $tip 13 $muted
    $hint.Margin = '0,4,0,0'
    [void]$details.Children.Add($hint)
    $panel = Frame-Row $details $buttons '16,12'
    $panel.Background = Brush '#302039'; $panel.BorderBrush = Brush '#5D3357'
    $panel.BorderThickness = '1'; $panel.CornerRadius = '8'
    [void]$ui.Content.Children.Add($panel)
}
function Show-KeyPresets {
    Show-ControlSource
    $bar = New-Object Windows.Controls.WrapPanel
    $bar.Margin = '0,14,0,8'
    $apply = Btn 'GTA V PC' $null { Select-KeyPreset $gtaKeys }
    $apply.Background = $accent
    $apply.Foreground = Brush '#171124'
    $reset = Btn 'LARP Classic' $null { Select-KeyPreset $classicKeys }
    $reset.Margin = '10,0,0,0'
    [void]$bar.Children.Add($apply)
    [void]$bar.Children.Add($reset)
    [void]$ui.Content.Children.Add($bar)
    [void]$ui.Content.Children.Add((Text 'Choose a layout, then Save. Restart the game to apply changes. Discard cancels unsaved edits.' 13 $muted))
    [void]$ui.Content.Children.Add((Text 'Click to rebind. + adds a key. Delete clears it. Search by key or action. Search Mouse flight to switch steering modes.' 13 $muted))
}
$opt = Read-Ini $ini '[;#]' $true
$gameSet = Read-Ini $settingsFile ';'
$controlSource = Get-ControlSource
$keySet = if ($controlSource.path) { Read-ControlKeys ([IO.File]::ReadAllLines($controlSource.path)) } else { @{} }
# Non-binding options such as keyboard driving and mouse flight alone keep the
# Classic PC layout. A sparse custom layout uses Modern defaults for missing keys.
$keyNames = @($data.controlsClassic.PSObject.Properties | ForEach-Object { $_.Name }) + @('vehicle_action','melee','menu_back','menu_prev_tab','menu_next_tab')
$script:keysBound = ($keySet.profile -in 'modern','default','custom') -or [bool]@($keyNames | Where-Object { $keySet.ContainsKey($_) }).Count
$mineSet = Read-Launcher
# Reflect a previous Advanced switch until a dedicated choice is saved.
if (!$mineSet.ContainsKey('weather_fix')) {
    foreach ($pair in ($mineSet.advanced -split ';')) {
        if ($pair -match '^\s*(?:LARP_)?WEATHER_FIX\s*=\s*(.*?)\s*$') {
            $mineSet.weather_fix = if ($Matches[1] -eq '1') { 'on' } else { 'off' }
        }
    }
}
# the game's own values of its settings (title-values.ini, which the game writes at every start): what
# "game default" stands for; empty until the game has run once with a build that writes it
$own = Read-Ini (Join-Path $Root 'data\7952987A\title-values.ini') ';'
$values = @{}; $orig = @{}; $rowsById = @{}
function Row-Id($r) { "$($r.src):$($r.k)" }
function Default-Of($r) {
    if ($r.src -eq 'settings') { if ($r.dflt) { [string]$r.dflt } else { 'default' } }
    elseif ($r.src -eq 'controls') { if ($script:keysBound -and $null -ne $r.phModern) { [string]$r.phModern } else { [string]$r.ph } }
    elseif ($r.dflt) { [string]$r.dflt } elseif (@($r.c).Count) { [string]$r.c[0] } elseif ($r.ph) { [string]$r.ph } else { 'default' }
}
foreach ($t in $data.tabs) { foreach ($s in $t.sections) { foreach ($r in $s.rows) {
    $from = switch ($r.src) { 'settings' { $gameSet } 'controls' { $keySet } 'launcher' { $mineSet } default { $opt } }
    $now = if ($from.ContainsKey($r.k)) { [string]$from[$r.k] } else { Default-Of $r }
    # an option whose untouched value is one of its choices shows that choice (no "game default" beside it)
    if ($now -eq 'default' -and $r.dflt) { $now = [string]$r.dflt }
    $values[(Row-Id $r)] = $now; $orig[(Row-Id $r)] = $now; $rowsById[(Row-Id $r)] = $r
} } }
$values['state:console'] = $mineSet.console; $orig['state:console'] = $mineSet.console
function Show-Name($r, [string]$v) {
    if ($r.names -and $r.names.PSObject.Properties[$v]) { return [string]$r.names.$v }
    if ($v -eq 'default' -and $r.src -eq 'settings') { if ($own.ContainsKey($r.k)) { return "game default: $($own[$r.k])" } else { return 'game default' } }
    $v
}
function Label-Of([string]$id) { if ($id -eq 'state:console') { 'Console profile' } else { [string]$rowsById[$id].l } }
function Value-Text([string]$id, [string]$v) { if ($id -eq 'state:console') { if ($v -eq 's') { 'Series S' } else { 'Series X' } } else { Show-Name $rowsById[$id] $v } }
# what an untouched option runs with: the game's own value where the game has written it
function Real([string]$id) { $r = $rowsById[$id]; $v = $values[$id]; if ($v -eq 'default' -and $r -and $own.ContainsKey($r.k)) { [string]$own[$r.k] } else { $v } }
# an option that does nothing as the others stand, and why
function Idle-Why($r) {
    if ($r.k -in 'exp_ds_speaker_db','exp_ds_police_radio' -and $values['launcher:exp_ds_speaker'] -ne 'on') {
        return 'Enable DualSense speaker in Experimental to use this setting.'
    }
    if ($r.k -in 'exp_apu_threads','exp_dsp_threads','exp_audio_buffer' -and $values['launcher:exp_audio_offload'] -ne 'on') {
        return 'Enable Asynchronous audio processing in Experimental to use this setting.'
    }
    $mvfg = $values['launcher:exp_mvfg'] -ne 'off'
    if ($mvfg -and $r.k -in 'frame_generator','frame_generation','fg_proxy','xess_fg') {
        return 'MVFG takes priority for this launch. Switch it off in Experimental to use this value.'
    }
    if ($r.k -in 'exp_mvfg','exp_frame_pacing' -and $values[(Row-Id $r)] -ne 'off') {
        if ($values['settings:upscaler'] -eq 'off') { return 'Choose FSR or DLSS in Upscaling and frames first.' }
        if (!$mvfg -and $r.k -eq 'exp_frame_pacing') {
            if ($values['settings:frame_generator'] -eq 'xess' -or $values['options:xess_fg'] -in '2','3','4') {
                return 'XeSS handles its own timing. Choose FSR with its proxy off, DLSS or MVFG to test this.'
            }
            if ($values['settings:frame_generation'] -eq 'off') { return 'Turn on frame generation in Upscaling and frames or select MVFG below.' }
            if ($values['options:fg_proxy'] -eq 'on') { return 'Turn off the FSR proxy to test LARP frame pacing with FSR.' }
        }
    }
    if ($r.k -eq 'vehicle_action' -and $values['controls:keyboard_driving'] -ne '1') { return 'Available on Pattern 2 with Keyboard driving on.' }
    $n = $r.needs; if (-not $n) { return '' }
    $v = Real ([string]$n.id)
    if (($n.on -and @($n.on) -notcontains $v) -or ($n.off -and @($n.off) -contains $v)) { [string]$n.why } else { '' }
}
function Keys-Of([string]$v) { @($v -split ',' | ForEach-Object { $_.Trim().ToUpperInvariant() } | Where-Object { $_ -and $_ -ne 'NONE' }) }

# --- the window ---
[xml]$xaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="LARP AMD | Vice City" Width="1240" Height="820" MinWidth="900" MinHeight="580" Background="#171124" Foreground="#FFF5F6"
        FontFamily="Segoe UI" FontSize="14" WindowStartupLocation="CenterScreen" UseLayoutRounding="True">
  <WindowChrome.WindowChrome><WindowChrome CaptionHeight="34" GlassFrameThickness="0" CornerRadius="0" ResizeBorderThickness="6" UseAeroCaptionButtons="False"/></WindowChrome.WindowChrome>
  <Window.Resources>
    <DrawingImage x:Key="Mark"><DrawingImage.Drawing><DrawingGroup><GeometryDrawing Brush="Transparent" Geometry="M0,0 H64 V64 H0 Z"/><GeometryDrawing Brush="#CFE8FB" Geometry="M32,4 L25,13 L21,14 L16,22 L12,27 L30,27 L27,16 Z"/><GeometryDrawing Brush="#FFFFFF" Geometry="M32,4 L27,16 L30,27 L37,27 L36,15 Z"/><GeometryDrawing Brush="#93CBF6" Geometry="M32,4 L36,15 L37,27 L47,27 L44,16 L40,14 Z"/><GeometryDrawing Brush="#5CA9EA" Geometry="M44,16 L48,21 L52,27 L47,27 Z"/><GeometryDrawing Brush="#A9D6F8" Geometry="M21,14 L16,22 L22,27 L12,27 Z"/><GeometryDrawing Brush="#1668B8" Geometry="M11,31 L22,31 L24,44 L26,53 L20,46 L15,39 Z"/><GeometryDrawing Brush="#62EBDD" Geometry="M22,31 L36,31 L33,43 L30,51 L32,61 L26,53 L24,44 Z"/><GeometryDrawing Brush="#1E86D6" Geometry="M36,31 L44,31 L42,43 L37,51 L32,61 L30,51 L33,43 Z"/><GeometryDrawing Brush="#0D4F9A" Geometry="M44,31 L53,31 L49,40 L44,47 L40,54 L32,61 L37,51 L42,43 Z"/><GeometryDrawing Brush="#2A9BE0" Geometry="M3,28 Q10,26 17,28 T31,28 T45,28 T61,28 L61,31 Q54,33 47,31 T33,31 T19,31 T3,31 Z"/><GeometryDrawing Brush="#A7DBFA" Geometry="M3,28 Q10,26 17,28 T31,28 T45,28 T61,28 L61,29 Q54,31 47,29 T33,29 T19,29 T3,29 Z"/></DrawingGroup></DrawingImage.Drawing></DrawingImage>
    <SolidColorBrush x:Key="Line" Color="#382849"/>
    <SolidColorBrush x:Key="Muted" Color="#C5B7D6"/>
    <Style x:Key="Cap" TargetType="Button">
      <Setter Property="Width" Value="46"/><Setter Property="Height" Value="34"/><Setter Property="Foreground" Value="#C5B7D6"/><Setter Property="FontSize" Value="13"/>
      <Setter Property="WindowChrome.IsHitTestVisibleInChrome" Value="True"/><Setter Property="Focusable" Value="False"/>
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="Button">
        <Border x:Name="b" Background="Transparent"><ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/></Border>
        <ControlTemplate.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter TargetName="b" Property="Background" Value="#402450"/><Setter Property="Foreground" Value="#FFF5F6"/></Trigger></ControlTemplate.Triggers>
      </ControlTemplate></Setter.Value></Setter>
    </Style>
    <Style x:Key="Nav" TargetType="RadioButton">
      <Setter Property="Foreground" Value="#DACAE7"/><Setter Property="Background" Value="Transparent"/>
      <Setter Property="MinHeight" Value="38"/><Setter Property="Cursor" Value="Hand"/><Setter Property="FontWeight" Value="Medium"/>
      <Setter Property="FocusVisualStyle" Value="{x:Null}"/>
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="RadioButton">
        <Border x:Name="b" Background="{TemplateBinding Background}" CornerRadius="6" Padding="12,0" BorderThickness="1" BorderBrush="Transparent">
          <ContentPresenter VerticalAlignment="Center"/>
        </Border>
        <ControlTemplate.Triggers>
          <Trigger Property="IsMouseOver" Value="True"><Setter Property="Foreground" Value="#FFF5F6"/></Trigger>
          <Trigger Property="IsChecked" Value="True"><Setter TargetName="b" Property="Background" Value="#402450"/><Setter Property="Foreground" Value="#FFF5F6"/></Trigger>
          <Trigger Property="IsKeyboardFocused" Value="True"><Setter TargetName="b" Property="BorderBrush" Value="#FF76AC"/></Trigger>
        </ControlTemplate.Triggers>
      </ControlTemplate></Setter.Value></Setter>
    </Style>
    <Style x:Key="Seg" TargetType="RadioButton">
      <Setter Property="Foreground" Value="#EADDF5"/><Setter Property="MinHeight" Value="36"/><Setter Property="MinWidth" Value="56"/>
      <Setter Property="Margin" Value="4,0,0,0"/><Setter Property="Cursor" Value="Hand"/><Setter Property="FontSize" Value="13"/>
      <Setter Property="FocusVisualStyle" Value="{x:Null}"/>
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="RadioButton">
        <Border x:Name="b" Background="Transparent" BorderBrush="#463754" BorderThickness="1" CornerRadius="6" Padding="14,0">
          <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
        </Border>
        <ControlTemplate.Triggers>
          <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="b" Property="BorderBrush" Value="#9784AC"/></Trigger>
          <Trigger Property="IsChecked" Value="True"><Setter TargetName="b" Property="Background" Value="#FFF5F6"/><Setter TargetName="b" Property="BorderBrush" Value="#FFF5F6"/><Setter Property="Foreground" Value="#171124"/></Trigger>
          <Trigger Property="IsKeyboardFocused" Value="True"><Setter TargetName="b" Property="BorderBrush" Value="#FF76AC"/></Trigger>
        </ControlTemplate.Triggers>
      </ControlTemplate></Setter.Value></Setter>
    </Style>
    <Style x:Key="Btn" TargetType="Button">
      <Setter Property="Foreground" Value="#FFF5F6"/><Setter Property="Background" Value="Transparent"/><Setter Property="BorderBrush" Value="#463754"/>
      <Setter Property="MinHeight" Value="36"/><Setter Property="Padding" Value="16,0"/><Setter Property="Cursor" Value="Hand"/>
      <Setter Property="FocusVisualStyle" Value="{x:Null}"/>
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="Button">
        <Border x:Name="b" Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}" BorderThickness="1" CornerRadius="6" Padding="{TemplateBinding Padding}">
          <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
        </Border>
        <ControlTemplate.Triggers>
          <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="b" Property="BorderBrush" Value="#9784AC"/></Trigger>
          <Trigger Property="IsKeyboardFocused" Value="True"><Setter TargetName="b" Property="BorderBrush" Value="#FF76AC"/></Trigger>
          <Trigger Property="IsEnabled" Value="False"><Setter Property="Opacity" Value="0.45"/></Trigger>
        </ControlTemplate.Triggers>
      </ControlTemplate></Setter.Value></Setter>
    </Style>
    <Style x:Key="Box" TargetType="TextBox">
      <Setter Property="Foreground" Value="#FFF5F6"/><Setter Property="Background" Value="#211933"/><Setter Property="BorderBrush" Value="#463754"/>
      <Setter Property="CaretBrush" Value="#FFF5F6"/><Setter Property="MinHeight" Value="36"/><Setter Property="Padding" Value="10,0"/>
      <Setter Property="VerticalContentAlignment" Value="Center"/><Setter Property="FocusVisualStyle" Value="{x:Null}"/>
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="TextBox">
        <Border x:Name="b" Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}" BorderThickness="1" CornerRadius="6">
          <ScrollViewer x:Name="PART_ContentHost" Margin="{TemplateBinding Padding}" VerticalAlignment="Center"/>
        </Border>
        <ControlTemplate.Triggers>
          <Trigger Property="IsKeyboardFocused" Value="True"><Setter TargetName="b" Property="BorderBrush" Value="#FF76AC"/></Trigger>
        </ControlTemplate.Triggers>
      </ControlTemplate></Setter.Value></Setter>
    </Style>
    <Style TargetType="ComboBoxItem">
      <Setter Property="Foreground" Value="#FFF5F6"/><Setter Property="Padding" Value="12,8"/><Setter Property="FontSize" Value="13"/>
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="ComboBoxItem">
        <Border x:Name="b" Background="Transparent" Padding="{TemplateBinding Padding}"><ContentPresenter/></Border>
        <ControlTemplate.Triggers><Trigger Property="IsHighlighted" Value="True"><Setter TargetName="b" Property="Background" Value="#382849"/></Trigger></ControlTemplate.Triggers>
      </ControlTemplate></Setter.Value></Setter>
    </Style>
    <Style x:Key="Pick" TargetType="ComboBox">
      <Setter Property="Foreground" Value="#FFF5F6"/><Setter Property="MinHeight" Value="36"/><Setter Property="Width" Value="230"/><Setter Property="FontSize" Value="13"/>
      <Setter Property="FocusVisualStyle" Value="{x:Null}"/><Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="ComboBox">
        <Grid>
          <ToggleButton Focusable="False" ClickMode="Press" IsChecked="{Binding IsDropDownOpen, Mode=TwoWay, RelativeSource={RelativeSource TemplatedParent}}">
            <ToggleButton.Template><ControlTemplate TargetType="ToggleButton">
              <Border x:Name="b" Background="#211933" BorderBrush="#463754" BorderThickness="1" CornerRadius="6">
                <Path HorizontalAlignment="Right" VerticalAlignment="Center" Margin="0,0,13,0" Data="M0,0 L4,4 L8,0" Stroke="#C5B7D6" StrokeThickness="1.5"/>
              </Border>
              <ControlTemplate.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter TargetName="b" Property="BorderBrush" Value="#9784AC"/></Trigger></ControlTemplate.Triggers>
            </ControlTemplate></ToggleButton.Template>
          </ToggleButton>
          <ContentPresenter IsHitTestVisible="False" Content="{TemplateBinding SelectionBoxItem}" Margin="12,0,32,0" VerticalAlignment="Center"/>
          <Popup IsOpen="{TemplateBinding IsDropDownOpen}" Placement="Bottom" AllowsTransparency="True" Focusable="False" PopupAnimation="None">
            <Border Background="#211933" BorderBrush="#463754" BorderThickness="1" CornerRadius="6" Margin="0,4,0,0" MinWidth="{TemplateBinding ActualWidth}" MaxHeight="320">
              <ScrollViewer VerticalScrollBarVisibility="Auto"><ItemsPresenter/></ScrollViewer>
            </Border>
          </Popup>
        </Grid>
      </ControlTemplate></Setter.Value></Setter>
    </Style>
    <Style x:Key="Slide" TargetType="Slider">
      <Setter Property="Width" Value="170"/><Setter Property="IsSnapToTickEnabled" Value="True"/><Setter Property="TickFrequency" Value="1"/>
      <Setter Property="FocusVisualStyle" Value="{x:Null}"/><Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="Slider">
        <Grid Height="24" Background="Transparent">
          <Border Height="4" CornerRadius="2" Background="#463754" VerticalAlignment="Center"/>
          <Track x:Name="PART_Track">
            <Track.DecreaseRepeatButton><RepeatButton Command="Slider.DecreaseLarge" Focusable="False"><RepeatButton.Template><ControlTemplate TargetType="RepeatButton"><Grid Background="Transparent"><Border Height="4" CornerRadius="2" Background="#FFF5F6" VerticalAlignment="Center"/></Grid></ControlTemplate></RepeatButton.Template></RepeatButton></Track.DecreaseRepeatButton>
            <Track.IncreaseRepeatButton><RepeatButton Command="Slider.IncreaseLarge" Focusable="False"><RepeatButton.Template><ControlTemplate TargetType="RepeatButton"><Border Background="Transparent"/></ControlTemplate></RepeatButton.Template></RepeatButton></Track.IncreaseRepeatButton>
            <Track.Thumb><Thumb><Thumb.Template><ControlTemplate TargetType="Thumb"><Ellipse Width="14" Height="14" Fill="#FFF5F6"/></ControlTemplate></Thumb.Template></Thumb></Track.Thumb>
          </Track>
        </Grid>
      </ControlTemplate></Setter.Value></Setter>
    </Style>
    <Style TargetType="ScrollBar">
      <Setter Property="Width" Value="10"/><Setter Property="Background" Value="Transparent"/>
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="ScrollBar">
        <Track x:Name="PART_Track" IsDirectionReversed="True" Width="10">
          <Track.Thumb><Thumb><Thumb.Template><ControlTemplate TargetType="Thumb"><Border Background="#56416B" CornerRadius="5" Margin="2,0"/></ControlTemplate></Thumb.Template></Thumb></Track.Thumb>
        </Track>
      </ControlTemplate></Setter.Value></Setter>
    </Style>
  </Window.Resources>
  <Grid x:Name="Frame" Background="#171124">
    <Grid.RowDefinitions><RowDefinition Height="34"/><RowDefinition Height="*"/></Grid.RowDefinitions>
    <Border Background="#100C1D" BorderBrush="{StaticResource Line}" BorderThickness="0,0,0,1">
      <DockPanel>
        <StackPanel DockPanel.Dock="Right" Orientation="Horizontal">
          <Button x:Name="CapMin" Style="{StaticResource Cap}" Content="&#x2013;" ToolTip="Minimize"/>
          <Button x:Name="CapMax" Style="{StaticResource Cap}" Content="&#x25A1;" ToolTip="Maximize"/>
          <Button x:Name="CapClose" Style="{StaticResource Cap}" Content="&#x2715;" ToolTip="Close"/>
        </StackPanel>
        <Image x:Name="LogoSmall" Source="{StaticResource Mark}" Width="16" Height="16" Margin="12,0,0,0" VerticalAlignment="Center" RenderOptions.BitmapScalingMode="HighQuality"/>
        <TextBlock Text="LARP AMD   /   Vice City UI 1.6.2" Foreground="{StaticResource Muted}" FontSize="12" VerticalAlignment="Center" Margin="8,0,0,0"/>
      </DockPanel>
    </Border>
    <Grid Grid.Row="1">
      <Grid.ColumnDefinitions><ColumnDefinition Width="232"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions>
      <Border Background="#100C1D" BorderBrush="{StaticResource Line}" BorderThickness="0,0,1,0">
        <DockPanel Margin="12,20,12,12">
          <StackPanel DockPanel.Dock="Top" Orientation="Horizontal" Margin="12,0,0,16">
            <Image x:Name="Logo" Source="{StaticResource Mark}" Width="36" Height="36" Margin="0,0,10,0" VerticalAlignment="Center" RenderOptions.BitmapScalingMode="HighQuality"/>
            <StackPanel VerticalAlignment="Center">
              <TextBlock Text="LARP AMD" FontFamily="Arial Black" FontStyle="Italic" Foreground="#FF94BB" FontSize="19"/>
              <TextBlock x:Name="Version" Text="" FontFamily="Cascadia Mono, Consolas" FontSize="12" Foreground="{StaticResource Muted}" Margin="0,2,0,0"/>
            </StackPanel>
          </StackPanel>
          <Button x:Name="Update" DockPanel.Dock="Bottom" Style="{StaticResource Btn}" Content="Check for updates" ToolTip="Checks Vice City UI on GitHub. Right-click for preview releases." Foreground="{StaticResource Muted}" FontSize="13" Margin="0,12,0,0"/>
          <ScrollViewer VerticalScrollBarVisibility="Auto" Focusable="False"><StackPanel x:Name="Nav"/></ScrollViewer>
        </DockPanel>
      </Border>
      <Grid Grid.Column="1">
        <Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="*"/><RowDefinition Height="Auto"/></Grid.RowDefinitions>
        <Border BorderBrush="{StaticResource Line}" BorderThickness="0,0,0,1" Padding="32,16">
          <Grid>
            <Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="300"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
            <TextBlock x:Name="Title" Text="Play" FontSize="22" FontWeight="SemiBold" VerticalAlignment="Center"/>
            <Grid Grid.Column="1">
              <TextBox x:Name="Search" Style="{StaticResource Box}" MinHeight="40"/>
              <TextBlock x:Name="SearchHint" Text="Search all options" Foreground="#B6A6C9" Margin="12,0,0,0" VerticalAlignment="Center" IsHitTestVisible="False"/>
              <Border HorizontalAlignment="Right" VerticalAlignment="Center" Margin="0,0,10,0" BorderBrush="#463754" BorderThickness="1" CornerRadius="4" Padding="6,1" IsHitTestVisible="False">
                <TextBlock Text="Ctrl F" FontFamily="Cascadia Mono, Consolas" FontSize="11" Foreground="#B6A6C9"/>
              </Border>
            </Grid>
            <Button x:Name="Play" Grid.Column="2" Style="{StaticResource Btn}" Content="Play" Background="#FF76AC" BorderBrush="#FF76AC" Foreground="#171124" FontWeight="SemiBold" FontSize="15" MinHeight="40" Padding="30,0" Margin="14,0,0,0"/>
          </Grid>
        </Border>
        <ScrollViewer x:Name="Scroll" Grid.Row="1" VerticalScrollBarVisibility="Auto" Focusable="False"><StackPanel x:Name="Content" Margin="32,8,32,32"/></ScrollViewer>
        <Border Grid.Row="2" Background="#100C1D" BorderBrush="{StaticResource Line}" BorderThickness="0,1,0,0" Padding="32,12">
          <DockPanel>
            <StackPanel DockPanel.Dock="Right" Orientation="Horizontal">
              <Button x:Name="Discard" Style="{StaticResource Btn}" Content="Discard changes" Margin="0,0,8,0"/>
              <Button x:Name="Save" Style="{StaticResource Btn}" Content="Save" Background="#FFF5F6" BorderBrush="#FFF5F6" Foreground="#171124" FontWeight="Medium"/>
            </StackPanel>
            <Button x:Name="Status" Style="{StaticResource Btn}" BorderBrush="Transparent" Padding="0" HorizontalAlignment="Left" Foreground="{StaticResource Muted}" FontSize="13"/>
          </DockPanel>
        </Border>
      </Grid>
    </Grid>
  </Grid>
</Window>
'@
$win = [Windows.Markup.XamlReader]::Load((New-Object System.Xml.XmlNodeReader $xaml))
$ui = @{}
foreach ($n in 'Logo', 'LogoSmall', 'Update', 'Frame', 'CapMin', 'CapMax', 'CapClose', 'Nav', 'Title', 'Search', 'SearchHint', 'Play', 'Scroll', 'Content', 'Status', 'Discard', 'Save', 'Version') { $ui[$n] = $win.FindName($n) }
$muted = $win.Resources['Muted']; $line = $win.Resources['Line']
$brush = New-Object Windows.Media.BrushConverter
function Brush([string]$hex) { $brush.ConvertFromString($hex) }
$dim = Brush '#B6A6C9'; $accent = Brush '#FF76AC'; $ink = Brush '#FFF5F6'
$mono = New-Object Windows.Media.FontFamily 'Cascadia Mono, Consolas'
$dot = "  $([char]0xB7)  "
$buildFile = Join-Path $Root 'BUILD.txt'
if (Test-Path $buildFile) { $m = [regex]::Match((Get-Content $buildFile -Raw), 'tag amd-([0-9][0-9A-Za-z.\-]*)'); if ($m.Success) { $ui.Version.Text = $m.Groups[1].Value } }
$script:tab = 'Play'; $script:capture = $null; $script:rendering = $false; $script:customOpen = @{}
$script:benchRuns = 3; $script:benchFixed = $false; $script:drawn = @(); $script:opened = @(); $script:renaming = 0; $script:showFirst = $false
$ui.CapMin.Add_Click({ $win.WindowState = 'Minimized' })
$ui.CapMax.Add_Click({ $win.WindowState = $(if ($win.WindowState -eq 'Maximized') { 'Normal' } else { 'Maximized' }) })
$ui.CapClose.Add_Click({ $win.Close() })
# Vice City UI release discovery. Only the two launcher scripts can be replaced.
$viceVersion = '1.6.2'
$releasesPage = 'https://github.com/bizzlebug/larp-vice-city-ui/releases'
$updateApi = 'https://api.github.com/repos/bizzlebug/larp-vice-city-ui/releases?per_page=30'
$previewFlag = Join-Path $Root 'vice-previews.txt'
$disableFlag = Join-Path $Root 'no-update.txt'
function Vice-Rank([string]$name) {
    if ($name -cmatch '^([0-9]{1,5}\.[0-9]{1,5}\.[0-9]{1,5})(?:-preview\.([0-9]{1,5}))?$') {
        $revision = if ($Matches[2]) { [int]$Matches[2] } else { 100000 }
        return [version]("$($Matches[1]).$revision")
    }
}
function Select-ViceRelease($items,[bool]$previews) {
    $rank = Vice-Rank $viceVersion
    $best = $null
    foreach ($item in $items) {
        if ($item.draft -or $item.tag_name -cnotmatch '^v(.+)$') { continue }
        $v = $Matches[1]
        $candidate = Vice-Rank $v
        if (!$candidate -or $candidate -le $rank) { continue }
        if (($item.prerelease -or $v.Contains('-')) -and !$previews) { continue }
        $file = "Vice-City-UI-$v-Launcher-Only.zip"
        $url = "$releasesPage/download/v$v/$file"
        $a = @($item.assets | Where-Object { $_.name -ceq $file -and $_.browser_download_url -ceq $url })
        if ($a.Count -ne 1 -or $a[0].size -le 0 -or $a[0].size -gt 10MB -or $a[0].digest -notmatch '^sha256:([a-f0-9]{64})$') { continue }
        $best = @{new=$v;have=$viceVersion;url=$url;sha=$Matches[1];mb=[math]::Round($a[0].size / 1MB,2)}
        $rank = $candidate
    }
    if ($best) { return $best }
    $channel = if ($previews) {'stable and preview'} else {'stable'}
    return "Vice City UI $viceVersion. No newer compatible $channel release found."
}
function Find-Update {
    if(Test-Path -LiteralPath $disableFlag){return 'Updates disabled by no-update.txt.'}
    $uri = if ($TestUpdate -and $UpdateFrom) {$UpdateFrom} else {$updateApi}
    try { Select-ViceRelease (Invoke-RestMethod $uri -Headers @{'User-Agent'='ViceCityUI'} -TimeoutSec 15) (Test-Path -LiteralPath $previewFlag) }
    catch { return "GitHub check failed. $($_.Exception.Message)" }
}
function Install-ViceScripts($zip,$offer) {
    if ((Test-Path -LiteralPath $disableFlag) -or (Get-Process larp,larp-vice -ErrorAction SilentlyContinue)) {throw 'Close the game and check no-update.txt first.'}
    if ((Get-FileHash -LiteralPath $zip).Hash -ne $offer.sha) {throw 'GitHub SHA-256 mismatch.'}
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $names=@('launcher2.ps1','vice-launch.ps1')
    $guard='bin\launcher2.ps1.vice-original.hash'
    $files=@($guard)
    foreach($dir in 'bin','vice-city'){
        if ((Get-Item -LiteralPath "$Root\$dir").Attributes -band [IO.FileAttributes]::ReparsePoint){throw 'Linked directories are unsupported.'}
        $files+=@($names|ForEach-Object {"$dir\$_"})
    }
    foreach($f in $files){
        if ((Get-Item -LiteralPath "$Root\$f").Attributes -band [IO.FileAttributes]::ReparsePoint){throw "Linked file $f"}
    }
    foreach($name in $names){
        if(Test-Path "$Root\vice-city\trainer-161\active.txt"){throw 'Close the trainer session before updating.'}
    if ((Get-FileHash "$Root\bin\$name").Hash -ne (Get-FileHash "$Root\vice-city\$name").Hash){throw 'Local launcher copies differ. Update cancelled.'}
    }
    if ((Get-Content "$Root\$guard" -Raw).Trim() -ne (Get-FileHash "$Root\bin\launcher2.ps1").Hash){throw 'Launcher restore hash mismatch.'}
    if ((Get-FileHash "$Root\bin\larp-vice.exe").Hash -notin @('5EE4F504908271965D4CD542F7171F1B7301F3FADFA090D76500F78E3EFD75C2','FAD8C855468045EC75FB4E304348F51DD058607ED83859A82D726B0F9627464E','1D7C3E0B74B17CBDC57FE70755AEC5C000482E1128EA3213D342BC50140B5D27','0CB5D6046639A13EB979EB71A3A8412A2CE0FDEA3B9E6DCA83D189995BAE7A51')){throw 'This build needs a separate updater.'}
    foreach($flag in 'spotify\managed.txt','leonida-1.18\session.txt'){if(Test-Path "$Root\vice-city\$flag"){throw 'Close the plugin session first.'}}
    $archive=[IO.Compression.ZipFile]::OpenRead($zip)
    $payload=@{}
    try {
        foreach($name in $names){
            $entries=@($archive.Entries|Where-Object {$_.FullName.Replace('\','/') -ceq "vice-city/$name"})
            if($entries.Count -ne 1 -or $entries[0].Length -gt 4MB -or $entries[0].Length -lt 1024){throw "Invalid launcher entry $name"}
            $ms=New-Object IO.MemoryStream
            $stream=$entries[0].Open()
            try {$stream.CopyTo($ms);$payload[$name]=$ms.ToArray()} finally {$stream.Dispose();$ms.Dispose()}
            $code=[Text.Encoding]::UTF8.GetString($payload[$name]).TrimStart([char]0xfeff)
            $errors=$null
            [void][Management.Automation.Language.Parser]::ParseInput($code,[ref]$null,[ref]$errors)
            if($errors -or ($name -eq 'launcher2.ps1' -and !$code.Contains("Vice City UI "+($offer.new -split '-')[0]))){throw "Unexpected version or script error in $name"}
        }
    } finally {$archive.Dispose()}
    $back=Join-Path $Root ("vice-ui-backup-$viceVersion-"+[guid]::NewGuid().ToString('N').Substring(0,8))
    foreach($dir in 'bin','vice-city'){[void][IO.Directory]::CreateDirectory("$back\$dir")}
    foreach($f in $files){[IO.File]::Copy("$Root\$f","$back\$f")}
    try {
        foreach($name in $names){
            foreach($dir in 'bin','vice-city'){
                $dest="$Root\$dir\$name"
                [IO.File]::WriteAllBytes($dest,$payload[$name])
                if([Convert]::ToBase64String([IO.File]::ReadAllBytes($dest)) -cne [Convert]::ToBase64String($payload[$name])){throw "Failed to verify $name"}
            }
        }
        [IO.File]::WriteAllText("$Root\$guard",(Get-FileHash "$Root\bin\launcher2.ps1").Hash,[Text.Encoding]::ASCII)
    } catch {
        foreach($f in $files){[IO.File]::Copy("$back\$f","$Root\$f",$true)}
        throw
    }
    return $back
}
function Offer-ViceUpdate($offer) {
    if (!(Ask "Install Vice City UI $($offer.new) from bizzlebug/larp-vice-city-ui? You have $viceVersion. Only launcher scripts will be backed up and replaced. The launcher will close.")) {return}
    if (!(Save-Changes)) {return}
    $temp=[IO.Path]::GetTempFileName()
    try {
        $ui.Update.IsEnabled=$false
        Invoke-WebRequest -UseBasicParsing -Uri $offer.url -OutFile $temp -TimeoutSec 30 -ErrorAction Stop
        $backup=Install-ViceScripts $temp $offer
        Say "Updated to $($offer.new). Reopen with your usual shortcut. Backup saved in $backup"
        $win.Close()
    } catch { Say "Update failed. $($_.Exception.Message)" }
    finally { [IO.File]::Delete($temp);$ui.Update.IsEnabled=$true }
}
$script:viceTimer=New-Object Windows.Threading.DispatcherTimer
$viceTimer.Interval=[TimeSpan]::FromMilliseconds(300)
function Check-Update([bool]$quiet=$false) {
    if(Test-Path -LiteralPath $disableFlag){if(!$quiet){Say 'Updates disabled by no-update.txt.'};return}
    if($viceTimer.IsEnabled){return}
    $script:viceQuiet=$quiet
    $script:viceOffer=$null
    $ui.Update.Content='Checking GitHub...'
    $ui.Update.IsEnabled=$false
    $script:viceWeb=New-Object Net.WebClient
    $viceWeb.Headers['User-Agent']='ViceCityUI'
    $script:viceTask=$viceWeb.DownloadStringTaskAsync([uri]$updateApi)
    $script:viceUntil=[datetime]::UtcNow.AddSeconds(15)
    $viceTimer.Start()
}
$viceTimer.Add_Tick({
    if(!$viceTask.IsCompleted -and [datetime]::UtcNow -lt $viceUntil){return}
    $viceTimer.Stop()
    $ui.Update.IsEnabled=$true
    $ui.Update.Content='Check for updates'
    try {
        if(!$viceTask.IsCompleted){$viceWeb.CancelAsync();throw 'GitHub timed out.'}
        $items=ConvertFrom-Json -InputObject ($viceTask.GetAwaiter().GetResult()) -ErrorAction Stop
        $found=Select-ViceRelease $items $previewMenu.IsChecked
        if($found -is [string]){$ui.Update.ToolTip="$found Right-click for preview releases.";if(!$viceQuiet){Say $found};return}
        $script:viceOffer=$found
        $ui.Update.Content="Update to $($found.new)"
        $ui.Update.ToolTip="Vice City UI $($found.new) is available on GitHub."
        if(!$viceQuiet){Offer-ViceUpdate $found}
    } catch {
        $ui.Update.ToolTip="GitHub check failed. $($_.Exception.Message)"
        if(!$viceQuiet){Say $ui.Update.ToolTip}
    } finally {$viceWeb.Dispose()}
})
$ui.Update.ContextMenu=New-Object Windows.Controls.ContextMenu
$previewMenu=New-Object Windows.Controls.MenuItem
$previewMenu.Header='Include preview releases'
$previewMenu.IsCheckable=$true
$previewMenu.IsChecked=Test-Path -LiteralPath $previewFlag
$previewMenu.Add_Click({
    try {
        if($previewMenu.IsChecked){[IO.File]::WriteAllText($previewFlag,'preview')}else{[IO.File]::Delete($previewFlag)}
        Check-Update $true
    } catch {$previewMenu.IsChecked=Test-Path -LiteralPath $previewFlag;Say $_.Exception.Message}
})
[void]$ui.Update.ContextMenu.Items.Add($previewMenu)
$ui.Update.Add_Click({if($script:viceOffer){Offer-ViceUpdate $script:viceOffer}else{Check-Update}})
$win.Add_Closed({if($viceTimer.IsEnabled){$viceTimer.Stop();$viceWeb.CancelAsync();$viceWeb.Dispose()}})

$win.Icon = $win.Resources['Mark']
# the project's picture, logo.png beside this file, in place of the drawn mark where it is there
$logoFile = Join-Path $PSScriptRoot 'logo.png'
if (Test-Path $logoFile) {
    try {
        $pic = New-Object Windows.Media.Imaging.BitmapImage
        $pic.BeginInit(); $pic.CacheOption = 'OnLoad'; $pic.UriSource = New-Object Uri $logoFile; $pic.EndInit(); $pic.Freeze()
        $ui.Logo.Source = $pic; $ui.LogoSmall.Source = $pic; $win.Icon = $pic
    } catch { }
}
$viceIcon = Join-Path $PSScriptRoot 'vice-city.ico'
if (Test-Path -LiteralPath $viceIcon) {
    try { $win.Icon = [Windows.Media.Imaging.BitmapFrame]::Create([uri]$viceIcon) } catch { }
}
# a maximized window without its own frame reaches a few pixels past the screen's edge
$win.Add_StateChanged({ $ui.Frame.Margin = $(if ($win.WindowState -eq 'Maximized') { '7' } else { '0' }) })

# --- small builders ---
function Text([string]$s, $size = 14, $color = $null, $weight = 'Normal') {
    $t = New-Object Windows.Controls.TextBlock
    $t.Text = $s; $t.FontSize = $size; $t.FontWeight = $weight; $t.TextWrapping = 'Wrap'
    if ($color) { $t.Foreground = $color }
    $t
}
function Mono([string]$s, $size = 12, $color = $muted) { $t = Text $s $size $color; $t.FontFamily = $mono; $t }
function Heading([string]$s) { $t = Text $s.ToUpperInvariant() 12 $dim 'Medium'; $t.Margin = '0,24,0,8'; $t }
function Btn([string]$text, $tag, [scriptblock]$click, [switch]$Light, [switch]$Small) {
    $b = New-Object Windows.Controls.Button
    $b.Style = $win.Resources['Btn']; $b.Content = $text; $b.Tag = $tag
    if ($Light) { $b.Background = $ink; $b.BorderBrush = $ink; $b.Foreground = Brush '#171124'; $b.FontWeight = 'Medium' }
    if ($Small) { $b.MinHeight = 28; $b.Padding = '10,0'; $b.FontSize = 12 }
    if ($click) { $b.Add_Click($click) }
    $b
}
function Segs($pairs, [string]$now, [scriptblock]$picked) {
    $p = New-Object Windows.Controls.StackPanel; $p.Orientation = 'Horizontal'; $g = [string][guid]::NewGuid()
    foreach ($pair in $pairs) {
        $rb = New-Object Windows.Controls.RadioButton
        $rb.Style = $win.Resources['Seg']; $rb.Content = [string]$pair[1]; $rb.GroupName = $g; $rb.Tag = $pair[0]; $rb.IsChecked = ([string]$pair[0] -eq $now)
        $rb.Add_Checked($picked); [void]$p.Children.Add($rb)
    }
    $p
}
# A row: what it is at the left (a name, a line about it), a control at the right, a rule above.
function Frame-Row($left, $right, [string]$pad = '0,10') {
    $outer = New-Object Windows.Controls.Border
    $outer.BorderBrush = $line; $outer.BorderThickness = '0,1,0,0'; $outer.Padding = $pad
    $grid = New-Object Windows.Controls.Grid
    $c0 = New-Object Windows.Controls.ColumnDefinition; $c0.Width = New-Object Windows.GridLength 1, 'Star'
    $c1 = New-Object Windows.Controls.ColumnDefinition; $c1.Width = [Windows.GridLength]::Auto
    [void]$grid.ColumnDefinitions.Add($c0); [void]$grid.ColumnDefinitions.Add($c1)
    $left.VerticalAlignment = 'Center'; $left.Margin = '0,0,24,0'; [void]$grid.Children.Add($left)
    if ($right) { $right.VerticalAlignment = 'Center'; [Windows.Controls.Grid]::SetColumn($right, 1); [void]$grid.Children.Add($right) }
    $outer.Child = $grid; $outer
}
function Plain-Row([string]$name, [string]$about, $right) {
    $left = New-Object Windows.Controls.StackPanel
    [void]$left.Children.Add((Text $name 14 $null 'Medium'))
    if ($about) { $a = Text $about 13 $muted; $a.MaxWidth = 600; $a.HorizontalAlignment = 'Left'; $a.Margin = '0,2,0,0'; [void]$left.Children.Add($a) }
    Frame-Row $left $right
}
function Info-Row([string]$name, $content, $right = $null) {
    $outer = New-Object Windows.Controls.Border
    $outer.BorderBrush = $line; $outer.BorderThickness = '0,1,0,0'; $outer.Padding = '0,14'
    $grid = New-Object Windows.Controls.Grid
    foreach ($w in @((New-Object Windows.GridLength 170), (New-Object Windows.GridLength 1, 'Star'), [Windows.GridLength]::Auto)) { $c = New-Object Windows.Controls.ColumnDefinition; $c.Width = $w; [void]$grid.ColumnDefinitions.Add($c) }
    [void]$grid.Children.Add((Text $name 14 $muted))
    [Windows.Controls.Grid]::SetColumn($content, 1); [void]$grid.Children.Add($content)
    if ($right) { $right.VerticalAlignment = 'Top'; $right.Margin = '16,0,0,0'; [Windows.Controls.Grid]::SetColumn($right, 2); [void]$grid.Children.Add($right) }
    $outer.Child = $grid; $outer
}
function Ask([string]$text) { [Windows.MessageBox]::Show($text, 'larp-amd', 'YesNo') -eq 'Yes' }
function Say([string]$text) { [void][Windows.MessageBox]::Show($text, 'larp-amd') }

# --- what is changed, and the list of it over the footer ---
$script:showChanges = $false
function Changed-Ids { @($values.Keys | Where-Object { $values[$_] -ne $orig[$_] } | Sort-Object) }
function Update-Status {
    $ids = Changed-Ids; $n = $ids.Count
    $ui.Status.Content = if ($n -eq 0) { 'Nothing changed. Read from settings.ini and options.ini.' } else { "$n change$(if ($n -ne 1) { 's' }) not saved yet - $(if ($script:showChanges) { 'back to the options' } else { 'show' })" }
    $ui.Status.IsEnabled = $n -gt 0; $ui.Status.Foreground = $(if ($n) { $ink } else { $muted })
    $ui.Discard.IsEnabled = $n -gt 0; $ui.Save.IsEnabled = $n -gt 0
    $archivesOnly = $script:tab -eq 'Save Manager' -and !$n
    $ui.Save.Visibility = $ui.Discard.Visibility = if ($archivesOnly) { 'Collapsed' } else { 'Visible' }
    if ($archivesOnly) { $ui.Status.Content = 'Each archive keeps all slots and profile storage together. Names and notes appear only in this launcher.' }
    if ($n -eq 0) { $script:showChanges = $false }
}
# the list of what is not saved yet: a page of its own in place of the options (the footer's line opens it and
# goes back), so it covers nothing
function Show-Changes {
    $c = $ui.Content
    [void]$c.Children.Add((Heading 'Not saved yet'))
    foreach ($id in (Changed-Ids)) {
        $left = New-Object Windows.Controls.StackPanel
        $head = New-Object Windows.Controls.WrapPanel
        [void]$head.Children.Add((Text (Label-Of $id) 14 $null 'Medium'))
        if ($rowsById[$id] -and $rowsById[$id].restart) { $b = Text 'next start' 12 $muted; $b.Margin = '10,1,0,0'; [void]$head.Children.Add($b) }
        [void]$left.Children.Add($head)
        $was = Text ((Value-Text $id $orig[$id]) + '  ->  ' + (Value-Text $id $values[$id])) 13 $muted; $was.Margin = '0,2,0,0'; [void]$left.Children.Add($was)
        [void]$c.Children.Add((Frame-Row $left (Btn 'Undo' $id { param($s, $e) Set-Value $s.Tag $orig[$s.Tag] })))
    }
}
function Queue-Render { if ($script:rendering) { return }; $script:rendering = $true; [void]$win.Dispatcher.BeginInvoke([action]{ $script:rendering = $false; Render $true }, [Windows.Threading.DispatcherPriority]::Background) }
function Set-Value([string]$id, [string]$v, [bool]$quiet = $false) {
    $values[$id] = $v
    Update-Status
    if (-not $quiet) { Queue-Render }
}

# --- one option: its name, what it does, and a control of the kind its values ask for ---
function Name-Block([string]$text, [string]$q) {
    $t = Text '' 14 $null 'Medium'
    $i = if ($q) { $text.ToLowerInvariant().IndexOf($q) } else { -1 }
    if ($i -lt 0) { $t.Text = $text; return $t }
    [void]$t.Inlines.Add($text.Substring(0, $i))
    $hit = New-Object Windows.Documents.Run $text.Substring($i, $q.Length); $hit.Foreground = $accent; [void]$t.Inlines.Add($hit)
    [void]$t.Inlines.Add($text.Substring($i + $q.Length))
    $t
}
function Tag-Block([string]$s, $color = $muted) { $b = Text $s 12 $color; $b.Margin = '10,1,0,0'; $b }
function New-TopicLink([int]$number) {
    # Only use known project topics. Never navigate to an address from an INI or search.
    if ($number -in 1161,1150,1174,1191) { $kind = 'issues' }
    elseif ($number -in 1189,1127,1126,1103,1102) { $kind = 'pull' }
    else { throw "Unknown GitHub topic $number" }
    $link = New-Object Windows.Documents.Hyperlink
    [void]$link.Inlines.Add("#$number")
    $link.Foreground = $accent
    $link.NavigateUri = [uri]"https://github.com/iceboerg00/larp-amd/$kind/$number"
    $link.ToolTip = $link.NavigateUri.AbsoluteUri
    [Windows.Automation.AutomationProperties]::SetName($link, "Open GitHub topic #$number")
    $link.Add_RequestNavigate({
        param($sender, $eventArgs)
        $eventArgs.Handled = $true
        try { Start-Process -FilePath $sender.NavigateUri.AbsoluteUri -ErrorAction Stop }
        catch { Say "Could not open GitHub. $($_.Exception.Message)" }
    })
    $link
}
function New-Row($r, [string]$q = '', $section = $null) {
    $id = Row-Id $r; $now = $values[$id]
    $left = New-Object Windows.Controls.StackPanel
    $head = New-Object Windows.Controls.WrapPanel
    [void]$head.Children.Add((Name-Block ([string]$r.l) $q))
    if ($topicIds.ContainsKey($r.k)) {
        $topic = Tag-Block '' $accent
        [void]$topic.Inlines.Add((New-TopicLink $topicIds[$r.k]))
        [void]$head.Children.Add($topic)
    }
    if ($r.restart -and !$expPRs.ContainsKey($r.k)) { [void]$head.Children.Add((Tag-Block 'next start')) }
    if ($r.rec -and $now -ne [string]$r.rec) { [void]$head.Children.Add((Tag-Block "recommended: $(Show-Name $r ([string]$r.rec))")) }
    if ($now -ne $orig[$id]) { [void]$head.Children.Add((Tag-Block 'changed' $accent)) }
    [void]$left.Children.Add($head)
    $about = $null
    if ($r.a) { $about = Text $r.a 13 $muted; $about.MaxWidth = 600; $about.HorizontalAlignment = 'Left'; $about.Margin = '0,2,0,0'; [void]$left.Children.Add($about) }
    $why = Idle-Why $r
    $right = New-Object Windows.Controls.StackPanel; $right.Orientation = 'Horizontal'
    $list = @($r.c | Where-Object { -not ($r.cardChoices -and $r.cardChoices.PSObject.Properties[$_] -and $r.cardChoices.$_ -ne $vendor) -or $_ -eq $now })
    if ($r.src -eq 'controls' -and -not $list.Count) {
        # a key: click it and press the new one; several keys side by side
        $keys = Keys-Of $now
        if ($section) {
            foreach ($o in $section.rows) {
                if ($o -ne $r -and $o.src -eq 'controls' -and -not $o.c.Count -and @(Keys-Of $values[(Row-Id $o)] | Where-Object { $keys -contains $_ }).Count) { [void]$head.Children.Add((Tag-Block "also: $($o.l)" $accent)); break }
            }
        }
        $i = 0
         $slots = @($keys)
        if (-not $keys.Count) { $slots += 'not set' }
        elseif ($r.k -notin 'aim_key', 'shoot_key', 'handbrake', 'right_stick_mouse') { $slots += '+' }
        foreach ($k in $slots) {
            $extra = $i -ge $keys.Count
            $printed = Get-KeyLabel $k
            $b = Btn $printed @{ id = $id; at = $i } { param($s, $e) $script:capture = @{ id = $s.Tag.id; at = $s.Tag.at; button = $s }; $s.Content = 'Press a key'; $s.BorderBrush = $accent; $s.Foreground = $accent }
            $b.MinWidth = 44; $b.Padding = '12,0'; $b.Margin = '4,0,0,0'; $b.FontSize = 13
            if ($extra) { $b.Foreground = $muted } else { $b.FontFamily = $mono; $b.Background = Brush '#211933' }
            $b.ToolTip = $(if ($extra) { 'Add a key: click, then press it.' } else { 'Click, then press the new key. Delete removes it.' })
            if ($printed -ne $k) { $b.ToolTip = "Saved as $k in controls.ini (US position). " + $b.ToolTip }
            [Windows.Automation.AutomationProperties]::SetName($b, "$($r.l): $(if ($extra) { 'add a key' } else { "$printed, change" })")
            [void]$right.Children.Add($b); $i++
        }
    } elseif ($r.free) {
        $box = New-Object Windows.Controls.TextBox
        $box.Style = $win.Resources['Box']; $box.Width = 230
        $empty = if ($r.ph) { [string]$r.ph } else { 'default' }
        $box.Text = if ($now -eq 'default' -or $now -eq $empty) { '' } else { $now }
        $hint = Text $(if ($r.ph) { [string]$r.ph } elseif ($own.ContainsKey($r.k)) { "game default: $($own[$r.k])" } else { 'game default' }) 13 $dim; $hint.Margin = '11,0,0,0'; $hint.VerticalAlignment = 'Center'; $hint.IsHitTestVisible = $false
        $hint.Visibility = if ($box.Text) { 'Collapsed' } else { 'Visible' }
        $box.Tag = @{ id = $id; hint = $hint; empty = $empty }
        [Windows.Automation.AutomationProperties]::SetName($box, [string]$r.l)
        # the value is taken as it is typed; the page is drawn anew when the box is left (it would lose the caret)
        $box.Add_TextChanged({ param($s, $e) $v = $s.Text.Trim(); $s.Tag.hint.Visibility = if ($v) { 'Collapsed' } else { 'Visible' }; Set-Value $s.Tag.id $(if ($v) { $v } else { $s.Tag.empty }) $true })
        $box.Add_LostFocus({ param($s, $e) Queue-Render })
        $wrap = New-Object Windows.Controls.Grid
        [void]$wrap.Children.Add($box); [void]$wrap.Children.Add($hint); [void]$right.Children.Add($wrap)
    } elseif ($r.slider) {
        # the scale has no place for "game default": the handle stands at the game's own value then, and going back there is the default again
        $back = if (($list -contains 'default') -and $own.ContainsKey($r.k)) { [string]$own[$r.k] } else { '' }
        $steps = @($list | Where-Object { $_ -ne 'default' })
        $at = [array]::IndexOf($steps, (Real $id)); if ($at -lt 0) { $at = 0 }
        $out = Mono (Show-Name $r $steps[$at]) 13 $ink; $out.Width = 52; $out.TextAlignment = 'Right'; $out.VerticalAlignment = 'Center'
        $sl = New-Object Windows.Controls.Slider
        $sl.Style = $win.Resources['Slide']; $sl.Minimum = 0; $sl.Maximum = $steps.Count - 1; $sl.Value = $at
        $sl.Tag = @{ id = $id; steps = $steps; back = $back; out = $out; row = $r }
        [Windows.Automation.AutomationProperties]::SetName($sl, [string]$r.l)
        $sl.Add_ValueChanged({ param($s, $e) $v = [string]$s.Tag.steps[[int]$s.Value]; $s.Tag.out.Text = (Show-Name $s.Tag.row $v); Set-Value $s.Tag.id $(if ($s.Tag.back -and $v -eq $s.Tag.back) { 'default' } else { $v }) $true })
        [void]$right.Children.Add($sl); [void]$right.Children.Add($out)
    } else {
        if ($list -notcontains $now) { $list = @($now) + $list }
        $len = (($list | ForEach-Object { Show-Name $r $_ }) -join '').Length
        if ($list.Count -le 4 -and $len -le 44) {
            $g = "$id/$([guid]::NewGuid())"
            foreach ($v in $list) {
                $rb = New-Object Windows.Controls.RadioButton
                $rb.Style = $win.Resources['Seg']; $rb.Content = (Show-Name $r $v); $rb.GroupName = $g
                $rb.Tag = @{ id = $id; v = $v }; $rb.IsChecked = ($v -eq $now)
                $rb.Add_Checked({ param($s, $e) Set-Value $s.Tag.id $s.Tag.v })
                [void]$right.Children.Add($rb)
            }
        } else {
            # a list that also takes a value of one's own: "custom" opens a field beside it
            $mine = $r.custom -and ($script:customOpen[$id] -or @($r.c) -notcontains $now)
            if ($r.custom) { $list = @($r.c) }
            $pick = New-Object Windows.Controls.ComboBox
            $pick.Style = $win.Resources['Pick']; $pick.Tag = $id
            [Windows.Automation.AutomationProperties]::SetName($pick, [string]$r.l)
            foreach ($v in $list) { $it = New-Object Windows.Controls.ComboBoxItem; $it.Content = (Show-Name $r $v); $it.Tag = $v; [void]$pick.Items.Add($it); if (-not $mine -and $v -eq $now) { $pick.SelectedItem = $it } }
            if ($r.custom) { $it = New-Object Windows.Controls.ComboBoxItem; $it.Content = 'custom'; $it.Tag = [char]0; [void]$pick.Items.Add($it); if ($mine) { $pick.SelectedItem = $it } }
            $pick.Add_SelectionChanged({ param($s, $e)
                if (-not $s.SelectedItem) { return }
                if ($s.SelectedItem.Tag -is [char]) { $script:customOpen[$s.Tag] = $true; Queue-Render } else { $script:customOpen[$s.Tag] = $false; Set-Value $s.Tag ([string]$s.SelectedItem.Tag) } })
            [void]$right.Children.Add($pick)
            if ($mine) {
                $box = New-Object Windows.Controls.TextBox
                $box.Style = $win.Resources['Box']; $box.Width = 120; $box.Margin = '8,0,0,0'
                $box.Text = $(if (@($r.c) -contains $now) { '' } else { $now }); $box.ToolTip = [string]$r.custom.ph
                $box.Tag = @{ id = $id; pattern = [string]$r.custom.pattern }
                [Windows.Automation.AutomationProperties]::SetName($box, "$($r.l), your own value")
                $box.Add_TextChanged({ param($s, $e) $v = $s.Text.Trim(); if ($v -match $s.Tag.pattern) { Set-Value $s.Tag.id $v $true } })
                $box.Add_LostFocus({ param($s, $e) Queue-Render })
                [void]$right.Children.Add($box)
            }
        }
    }
    if ($why) {
        if ($r.k -in 'exp_ds_speaker_db','exp_ds_police_radio') { $right.IsEnabled = $false }
        $head.Opacity = 0.45; if ($about) { $about.Opacity = 0.45 }; $right.Opacity = 0.45
        $w = Text $why 13 $ink; $w.MaxWidth = 600; $w.HorizontalAlignment = 'Left'; $w.Margin = '0,2,0,0'; [void]$left.Children.Add($w)
    }
    Frame-Row $left $right
}
# Match larp_core::pad::LETTER_POSITIONS. The file names these physical keys
# by their US positions while the UI shows what the active layout prints.
$letterPositions = @{
    0x10='Q'; 0x11='W'; 0x12='E'; 0x13='R'; 0x15='Y'; 0x17='I'
    0x1E='A'; 0x1F='S'; 0x20='D'; 0x21='F'; 0x23='H'; 0x24='J'
    0x25='K'; 0x26='L'; 0x2C='Z'; 0x2D='X'; 0x2E='C'
}
function Get-KeyLabel([string]$name) {
    if ($name -cmatch '^[A-Z]$') {
        foreach ($scan in $letterPositions.Keys) {
            if ($letterPositions[$scan] -ne $name) { continue }
            $vk = [LarpLauncher3.Native]::MapVirtualKeyW($scan, 3)
            if ($vk -ge 65 -and $vk -le 90) { return [string][char]$vk }
        }
    }
    $name
}
function Key-Name($e) {
    $key = if ($e.Key -eq 'System') { $e.SystemKey } else { $e.Key }
    $n = [string]$key
    $vk = [Windows.Input.KeyInterop]::VirtualKeyFromKey($key)
    $scan = [int][LarpLauncher3.Native]::MapVirtualKeyW($vk, 0)
    if ($letterPositions.ContainsKey($scan)) { return $letterPositions[$scan] }
    if ($n -match '^[A-Z]$') { return $n }
    if ($n -match '^D([0-9])$') { return $Matches[1] }
    if ($n -match '^F([1-9]|1[0-2])$') { return $n }
    if ($n -match '^NumPad([0-9])$') { return "NUM$($Matches[1])" }
    $map = @{ Add = 'NUMADD'; Subtract = 'NUMSUBTRACT'; Multiply = 'NUMMULTIPLY'; Divide = 'NUMDIVIDE'; Decimal = 'NUMDECIMAL'; Space = 'SPACE'; LeftShift = 'SHIFT'; RightShift = 'RSHIFT'; LeftCtrl = 'CTRL'; RightCtrl = 'RCTRL'; LeftAlt = 'ALT'; RightAlt = 'RALT'; Tab = 'TAB'; Return = 'ENTER'; Enter = 'ENTER'
        Escape = 'ESC'; Back = 'BACKSPACE'; Up = 'UP'; Down = 'DOWN'; Left = 'LEFT'; Right = 'RIGHT'; Capital = 'CAPSLOCK'; CapsLock = 'CAPSLOCK'; Insert = 'INSERT'; Home = 'HOME'; End = 'END'
        PageUp = 'PAGEUP'; Prior = 'PAGEUP'; PageDown = 'PAGEDOWN'; Next = 'PAGEDOWN' }
    if ($map.ContainsKey($n)) { $map[$n] } else { $null }
}
function Take-Key($name, [bool]$remove = $false) {
    $c = $script:capture; $script:capture = $null
    $list = [System.Collections.ArrayList]@(Keys-Of $values[$c.id])
    if ($remove) { if ($c.at -lt $list.Count) { $list.RemoveAt($c.at) } }
    elseif ($name) { if ($c.at -lt $list.Count) { $list[$c.at] = $name } else { [void]$list.Add($name) } }
    Set-Value $c.id $(if ($list.Count) { $list -join ', ' } else { 'none' })
}
$win.Add_PreviewKeyDown({ param($s, $e)
    if ($script:capture) {
        $e.Handled = $true
        $k = [string]$(if ($e.Key -eq 'System') { $e.SystemKey } else { $e.Key })
        if ($k -eq 'Delete') { Take-Key $null $true } else { $n = Key-Name $e; if ($n) { Take-Key $n } }
        return
    }
    if ($e.Key -eq 'F' -and [Windows.Input.Keyboard]::Modifiers -eq 'Control') { $e.Handled = $true; [void]$ui.Search.Focus(); $ui.Search.SelectAll() }
    elseif ($e.Key -eq 'Escape' -and $ui.Search.IsKeyboardFocused) { $ui.Search.Text = '' }
})
$win.Add_PreviewMouseDown({ param($s, $e)
    if (-not $script:capture) { return }
    $name = switch ([string]$e.ChangedButton) { 'Middle' { 'MOUSE3' } 'Right' { 'MOUSE2' } 'XButton1' { 'MOUSE4' } 'XButton2' { 'MOUSE5' } default { $(if ($script:capture.button.IsMouseOver) { 'MOUSE1' } else { $null }) } }
    $e.Handled = $true
    if ($name) { Take-Key $name } else { $script:capture = $null; Queue-Render }
})

# --- the Play page ---
function Game-Dir { if (Test-Path $gameDirFile) { (Get-Content $gameDirFile -TotalCount 1).Trim() } else { '' } }
function Game-Found { $d = Game-Dir; [bool]($d -and (Test-Path (Join-Path $d 'game_scarlett_master.exe'))) }
function Cache-Dir { $c = [string]$values['launcher:cache_dir']; if ($c -and $c -ne 'default') { $c } else { Join-Path $Root 'cache' } }
function Pick-GameDir {
    $pick = New-Object System.Windows.Forms.FolderBrowserDialog
    $pick.Description = 'The folder with game_scarlett_master.exe'
    if ($pick.ShowDialog() -ne 'OK') { return }
    if (Test-Path (Join-Path $pick.SelectedPath 'game_scarlett_master.exe')) { Set-Content -Path $gameDirFile -Value $pick.SelectedPath -Encoding utf8; Render $true }
    else { Say 'There is no game_scarlett_master.exe in that folder.' }
}
function Start-Launch([string[]]$more = @(), [string]$backTo = '') {
    $s = @(); if ($values['state:console'] -eq 's') { $s += 'SeriesS' }
    $s += @($more | ForEach-Object { "$_".TrimStart('-') })
    # no console window: this script again, with -Start (see there); what the start script says is in logs\launch.log.
    # $backTo: once the start script is through, the launcher opens again on that page (after a benchmark: its results)
    $a = "-NoProfile -ExecutionPolicy Bypass -STA -File `"$PSCommandPath`" -Root `"$($Root.TrimEnd('\'))`" -Start"
    if ($s.Count) { $a += " -StartArgs $($s -join ',')" }
    if ($backTo) { $a += " -BackTo $backTo" }
    Start-Process powershell -ArgumentList $a -WorkingDirectory $Root -WindowStyle Hidden -PassThru
}
function Start-Game([string[]]$more = @(), [string]$backTo = '') {
    $warning = Get-SaveRestoreWarning
    if ($warning) { Say $warning; return }
    if (!(Save-Changes)) { return }
    if ($NoStart) { $win.Close(); return }
    if (-not (Game-Found)) { Say 'Choose the game''s folder first (Play page, Game files).'; return }
    [void](Start-Launch $more $backTo)
    $win.Close()
}
# the shaders built ahead: larp's own log says how far it is (`READING percent/100` while it reads the game's
# files for the count, then `PROGRESS done/total`)
$prepareLog = Join-Path $logsDir 'prepare-shaders.log'
function Prepare-State {
    $o = @{ done = 0; total = 0; read = 0; when = $null }
    if (Test-Path $prepareLog) {
        try {
            $fs = [IO.File]::Open($prepareLog, 'Open', 'Read', 'ReadWrite'); $rd = New-Object IO.StreamReader $fs; $text = $rd.ReadToEnd(); $rd.Close(); $fs.Close()
            $m = [regex]::Matches($text, 'PROGRESS (\d+)/(\d+)')
            if ($m.Count) { $o.done = [int]$m[$m.Count - 1].Groups[1].Value; $o.total = [int]$m[$m.Count - 1].Groups[2].Value }
            $m = [regex]::Matches($text, 'READING (\d+)/100')
            if ($m.Count) { $o.read = [int]$m[$m.Count - 1].Groups[1].Value }
            $o.when = (Get-Item $prepareLog).LastWriteTime
        } catch { }
    }
    $o
}
$script:preparing = $null; $script:sizeTask = $null; $script:sizeText = ''
$timer = New-Object Windows.Threading.DispatcherTimer
$timer.Interval = [TimeSpan]::FromSeconds(1)
$timer.Add_Tick({
    if ($script:sizeTask -and $script:sizeTask.IsCompleted) { $script:sizeText = ('{0:N1} GB' -f ($script:sizeTask.Result / 1GB)); $script:sizeTask = $null; if ($script:tab -in 'Play', 'Maintenance') { Queue-Render } }
    if ($script:preparing) {
        if ($script:preparing.HasExited) { $script:preparing = $null }
        if ($script:tab -eq 'Play' -and -not $ui.Search.Text) { Queue-Render }
    }
    if ($script:moving -and $script:moving.proc.HasExited) {
        $mv = $script:moving; $script:moving = $null
        if ($mv.proc.ExitCode -lt 8) { Write-Launcher @{ cache_dir = $mv.to }; $values['launcher:cache_dir'] = $mv.to; $orig['launcher:cache_dir'] = $mv.to; Say "The shader cache is at`n$($mv.to)`nnow." }
        else { Say "The cache was not moved completely (robocopy said $($mv.proc.ExitCode)). It stays where it was; what was copied is at`n$($mv.to)." }
        Queue-Render
    }
})
function Show-Play {
    $c = $ui.Content
    $found = Game-Found
    $sunset = Join-Path $PSScriptRoot '..\vice-city\vice-sunset.png'
    if (Test-Path -LiteralPath $sunset) {
        $banner = New-Object Windows.Controls.Border
        $banner.Margin = '0,14,0,0'
        $banner.Height = 164
        $banner.CornerRadius = 12
        $banner.Padding = '28,0'
        $art = New-Object Windows.Media.ImageBrush
        $art.ImageSource = [Windows.Media.Imaging.BitmapImage]::new([uri]$sunset)
        $art.Stretch = 'UniformToFill'
        $banner.Background = $art
        $brand = New-Object Windows.Controls.Image
        $brand.Source = [Windows.Media.Imaging.BitmapImage]::new([uri](Join-Path $PSScriptRoot '..\vice-city\vice-logo.png'))
        $brand.Height = 140
        $brand.HorizontalAlignment = 'Left'
        $brand.VerticalAlignment = 'Center'
        $brand.Stretch = 'Uniform'
        [Windows.Media.RenderOptions]::SetBitmapScalingMode($brand, 'HighQuality')
        $banner.Child = $brand
        [void]$c.Children.Add($banner)
    }
    # the head: what a start would run with
    $up = if ((Real 'settings:upscaler') -eq 'off') { 'the game''s own upscaler' } else { ((Real 'settings:upscaler') -replace '^default$', 'auto').ToUpper() + ' ' + (Show-Name $rowsById['settings:upscaler_mode'] (Real 'settings:upscaler_mode')) }
    $fg = if ((Real 'settings:frame_generation') -eq 'off') { 'no frame generation' } else { 'frame generation ' + (Real 'settings:frame_generation') }
    if ($values['launcher:exp_mvfg'] -in '2','3','4') { $fg = "MVFG $($values['launcher:exp_mvfg'])x" }
    $lineText = @($(if ($values['state:console'] -eq 's') { 'Series S' } else { 'Series X' }), (Show-Name $rowsById['settings:resolution'] (Real 'settings:resolution')), $up, "cap $(Real 'settings:frame_rate') fps", $fg) -join $dot
    $left = New-Object Windows.Controls.StackPanel
    [void]$left.Children.Add((Text $(if ($found) { 'Ready' } else { 'Choose the game''s folder' }) 26 $null 'SemiBold'))
    [void]$left.Children.Add((Text $lineText 14 $muted))
    if ($found) {
        [void]$left.Children.Add((Text 'F10, View + Menu or Create + Options opens settings. Select Quit game and confirm twice to exit.' 13 $muted))
    }
    $testing = @($expRows | Where-Object { $values[(Row-Id $_)] -ne 'off' })
    if ($testing.Count) {
        $badge = Text 'Experimental  ' 13 $accent 'Medium'
        foreach ($row in $testing) {
            if ($row -ne $testing[0]) { [void]$badge.Inlines.Add($dot) }
            if ($row.k -eq 'exp_menu_pointer') { [void]$badge.Inlines.Add('Mouse menus ') }
            if ($row.k -eq 'exp_native_settings') { [void]$badge.Inlines.Add('Native settings ') }
            if ($row.k -eq 'exp_ds_speaker') { [void]$badge.Inlines.Add('DualSense speaker ') }
            [void]$badge.Inlines.Add((New-TopicLink $expPRs[$row.k]))
        }
        $badge.Margin = '0,5,0,0'
        [void]$left.Children.Add($badge)
    }
    $go = Btn 'Play' $null { Start-Game }; $go.Background = $accent; $go.BorderBrush = $accent; $go.Foreground = Brush '#171124'; $go.FontWeight = 'SemiBold'; $go.FontSize = 17; $go.MinHeight = 52; $go.Padding = '48,0'
    $headRow = Frame-Row $left $go '0,22,0,18'; $headRow.BorderThickness = 0; [void]$c.Children.Add($headRow)
    if (-not $found -or $script:showFirst) {
        # the first start, three steps
        [void]$c.Children.Add((Heading 'First start'))
        $grid = New-Object Windows.Controls.Primitives.UniformGrid; $grid.Columns = 3
        $rec = if ($vram -and $vram -lt 12) { 'Series S' } else { 'Series X' }
        $steps = @(
            @('1 of 3', 'Where is the game?', 'Pick the folder that holds the game''s files. Nothing in it is changed.', 'Choose the folder', 'dir'),
            @('2 of 3', 'Settings for this PC', "$gpu$(if ($vram) { " with $vram GB" }): $rec and the recommended options of the pages at the left. You can change all of it later.", 'Take these', 'rec'),
            @('3 of 3', 'Build the shaders', 'About 20 minutes, once per version: now, with a progress bar, or at the first start of the game.', 'Build now', 'build'))
        $i = 0
        foreach ($st in $steps) {
            $card = New-Object Windows.Controls.Border
            $card.Background = Brush '#211933'; $card.BorderBrush = $(if (($i -eq 0 -and -not $found) -or ($i -eq 1 -and $found)) { $ink } else { Brush '#463754' }); $card.BorderThickness = 1; $card.CornerRadius = 6; $card.Padding = 16
            $card.Margin = "$(if ($i) { 8 } else { 0 }),0,$(if ($i -lt 2) { 8 } else { 0 }),0"
            $sp = New-Object Windows.Controls.DockPanel
            $b = Btn $st[3] $st[4] { param($s, $e) switch ($s.Tag) { 'dir' { Pick-GameDir } 'rec' { Take-Recommended } 'build' { Start-Prepare } } }
            $b.Margin = '0,12,0,0'; [Windows.Controls.DockPanel]::SetDock($b, 'Bottom'); [void]$sp.Children.Add($b)
            $in = New-Object Windows.Controls.StackPanel
            [void]$in.Children.Add((Mono $st[0] 12 $dim)); $h = Text $st[1] 16 $null 'SemiBold'; $h.Margin = '0,6,0,6'; [void]$in.Children.Add($h); [void]$in.Children.Add((Text $st[2] 13 $muted))
            [void]$sp.Children.Add($in); $card.Child = $sp; [void]$grid.Children.Add($card); $i++
        }
        [void]$c.Children.Add($grid)
    }
    [void]$c.Children.Add((Heading 'This PC'))
    if ($memoryShort) {
        $ms = New-Object Windows.Controls.StackPanel
        [void]$ms.Children.Add((Text "Windows can commit $commitGb GB. The page file cannot grow." 14 (Brush '#E0A040')))
        $h = Text 'The game may need another 25 GB alongside your other apps. Low memory can cause crashes or delay textures. To let Windows manage the page file, open Advanced → Virtual memory → Change, tick “Automatically manage paging file size for all drives” and restart Windows.' 13 $muted
        $h.Margin = '0,6,0,0'; $h.MaxWidth = 600; $h.HorizontalAlignment = 'Left'; [void]$ms.Children.Add($h)
        [void]$c.Children.Add((Info-Row 'Windows memory' $ms (Btn 'Open the setting' $null { try { Start-Process 'SystemPropertiesPerformance.exe' } catch { } })))
    }
    $gs = New-Object Windows.Controls.StackPanel
    [void]$gs.Children.Add((Text $(if ($found) { 'Found' } else { 'Not chosen yet: pick the folder with game_scarlett_master.exe' })))
    if (Game-Dir) { $p = Mono (Game-Dir); $p.Margin = '0,2,0,0'; [void]$gs.Children.Add($p) }
    [void]$c.Children.Add((Info-Row 'Game files' $gs (Btn 'Browse' $null { Pick-GameDir })))
    $cs = New-Object Windows.Controls.StackPanel
    [void]$cs.Children.Add((Text $gpu))
    $l1 = @(); if ($vram) { $l1 += "$vram GB video memory" }; if ($driver) { $l1 += "driver $driver" }
    if ($l1.Count) { $d = Mono ($l1 -join $dot); $d.Margin = '0,2,0,0'; [void]$cs.Children.Add($d) }
    if ($cpu) { $d = Mono ("$($cpu.Name.Trim())$($dot)$($cpu.NumberOfLogicalProcessors) threads$(if ($ram) { "$($dot)$ram GB memory" })"); $d.Margin = '0,2,0,0'; [void]$cs.Children.Add($d) }
    [void]$c.Children.Add((Info-Row 'Graphics card' $cs))
    $cw = New-Object Windows.Controls.StackPanel
    $seg = Segs @(@('x', 'Series X'), @('s', 'Series S')) $values['state:console'] { param($s, $e) Set-Value 'state:console' $s.Tag }
    $seg.Margin = '-4,0,0,0'; [void]$cw.Children.Add($seg)
    $h = Text 'Which console larp acts as. Series X: best picture, cards with 12 GB or more. Series S: lower detail, cards with 8 to 10 GB.' 13 $muted
    $h.Margin = '0,8,0,0'; $h.MaxWidth = 600; $h.HorizontalAlignment = 'Left'; [void]$cw.Children.Add($h)
    [void]$c.Children.Add((Info-Row 'Console profile' $cw))
    # the shaders
    $st = Prepare-State; $running = [bool]$script:preparing
    $sw = New-Object Windows.Controls.StackPanel
    $share = if ($st.total) { $st.done / $st.total } else { $st.read / 100 }
    $pct = [int][math]::Floor(100 * $share)
    $stateText = if ($running) { if ($st.total) { "Step 2 of 2, building: $pct % ($('{0:N0}' -f $st.done) of $('{0:N0}' -f $st.total) programs)" } else { "Step 1 of 2, reading the game's shaders: $pct %" } }
                 elseif ($st.total -and $st.done -ge $st.total) { "Built ahead on $($st.when.ToString('d MMM, HH:mm'))" }
                 elseif ($st.total) { "Stopped at $('{0:N0}' -f $st.done) of $('{0:N0}' -f $st.total) programs" }
                 else { 'Built at the first start of each version' }
    [void]$sw.Children.Add((Text $stateText))
    $about = Text "The game needs its shaders built once per version: about 20 minutes on a mid-range card. Build them here now, or let the first start do it.$(if ($script:sizeText) { " The cache holds $($script:sizeText)." })" 13 $muted
    $about.Margin = '0,4,0,0'; $about.MaxWidth = 600; $about.HorizontalAlignment = 'Left'; [void]$sw.Children.Add($about)
    if ($running) {
        $bar = New-Object Windows.Controls.Border; $bar.Height = 6; $bar.Width = 420; $bar.HorizontalAlignment = 'Left'; $bar.CornerRadius = 3; $bar.Background = Brush '#402450'; $bar.Margin = '0,10,0,0'
        $fill = New-Object Windows.Controls.Border; $fill.Height = 6; $fill.CornerRadius = 3; $fill.Background = $accent; $fill.HorizontalAlignment = 'Left'; $fill.Width = [math]::Max(0, [math]::Min(420, 420 * $share))
        $bar.Child = $fill; [void]$sw.Children.Add($bar)
    }
    $build = Btn $(if ($running) { 'Stop' } elseif ($st.total -and $st.done -ge $st.total) { 'Build again' } else { 'Build shaders now' }) $null { if ($script:preparing) { Stop-Prepare } else { Start-Prepare } }
    $build.IsEnabled = $launchKnows
    [void]$c.Children.Add((Info-Row 'Shaders' $sw $build))
    $mine = $data.tabs | Where-Object { $_.hidden -and $_.name -eq 'Play' } | Select-Object -First 1
    if ($mine) { foreach ($s in $mine.sections) { foreach ($r in $s.rows) { if (For-Card $r) { [void]$c.Children.Add((New-Row $r '' $s)) } } } }
    if ($found) { [void]$c.Children.Add((Plain-Row 'The three steps of a first start' 'What the launcher shows while no game folder is chosen: the folder, settings for this PC, the shaders.' (Btn $(if ($script:showFirst) { 'Hide' } else { 'Show' }) $null { $script:showFirst = -not $script:showFirst; Render $true }))) }
}
function Start-Prepare {
    $warning = Get-SaveRestoreWarning
    if ($warning) { Say $warning; return }
    if (-not (Game-Found)) { Say 'Choose the game''s folder first.'; return }
    if (Get-Process larp -ErrorAction SilentlyContinue) { Say 'The game is running: close it first.'; return }
    if (!(Save-Changes)) { return }
    if (Test-Path $prepareLog) { Remove-Item $prepareLog -Force -ErrorAction SilentlyContinue }
    $script:preparing = Start-Launch @('-PrepareShaders')
    Queue-Render
}
function Stop-Prepare {
    if (-not (Ask 'Stop building? What is built so far is kept.')) { return }
    Get-Process larp -ErrorAction SilentlyContinue | ForEach-Object { try { $_.Kill() } catch { } }
    $script:preparing = $null; Queue-Render
}
# what the first start offers for this PC: the console by the card's memory, and each option's recommended value
function Take-Recommended {
    if ($vram) { $values['state:console'] = $(if ($vram -lt 12) { 's' } else { 'x' }) }
    foreach ($id in @($rowsById.Keys)) { $r = $rowsById[$id]; if ($r.rec -and (For-Card $r)) { $values[$id] = [string]$r.rec } }
    # the list of changes is not opened here: the three steps stay in view, and the footer says how many there are
    Update-Status; Queue-Render
}

# --- the benchmark page ---
function Stamp-File([string]$t) { $t.Replace(' ', '_').Replace(':', '-') }
function Read-Runs {
    $csv = Join-Path $benchDir 'results.csv'; $runs = @()
    if (Test-Path $csv) {
        foreach ($l in (@(Get-Content $csv) | Select-Object -Skip 1 | Select-Object -Last 12)) {
            $f = $l -split ','
            if ($f.Count -lt 6) { continue }
            $inv = [Globalization.CultureInfo]::InvariantCulture
            $run = @{ t = $f[0]; sec = [double]::Parse($f[1], $inv); frames = [int][double]::Parse($f[2], $inv); avg = [double]::Parse($f[3], $inv); low1 = [double]::Parse($f[4], $inv); low01 = [double]::Parse($f[5], $inv); route = $(if ($f.Count -gt 10) { $f[10] } else { '' }); curve = $null; worst = $null; set = $null }
            $cf = Join-Path $benchDir "curves\$(Stamp-File $f[0]).csv"
            if (Test-Path $cf) { $rows = @(@(Get-Content $cf) | Select-Object -Skip 1 | ForEach-Object { , ($_ -split ',') } | Where-Object { $_.Count -eq 3 }); $run.curve = @($rows | ForEach-Object { [int]$_[1] }); $run.worst = @($rows | ForEach-Object { [double]::Parse($_[2], $inv) }) }
            $sf = Join-Path $benchDir "settings\$(Stamp-File $f[0]).ini"
            if (Test-Path $sf) { $part = ''; $run.set = @{ settings = @(); switches = @() }; foreach ($x in Get-Content $sf) { if ($x.StartsWith('[')) { $part = $x.Trim('[', ']') } elseif ($x -match '^(.+?) = (.*)$' -and -not $x.StartsWith(';') -and $run.set.ContainsKey($part)) { $run.set[$part] += , @($Matches[1], $Matches[2]) } } }
            $runs += $run
        }
    }
    , $runs
}
function Read-Routes {
    $routes = @()
    foreach ($folder in $benchDir, $givenDir) {
        if (-not (Test-Path $folder)) { continue }
        foreach ($f in Get-ChildItem $folder -Filter 'route-*.txt') {
            if ($f.Name -notmatch '^route-(\d+)\.txt$') { continue }
            $n = [int]$Matches[1]; if (@($routes | Where-Object { $_.n -eq $n }).Count) { continue }
            $lines = @(Get-Content $f.FullName)
            $end = @($lines | Where-Object { $_ -match '^end (\d+)' } | Select-Object -Last 1)
            $name = @($lines | Where-Object { $_ -match '^#\s*name:\s*(.*)$' } | Select-Object -Last 1)
            $routes += @{ n = $n; file = $f.FullName; given = ($folder -eq $givenDir); sec = $(if ($end.Count -and $end[0] -match '^end (\d+)') { [double]$Matches[1] / 1e6 } else { 0 }); name = $(if ($name.Count -and $name[0] -match '^#\s*name:\s*(.*)$') { $Matches[1].Trim() } else { '' }) }
        }
    }
    , @($routes | Sort-Object { $_.n })
}
function Route-Name($r) { if ($r.name) { $r.name } else { "Route $($r.n)" } }
# a route's name is a line "# name: ..." of its file (the game passes over "#" lines), so it travels with an export
function Rename-Route($r, [string]$name) {
    $lines = [System.Collections.Generic.List[string]]::new(); $lines.AddRange([string[]]@(Get-Content $r.file))
    for ($i = $lines.Count - 1; $i -ge 0; $i--) { if ($lines[$i] -match '^#\s*name:') { $lines.RemoveAt($i) } }
    if ($name.Trim()) { $lines.Insert([math]::Min(1, $lines.Count), "# name: $($name.Trim())") }
    # a route given with the package is left as it came: its copy in the data folder gets the name
    $to = $r.file; if ($r.given) { New-Item -ItemType Directory -Force $benchDir | Out-Null; $to = Join-Path $benchDir (Split-Path -Leaf $r.file) }
    [IO.File]::WriteAllLines($to, [string[]]$lines, $utf8)
}
function Start-Bench([int]$route) {
    if (-not $launchKnows) { Say 'This package''s start script cannot start a benchmark by itself yet.'; return }
    $a = @('-BenchRuns', "$($script:benchRuns)"); if ($route -gt 0) { $a += @('-BenchRoute', "$route") }; if ($script:benchFixed) { $a += '-BenchFixed' }
    Start-Game $a 'Benchmark'
}
$series = @('#338CED', '#00B894')
function Draw-Chart($canvas) {
    $runs = @($canvas.Tag); $canvas.Children.Clear()
    $cw = $canvas.ActualWidth; $ch = $canvas.Height
    if ($cw -lt 200 -or -not $runs.Count) { return }
    $mL = 34; $mR = $(if ($runs.Count -eq 1) { 92 } else { 14 }); $mT = 10; $mB = 26
    $n = ($runs | ForEach-Object { $_.curve.Count } | Measure-Object -Maximum).Maximum
    $top = [math]::Max(20, [math]::Ceiling((($runs | ForEach-Object { $_.curve } | Measure-Object -Maximum).Maximum) / 10) * 10)
    $script:chart = @{ canvas = $canvas; runs = $runs; n = $n; L = $mL; R = $mR; T = $mT; B = $mB; W = $cw; H = $ch; top = $top }
    $x = { param($sec) $mL + ($cw - $mL - $mR) * ($sec - 1) / [math]::Max(1, $n - 1) }; $y = { param($f) $mT + ($ch - $mT - $mB) * (1 - $f / $top) }
    $addLine = { param($x1, $y1, $x2, $y2, $color, $dash) $l = New-Object Windows.Shapes.Line; $l.X1 = $x1; $l.Y1 = $y1; $l.X2 = $x2; $l.Y2 = $y2; $l.Stroke = (Brush $color); $l.StrokeThickness = 1; if ($dash) { $l.StrokeDashArray = New-Object Windows.Media.DoubleCollection (, [double[]]@(4, 4)) }; [void]$canvas.Children.Add($l); $l }
    $addText = { param($s, $px, $py, $anchor, $color) $t = Text ([string]$s) 11 $color; $t.TextWrapping = 'NoWrap'; $t.Measure((New-Object Windows.Size 400, 40)); $w = $t.DesiredSize.Width
        [Windows.Controls.Canvas]::SetLeft($t, $(if ($anchor -eq 'end') { $px - $w } elseif ($anchor -eq 'middle') { $px - $w / 2 } else { $px })); [Windows.Controls.Canvas]::SetTop($t, $py); [void]$canvas.Children.Add($t) }
    for ($f = 0; $f -le $top; $f += $(if ($top -gt 60) { 20 } else { 10 })) { [void](& $addLine $mL (& $y $f) ($cw - $mR) (& $y $f) '#382849' $false); & $addText $f ($mL - 8) ((& $y $f) - 8) 'end' $dim }
    for ($sec = 10; $sec -le $n; $sec += 10) { & $addText "$sec s" (& $x $sec) ($ch - 20) 'middle' $dim }
    & $addText 'start' $mL ($ch - 20) 'start' $dim
    $i = 0
    foreach ($r in $runs) {
        $pl = New-Object Windows.Shapes.Polyline; $pl.Stroke = (Brush $series[$i]); $pl.StrokeThickness = 2; $pl.StrokeLineJoin = 'Round'
        for ($j = 0; $j -lt $r.curve.Count; $j++) { [void]$pl.Points.Add((New-Object Windows.Point (& $x ($j + 1)), (& $y $r.curve[$j]))) }
        [void]$canvas.Children.Add($pl); $i++
    }
    if ($runs.Count -eq 1) { [void](& $addLine $mL (& $y $runs[0].avg) ($cw - $mR) (& $y $runs[0].avg) '#B6A6C9' $true); & $addText ('average {0:N1}' -f $runs[0].avg) ($cw - $mR + 8) ((& $y $runs[0].avg) - 8) 'start' $muted }
    # under the pointer: the second, each run's frames in it and its longest frame
    $cross = & $addLine 0 $mT 0 ($ch - $mB) '#9784AC' $false; $cross.Visibility = 'Hidden'
    $tip = New-Object Windows.Controls.Border; $tip.Background = Brush '#211933'; $tip.BorderBrush = Brush '#463754'; $tip.BorderThickness = 1; $tip.CornerRadius = 6; $tip.Padding = '10,8'; $tip.Visibility = 'Hidden'; $tip.IsHitTestVisible = $false
    $tip.Child = New-Object Windows.Controls.StackPanel; [void]$canvas.Children.Add($tip); [Windows.Controls.Canvas]::SetTop($tip, 8)
    $script:chart.cross = $cross; $script:chart.tip = $tip
}
function Chart-Move($e) {
    $c = $script:chart; if (-not $c -or -not $c.cross) { return }
    $px = $e.GetPosition($c.canvas).X
    $sec = [int][math]::Min($c.n, [math]::Max(1, [math]::Round(1 + ($px - $c.L) / ($c.W - $c.L - $c.R) * ($c.n - 1))))
    $at = $c.L + ($c.W - $c.L - $c.R) * ($sec - 1) / [math]::Max(1, $c.n - 1)
    $c.cross.X1 = $at; $c.cross.X2 = $at; $c.cross.Visibility = 'Visible'
    $sp = $c.tip.Child; $sp.Children.Clear(); [void]$sp.Children.Add((Text "second $sec" 12 $ink 'Medium'))
    $i = 0
    foreach ($r in $c.runs) { if ($sec -le $r.curve.Count) { $t = Text "$($r.curve[$sec - 1]) fps$($dot)longest frame $([math]::Round($r.worst[$sec - 1])) ms" 12 (Brush $series[$i]); $t.TextWrapping = 'NoWrap'; [void]$sp.Children.Add($t) }; $i++ }
    $c.tip.Visibility = 'Visible'; $c.tip.Measure((New-Object Windows.Size 600, 200))
    [Windows.Controls.Canvas]::SetLeft($c.tip, $(if ($at -lt $c.W / 2) { $at + 12 } else { $at - 12 - $c.tip.DesiredSize.Width }))
}
function Load-Run($run) {
    foreach ($pair in $run.set.settings) {
        $id = "settings:$($pair[0])"; $r = $rowsById[$id]; if (-not $r) { continue }
        $v = [string]$pair[1] -replace ' \(environment\)$', ''
        $has = @($r.c) -contains 'default'
        if ($v.StartsWith('title')) { $v = 'default' } elseif ($v.StartsWith('default (')) { $v = $(if ($has) { 'default' } elseif ($r.dflt) { [string]$r.dflt } else { $values[$id] }) }
        if ($v -eq 'default' -and -not $has -and -not $r.free) { $v = $(if ($r.dflt) { [string]$r.dflt } else { $values[$id] }) }
        if ($r.free -or @($r.c) -contains $v) { $values[$id] = $v }
    }
    if ((Changed-Ids).Count) { $script:showChanges = $true; Queue-Render } else { Say 'The launcher''s options are already those of this run.' }
    Update-Status; Queue-Render
}
function Key-Values($pairs) {
    $w = New-Object Windows.Controls.WrapPanel
    if (-not @($pairs).Count) { [void]$w.Children.Add((Mono 'none')); return $w }
    foreach ($p in $pairs) {
        $d = New-Object Windows.Controls.DockPanel; $d.Width = 250; $d.Margin = '0,0,28,0'
        $b = New-Object Windows.Controls.Border; $b.BorderBrush = $line; $b.BorderThickness = '0,0,0,1'; $b.Padding = '0,4'
        $v = Mono ([string]$p[1]) 12 $ink; $v.TextWrapping = 'NoWrap'; [Windows.Controls.DockPanel]::SetDock($v, 'Right'); [void]$d.Children.Add($v)
        $k = Mono ([string]$p[0]); $k.TextWrapping = 'NoWrap'; $k.TextTrimming = 'CharacterEllipsis'; $k.Margin = '0,0,12,0'; [void]$d.Children.Add($k)
        $b.Child = $d; [void]$w.Children.Add($b)
    }
    $w
}
function Show-Bench {
    $c = $ui.Content; $runs = Read-Runs; $routes = Read-Routes
    [void]$c.Children.Add((Heading 'Run'))
    [void]$c.Children.Add((Plain-Row 'Camera ride' 'Starts the game. Once you are in the world (Enter at the title screen), the rides start by themselves, with weather and time of day fixed; every frame is measured, and the game closes after the last ride. Nothing else should run meanwhile.' (Btn 'Start benchmark' 0 { param($s, $e) Start-Bench 0 } -Light)))
    [void]$c.Children.Add((Plain-Row 'Runs' 'Rides in a row. Three give a steadier average than one.' (Segs @(@(1, '1'), @(3, '3'), @(5, '5')) "$($script:benchRuns)" { param($s, $e) $script:benchRuns = [int]$s.Tag })))
    [void]$c.Children.Add((Plain-Row 'Settings for the run' 'Yours, or fixed ones to compare PCs and builds: 1920x1080, FSR native, 60 fps cap, no frame generation, full textures. Your own settings stay as they are.' (Segs @(@('mine', 'mine'), @('fixed', 'fixed for comparing')) $(if ($script:benchFixed) { 'fixed' } else { 'mine' }) { param($s, $e) $script:benchFixed = ($s.Tag -eq 'fixed') })))
    [void]$c.Children.Add((Heading 'Routes'))
    foreach ($r in $routes) {
        $left = New-Object Windows.Controls.StackPanel
        if ($script:renaming -eq $r.n) {
            $box = New-Object Windows.Controls.TextBox; $box.Style = $win.Resources['Box']; $box.Width = 300; $box.HorizontalAlignment = 'Left'; $box.Text = $r.name; $box.MaxLength = 40; $box.Tag = $r
            $box.Add_KeyDown({ param($s, $e) if ($e.Key -eq 'Return') { Rename-Route $s.Tag $s.Text; $script:renaming = 0; Queue-Render } elseif ($e.Key -eq 'Escape') { $script:renaming = 0; Queue-Render } })
            $box.Add_LostFocus({ param($s, $e) if ($script:renaming -eq $s.Tag.n) { Rename-Route $s.Tag $s.Text; $script:renaming = 0; Queue-Render } })
            $box.Add_Loaded({ param($s, $e) [void]$s.Focus(); $s.SelectAll() })
            [void]$left.Children.Add($box)
        } else { [void]$left.Children.Add((Text (Route-Name $r) 14 $null 'Medium')) }
        $a = Text "$(if ($r.name) { "Route $($r.n)$($dot)" })$([math]::Round($r.sec)) seconds" 13 $muted; $a.Margin = '0,2,0,0'; [void]$left.Children.Add($a)
        $bs = New-Object Windows.Controls.StackPanel; $bs.Orientation = 'Horizontal'
        [void]$bs.Children.Add((Btn 'Start' $r.n { param($s, $e) Start-Bench ([int]$s.Tag) } -Light))
        $b = Btn 'Rename' $r.n { param($s, $e) $script:renaming = [int]$s.Tag; Queue-Render }; $b.Margin = '4,0,0,0'; [void]$bs.Children.Add($b)
        $b = Btn 'Export' $r { param($s, $e)
            $dlg = New-Object System.Windows.Forms.SaveFileDialog; $dlg.Filter = 'larp benchmark route (*.txt)|*.txt'
            $dlg.FileName = (((Route-Name $s.Tag) -replace '[^A-Za-z0-9 _\-]', '').Trim() -replace ' +', '-').ToLowerInvariant() + '.txt'
            if ($dlg.ShowDialog() -eq 'OK') { Copy-Item -LiteralPath $s.Tag.file -Destination $dlg.FileName -Force } }
        $b.Margin = '4,0,0,0'; [void]$bs.Children.Add($b)
        [void]$c.Children.Add((Frame-Row $left $bs))
    }
    [void]$c.Children.Add((Plain-Row 'Add a route' 'Record your own in the game (F10, Benchmark, Record a new route; F11 ends it), or import a route file somebody gave you. There is no limit; a new route never replaces one that is there. A route''s name is kept in its file, so it goes along when you export it.' (Btn 'Import a route' $null {
        $dlg = New-Object System.Windows.Forms.OpenFileDialog; $dlg.Filter = 'larp benchmark route (*.txt)|*.txt'
        if ($dlg.ShowDialog() -ne 'OK') { return }
        $first = @(Get-Content -LiteralPath $dlg.FileName -TotalCount 1)
        if (-not ($first.Count -and $first[0] -match '^larp-benchmark-route \d+')) { Say 'That file is not a larp benchmark route.'; return }
        New-Item -ItemType Directory -Force $benchDir | Out-Null
        $next = 1 + ((Read-Routes | ForEach-Object { $_.n } | Measure-Object -Maximum).Maximum -as [int])
        Copy-Item -LiteralPath $dlg.FileName -Destination (Join-Path $benchDir "route-$next.txt"); Queue-Render })))
    if (-not $runs.Count) { $t = Text 'No run yet. Start a benchmark and its result is shown here.' 14 $muted; $t.Margin = '0,24,0,0'; [void]$c.Children.Add($t); return }
    # the last result: the runs of the newest start (those within three minutes of each other)
    [void]$c.Children.Add((Heading 'Last result'))
    $newest = @($runs); [array]::Reverse($newest); $group = @()
    foreach ($r in $newest) { if ($group.Count -and [math]::Abs(([datetime]$group[-1].t - [datetime]$r.t).TotalSeconds) -gt 180) { break }; $group += $r }
    $big = New-Object Windows.Controls.StackPanel; $big.Orientation = 'Horizontal'; $big.Margin = '0,6,0,10'
    foreach ($p in @(@(('{0:N1}' -f ($group | ForEach-Object { $_.avg } | Measure-Object -Average).Average), 'fps average'), @(('{0:N1}' -f ($group | ForEach-Object { $_.low1 } | Measure-Object -Average).Average), '1 % low'), @(('{0:N1}' -f ($group | ForEach-Object { $_.low01 } | Measure-Object -Average).Average), '0.1 % low'), @("$($group.Count)", $(if ($group.Count -eq 1) { 'run' } else { 'runs' })))) {
        $sp = New-Object Windows.Controls.StackPanel; $sp.Margin = '0,0,40,0'; [void]$sp.Children.Add((Mono $p[0] 32 $ink)); [void]$sp.Children.Add((Mono $p[1])); [void]$big.Children.Add($sp)
    }
    [void]$c.Children.Add($big)
    # the frame rate over the ride: the newest run, or the one or two picked below
    [void]$c.Children.Add((Heading 'Frame rate over the ride'))
    $shown = if ($script:drawn.Count) { @($runs | Where-Object { $script:drawn -contains $_.t -and $_.curve }) } else { @($newest | Where-Object { $_.curve } | Select-Object -First 1) }
    if ($shown.Count) {
        $legend = New-Object Windows.Controls.WrapPanel; $legend.Margin = '0,0,0,8'; $i = 0
        foreach ($r in $shown) {
            $sw = New-Object Windows.Controls.Border; $sw.Width = 16; $sw.Height = 2; $sw.Background = Brush $series[$i]; $sw.VerticalAlignment = 'Center'; $sw.Margin = '0,0,8,0'
            $t = Text ("$($r.t.Substring(5, 11)) UTC$($dot){0:N1} fps average$($dot)1 % low {1:N1}" -f $r.avg, $r.low1) 13 $muted; $t.Margin = '0,0,24,0'
            [void]$legend.Children.Add($sw); [void]$legend.Children.Add($t); $i++
        }
        [void]$c.Children.Add($legend)
        $canvas = New-Object Windows.Controls.Canvas; $canvas.Height = 230; $canvas.Background = [Windows.Media.Brushes]::Transparent; $canvas.Tag = $shown; $canvas.ClipToBounds = $true
        $canvas.Add_SizeChanged({ param($s, $e) Draw-Chart $s }); $canvas.Add_MouseMove({ param($s, $e) Chart-Move $e })
        $canvas.Add_MouseLeave({ if ($script:chart -and $script:chart.cross) { $script:chart.cross.Visibility = 'Hidden'; $script:chart.tip.Visibility = 'Hidden' } })
        [void]$c.Children.Add($canvas)
    } else { [void]$c.Children.Add((Text 'No run has its curve yet: the game writes one from this version on. Start a benchmark and its frame rate is drawn here second by second.' 13 $muted)) }
    $cmp = 'The newest run is drawn. "Draw" on a run below draws that one; two of them are compared. Runs of older versions have their numbers only.'
    if ($shown.Count -eq 2 -and $script:drawn.Count) {
        $a = $shown[0]; $b = $shown[1]; $d = $b.avg - $a.avg
        $cmp = ('The later run is {0:+0.0;-0.0} fps ({1:+0;-0} %) against the earlier one; 1 % low {2:N1} -> {3:N1}.' -f $d, (100 * $d / $a.avg), $a.low1, $b.low1)
        if ($a.set -and $b.set) {
            $xa = @{}; $xb = @{}; foreach ($p in @($a.set.settings) + @($a.set.switches)) { $xa[$p[0]] = $p[1] }; foreach ($p in @($b.set.settings) + @($b.set.switches)) { $xb[$p[0]] = $p[1] }
            $diff = @(@($xa.Keys) + @($xb.Keys) | Sort-Object -Unique | Where-Object { $xa[$_] -ne $xb[$_] } | ForEach-Object { "$($_ -replace '^LARP_', ''): $(if ($xa[$_]) { $xa[$_] } else { 'not set' }) -> $(if ($xb[$_]) { $xb[$_] } else { 'not set' })" })
            $cmp += $(if ($diff.Count) { " Set differently: $($diff -join ', ')." } else { ' Both were measured with the same settings.' })
        }
    } elseif ($script:drawn.Count -eq 1) { $cmp = 'One run drawn: pick a second one to compare.' }
    $ct = Text $cmp 13 $muted; $ct.Margin = '0,10,0,0'; [void]$c.Children.Add($ct)
    # the runs
    [void]$c.Children.Add((Heading 'Runs'))
    $widths = @(-1, 110, 90, 90, 80, 150, 190)
    $mk = { param($cells, $isHead)
        $g = New-Object Windows.Controls.Grid
        foreach ($w in $widths) { $cd = New-Object Windows.Controls.ColumnDefinition; $cd.Width = $(if ($w -lt 0) { New-Object Windows.GridLength 1, 'Star' } else { New-Object Windows.GridLength $w }); [void]$g.ColumnDefinitions.Add($cd) }
        for ($i = 0; $i -lt $cells.Count; $i++) {
            $x = $cells[$i]; if ($x -is [string]) { $x = $(if ($isHead) { Text $x.ToUpperInvariant() 12 $dim 'Medium' } elseif ($i -eq 1) { Mono $x 15 $ink } else { Text $x 14 $(if ($i -eq 0) { $muted } else { $ink }) }) }
            if ($i -gt 0) { $x.HorizontalAlignment = 'Right' }; $x.VerticalAlignment = 'Center'; [Windows.Controls.Grid]::SetColumn($x, $i); [void]$g.Children.Add($x)
        }
        $b = New-Object Windows.Controls.Border; $b.BorderBrush = $line; $b.BorderThickness = '0,0,0,1'; $b.Padding = '0,8'; $b.Child = $g; $b }
    [void]$c.Children.Add((& $mk @('When', 'Average fps', '1 % low', '0.1 % low', 'Frames', 'Route', '') $true))
    foreach ($r in $newest) {
        $route = if (-not $r.route) { '-' } elseif ($r.route -eq 'all') { if ($routes.Count -eq 1) { Route-Name $routes[0] } else { 'all routes' } } else { $m = @($routes | Where-Object { "$($_.n)" -eq $r.route }); if ($m.Count) { Route-Name $m[0] } else { "route $($r.route)" } }
        $act = New-Object Windows.Controls.StackPanel; $act.Orientation = 'Horizontal'
        if ($r.curve) { [void]$act.Children.Add((Btn $(if ($script:drawn -contains $r.t) { 'Drawn' } else { 'Draw' }) $r.t { param($s, $e) $script:drawn = $(if ($script:drawn -contains $s.Tag) { @($script:drawn | Where-Object { $_ -ne $s.Tag }) } else { @(@($script:drawn) + $s.Tag | Select-Object -Last 2) }); Queue-Render } -Small)) }
        if ($r.set) { $b = Btn 'Settings' $r.t { param($s, $e) $script:opened = $(if ($script:opened -contains $s.Tag) { @($script:opened | Where-Object { $_ -ne $s.Tag }) } else { @($script:opened) + $s.Tag }); Queue-Render } -Small; $b.Margin = '4,0,0,0'; [void]$act.Children.Add($b) }
        if (-not $r.curve -and -not $r.set) { [void]$act.Children.Add((Text 'numbers only' 12 $dim)) }
        $rowEl = & $mk @("$($r.t) UTC", ('{0:N2}' -f $r.avg), ('{0:N2}' -f $r.low1), ('{0:N2}' -f $r.low01), "$($r.frames)", $route, $act) $false
        if ($script:drawn -contains $r.t) { $rowEl.Background = Brush '#402450' }
        [void]$c.Children.Add($rowEl)
        if ($r.set -and $script:opened -contains $r.t) {
            # what the run was measured with: the game writes it beside the result
            $d = New-Object Windows.Controls.StackPanel; $d.Margin = '0,10,0,14'
            $head = New-Object Windows.Controls.DockPanel
            $lb = Btn 'Load these settings' $r { param($s, $e) Load-Run $s.Tag } -Small; [Windows.Controls.DockPanel]::SetDock($lb, 'Right'); [void]$head.Children.Add($lb)
            [void]$head.Children.Add((Text 'What this run was measured with. Loading puts its options into the launcher as changes: nothing is written until you save.' 13 $muted)); [void]$d.Children.Add($head)
            $mine = @($r.set.settings | Where-Object { -not ([string]$_[1]).StartsWith('title') })
            $h = Text 'Options not left to the game' 13 $ink 'Medium'; $h.Margin = '0,8,0,2'; [void]$d.Children.Add($h); [void]$d.Children.Add((Key-Values $mine))
            $h = Text 'Switches larp was started with' 13 $ink 'Medium'; $h.Margin = '0,8,0,2'; [void]$d.Children.Add($h); [void]$d.Children.Add((Key-Values @($r.set.switches | ForEach-Object { , @(($_[0] -replace '^LARP_', ''), $_[1]) })))
            $ex = New-Object Windows.Controls.Expander; $ex.Header = "All $(@($r.set.settings).Count) options"; $ex.Foreground = $ink; $ex.Margin = '0,8,0,0'; $ex.Content = (Key-Values $r.set.settings); [void]$d.Children.Add($ex)
            [void]$c.Children.Add($d)
        }
    }
}

# --- the tools of the Maintenance page ---
# Settings to keep or to share: the options of these pages, as a small text file. Display, the keys, the console,
# the game's folder and the saves are not in it; neither are the tester's switches and the cache's folder,
# which a file from somebody else should not set.
$shareTabs = 'Graphics', 'Upscaling and frames', 'All graphics options', 'Maintenance'
function Share-Ids {
    $ids = @()
    foreach ($t in $data.tabs) { if ($shareTabs -contains $t.name) { foreach ($sec in $t.sections) { foreach ($r in $sec.rows) {
        $id = Row-Id $r
        if ((For-Card $r) -and $id -notin 'launcher:advanced', 'launcher:cache_dir' -and $ids -notcontains $id) { $ids += $id }
    } } } }
    $ids
}
function Export-Profile([string]$path) {
    $lines = @("; larp-amd settings: $($shareTabs -join ', ')", "; made $(Get-Date -Format 'yyyy-MM-dd') on $gpu. Import it in the launcher: Maintenance, Import settings.")
    foreach ($src in 'settings', 'options', 'launcher') {
        $mine = @(Share-Ids | Where-Object { $_.StartsWith("${src}:") } | Sort-Object)
        if ($mine.Count) { $lines += "[$src]"; foreach ($id in $mine) { $lines += "$($rowsById[$id].k) = $($values[$id])" } }
    }
    [IO.File]::WriteAllLines($path, [string[]]$lines, $utf8)
}
# How many options of the file were taken; each becomes a change to look over. A key that is not one of the
# four pages' options, or a value its option does not have, is passed over.
function Import-Profile([string]$path) {
    $allowed = Share-Ids; $src = ''; $taken = 0; $seen = 0
    foreach ($line in [IO.File]::ReadAllLines($path)) {
        $t = ($line -replace "^$([char]0xFEFF)", '' -replace ';.*$', '').Trim()
        if ($t -match '^\[(settings|options|launcher)\]$') { $src = $Matches[1]; continue }
        if (-not $src -or $t -notmatch '^([a-z0-9_]+)\s*=\s*(.*)$') { continue }
        $seen++; $id = "${src}:$($Matches[1])"; $v = $Matches[2].Trim(); $r = $rowsById[$id]
        if ($allowed -notcontains $id -or $v.Length -gt 200) { continue }
        if ($r.free -or @($r.c) -contains $v -or ($r.custom -and $v -match [string]$r.custom.pattern) -or ($v -eq 'default' -and $r.src -eq 'settings' -and -not $r.dflt)) { $values[$id] = $v; $taken++ }
    }
    @{ seen = $seen; taken = $taken }
}
function System-Info {
    $l = @("graphics: $gpu$(if ($vram) { ", $vram GB" })$(if ($driver) { ", driver $driver" })")
    if ($cpu) { $l += "cpu:      $($cpu.Name.Trim()), $($cpu.NumberOfLogicalProcessors) threads" }
    if ($ram) { $l += "ram:      $ram GB" }
    if ($commitGb) { $l += "commit:   $commitGb GB (RAM plus page file, page file $(if ($pageFixed) { 'of a fixed size' } else { 'sized by Windows' }))" }
    try { $os = Get-CimInstance Win32_OperatingSystem; $l += "windows:  $($os.Caption) (build $($os.BuildNumber))" } catch { }
    $l += "console:  Xbox Series $(if ($values['state:console'] -eq 's') { 'S' } else { 'X' })"
    if ($ui.Version.Text) { $l += "larp-amd: $($ui.Version.Text)" }
    $set = @($rowsById.Keys | Sort-Object | Where-Object { $values[$_] -ne (Default-Of $rowsById[$_]) -and $_ -ne 'launcher:cache_dir' } | ForEach-Object { "$($rowsById[$_].k)=$($values[$_])" })
    $l += "options not at their default: $(if ($set.Count) { $set -join ' ' } else { 'none' })"
    $l -join "`r`n"
}
function Run-Tool([string]$what) {
    switch ($what) {
        'repair' {
            if (Get-Process larp -ErrorAction SilentlyContinue) { Say 'The game is running: close it first.'; return }
            if (-not (Ask "Move the shader cache aside? The next start builds every shader again (about 20 minutes).`nThe old cache stays in the cache folder under a name ending in .aside-<time>, to delete when all is well.")) { return }
            $stamp = Get-Date -Format 'yyyyMMdd-HHmmss'; $n = 0
            foreach ($d in 'shaders', 'pipelines') { $p = Join-Path (Cache-Dir) $d; if (Test-Path $p) { Rename-Item -LiteralPath $p -NewName "$d.aside-$stamp"; $n++ } }
            Say $(if ($n) { 'Done. The next start builds the shaders again.' } else { 'There is no shader cache yet.' }); $script:sizeTask = [LarpLauncher3.Native]::DirSizeAsync((Cache-Dir))
        }
        'movecache' {
            if (Get-Process larp -ErrorAction SilentlyContinue) { Say 'The game is running: close it first.'; return }
            $pick = New-Object System.Windows.Forms.FolderBrowserDialog; $pick.Description = 'The folder the shader cache moves to (an empty folder on a drive with room for it)'
            if ($pick.ShowDialog() -ne 'OK') { return }
            $to = $pick.SelectedPath; $from = Cache-Dir
            if ($to.TrimEnd('\') -ieq $from.TrimEnd('\')) { return }
            if (@(Get-ChildItem -LiteralPath $to -Force -ErrorAction SilentlyContinue).Count) { Say 'That folder is not empty: pick an empty one.'; return }
            if (-not (Ask "Move the shader cache$(if ($script:sizeText) { " ($($script:sizeText))" }) from`n$from`nto`n$to ?`nA window shows the copying; leave the launcher open until it is done.")) { return }
            if (!(Save-Changes)) { return }
            $script:moving = @{ to = $to; proc = (Start-Process robocopy.exe -ArgumentList "`"$from`"", "`"$to`"", '/E', '/MOVE', '/R:1', '/W:1', '/NFL', '/NDL' -PassThru) }
        }
        'logszip' {
            # logs\*.log and *.err (the game's own lines are in play.log.err while it runs or after a hard stop),
            # options.ini and the game's settings in one zip, the Windows user name taken out. A file that cannot be
            # read (the game still holds it) says so in its place; nothing here may end the launcher.
            try {
                $files = @(Get-ChildItem $logsDir -File -ErrorAction SilentlyContinue | Where-Object { $_.Name -match '\.(log|err)$' })
                $files += @(Get-Item $ini, $state -ErrorAction SilentlyContinue)
                $files += @(Get-ChildItem (Join-Path $Root 'data') -Recurse -Include settings.ini, crashes.log -ErrorAction SilentlyContinue)
                if (-not $files.Count) { Say 'No logs yet: start the game once.'; return }
                $tmp = Join-Path $env:TEMP ('larp-logs-' + [guid]::NewGuid().ToString('n')); New-Item -ItemType Directory -Force $tmp | Out-Null
                foreach ($f in $files) {
                    $text = try {
                        $fs = [IO.File]::Open($f.FullName, [IO.FileMode]::Open, [IO.FileAccess]::Read, [IO.FileShare]::ReadWrite)
                        try { $sr = New-Object IO.StreamReader($fs); $sr.ReadToEnd() } finally { $fs.Dispose() }
                    } catch { "not read: $($_.Exception.Message)" }
                    $text = ([string]$text).Replace("\Users\$env:USERNAME", '\Users\<user>').Replace("/Users/$env:USERNAME", '/Users/<user>')
                    [IO.File]::WriteAllText((Join-Path $tmp $f.Name), $text)
                }
                [IO.File]::WriteAllText((Join-Path $tmp 'system-info.txt'), (System-Info))
                $made = Join-Path $Root ('larp-logs-' + (Get-Date -Format 'yyyyMMdd-HHmmss') + '.zip')
                Compress-Archive -Path (Join-Path $tmp '*') -DestinationPath $made -Force
                Remove-Item -Recurse -Force $tmp -ErrorAction SilentlyContinue
                Start-Process explorer.exe "/select,`"$made`""
            } catch {
                Say "The logs could not be zipped: $($_.Exception.Message)`nThe logs folder opens instead: attach play.log from it."
                try { New-Item -ItemType Directory -Force $logsDir | Out-Null; Start-Process explorer.exe $logsDir } catch { }
            }
        }
        'sysinfo' { [Windows.Clipboard]::SetText((System-Info)); Say 'Copied. Paste it into your report.' }
        'logs' { New-Item -ItemType Directory -Force $logsDir | Out-Null; Start-Process explorer.exe $logsDir }
        'export' {
            $dlg = New-Object System.Windows.Forms.SaveFileDialog; $dlg.Filter = 'larp-amd settings (*.ini)|*.ini'; $dlg.FileName = 'larp-amd-settings-' + (Get-Date -Format 'yyyyMMdd') + '.ini'
            if ($dlg.ShowDialog() -eq 'OK') { try { Export-Profile $dlg.FileName; Say "Saved to:`n$($dlg.FileName)`n`nIn it: the options of $($shareTabs -join ', '). Display, keys, the game's folder and saves are not." } catch { Say "Not exported: $($_.Exception.Message)" } }
        }
        'import' {
            $dlg = New-Object System.Windows.Forms.OpenFileDialog; $dlg.Filter = 'larp-amd settings (*.ini)|*.ini'
            if ($dlg.ShowDialog() -ne 'OK') { return }
            try { $got = Import-Profile $dlg.FileName } catch { Say "Not imported: $($_.Exception.Message)"; return }
            if (-not $got.seen) { Say 'There are no larp-amd settings in that file.'; return }
            $n = (Changed-Ids).Count
            $script:showChanges = [bool]($n); Update-Status; Queue-Render
            Say $(if ($n) { "$($got.taken) of the file's $($got.seen) options were read; $n differ from yours and are listed below as changes. Nothing is written until you save." } else { "The file's options are the ones you have already." })
        }
        'save' {
            $warning = Get-SaveBlocker
            if ($warning) { Say $warning; return }
            $pick = New-Object System.Windows.Forms.FolderBrowserDialog; $pick.Description = 'The "saves" folder of another larp install (data\7952987A\saves)'
            if ($pick.ShowDialog() -ne 'OK') { return }
            $from = $pick.SelectedPath; $to = Join-Path $Root 'data\7952987A\saves'
            if ((Split-Path $from -Leaf) -ne 'saves' -or -not @(Get-ChildItem -LiteralPath $from -Recurse -File -ErrorAction SilentlyContinue).Count) { Say 'Pick a folder named "saves" that has a save in it.'; return }
            if ($from.TrimEnd('\') -ieq $to.TrimEnd('\')) { return }
            if (-not (Ask "Replace your save with the one in`n$from ?`nYours is kept beside it as saves-before-import-<time>.")) { return }
            if (Test-Path $to) { Rename-Item -LiteralPath $to -NewName ('saves-before-import-' + (Get-Date -Format 'yyyyMMdd-HHmmss')) }
            Copy-Item -LiteralPath $from -Destination $to -Recurse
            Say 'The save is imported.'
        }
        'resetgame' { foreach ($id in @($rowsById.Keys)) { if ($rowsById[$id].src -eq 'settings') { $values[$id] = Default-Of $rowsById[$id] } }; $script:showChanges = [bool]((Changed-Ids).Count); Update-Status; Queue-Render }
        'resetall' { foreach ($id in @($rowsById.Keys)) { if ($id -ne 'launcher:cache_dir') { $values[$id] = Default-Of $rowsById[$id] } }; $script:showChanges = [bool]((Changed-Ids).Count); Update-Status; Queue-Render }
    }
}
function Show-Tools {
    $c = $ui.Content
    $cache = Cache-Dir
    $groups = @(
        @('Shaders', @(
            @('Repair the shaders', 'For a picture that looks broken or a crash while loading: moves the shader cache aside. The next start builds everything again.', 'Repair', 'repair'),
            @('Shader cache folder', "Where the built shaders are kept$(if ($script:sizeText) { " ($($script:sizeText) now)" }): $cache. Pick an empty folder on another drive and the cache moves there; nothing is built again.", 'Move', 'movecache'))),
        @('Reports', @(
            @('Save logs as a zip', 'The newest logs, your settings and the system info in one zip, your Windows user name taken out, to attach to a report.', 'Save zip', 'logszip'),
            @('Copy system info', 'Card, driver, memory, console profile and every option that is not at its default, as text to paste into a report.', 'Copy', 'sysinfo'),
            @('Logs folder', 'Every run writes a log and the settings it used.', 'Open', 'logs'))),
        @('Settings and saves', @(
            @('Export settings', 'The options of Graphics, Upscaling and frames, All graphics options and Maintenance in one small file, to keep or to share. Display, keys, the game''s folder and saves are left out.', 'Export', 'export'),
            @('Import settings', 'Reads such a file and lists what differs from yours as changes to look over: nothing is written until you save.', 'Import', 'import'),
            @('Import a saves folder', 'Legacy import replaces only the saves folder. For complete backups and restores, use Save Manager.', 'Import', 'save'),
            @('Reset the in-game options', 'Everything of F10 back to the game''s own values, as changes to look over: nothing is written until you save.', 'Reset', 'resetgame'),
            @('Reset everything', 'Every option back to its default, as changes to look over. The game''s folder, the shader cache and your saves stay.', 'Reset', 'resetall'))))
    foreach ($g in $groups) {
        [void]$c.Children.Add((Heading $g[0]))
        foreach ($t in $g[1]) { $b = Btn $t[2] $t[3] { param($s, $e) Run-Tool $s.Tag }; if ($t[3] -eq 'movecache' -and -not $launchKnows) { $b.IsEnabled = $false }; [void]$c.Children.Add((Plain-Row $t[0] $t[1] $b)) }
    }
}

# --- the pages ---
function Get-LastLatencyReport([string]$path) {
    if (!(Test-Path -LiteralPath $path -PathType Leaf)) { return 'No completed session log yet.' }
    try {
        $info = Get-Item -LiteralPath $path
        if ($info.Length -gt 64MB) { return 'Large session log. Check logs\play.log for driver status.' }
        $logText = [IO.File]::ReadAllText($path)
        if ($logText -match 'XeLL frame sleep failed|XeLL low latency request failed|Anti-Lag 2 requested but unavailable|driver refused the mode|did not take the context') { return 'Latency setup warning. Check logs\play.log.' }
        if ($logText -match 'XeLL low latency mode accepted' -and $logText -match 'XeLL frame sleep succeeded' -and $logText -match 'XeSS frame generation: generating shown=[2-9]') { return 'XeLL active with XeSS frame generation.' }
        if ($logText -match 'XeSS frame generation: generating shown=[2-9]') { return 'XeSS generated frames. This runtime cannot confirm XeLL sleep status.' }
        $contexts = [regex]::Matches($logText,'FSR frame generation: context made [^\r\n]*?version=([\d.]+)')
        if ($contexts.Count) {
            $ctx = $contexts[$contexts.Count - 1]
            $tail = $logText.Substring($ctx.Index)
            $version = $ctx.Groups[1].Value
            $events = [regex]::Matches($logText,'Anti-Lag 2: [^\r\n]*(?:on=true|on=false|started, off)')
            $al = 'unconfirmed'
            if ($events.Count) {
                $al = if ($events[$events.Count - 1].Value -match "AMD's swap chain on=true") {'on'} elseif ($events[$events.Count - 1].Value -match 'on=false|started, off') {'off'} else {'unconfirmed'}
            }
            $fg = if ($tail -match 'frame generation FSR 2x:.*?\([1-9][0-9.]* generated\)') {'2x recorded'} else {'context only'}
            $samples = [regex]::Matches($tail,'tagged=(\d+) missing=(\d+)')
            $hud = 'HUD unverified'
            if ($samples.Count) {
                $last = $samples[$samples.Count - 1]
                $hud = "Last HUD sample $($last.Groups[1].Value) tagged, $($last.Groups[2].Value) missing"
            }
            $fix = if ($logText -match 'FSR frame generation fixes: AMD.s passes not found; off') { ' | Motion fixes unavailable' } else { '' }
            return "FSR FG $version ($fg) | Anti-Lag 2 $al | $hud$fix"

        }
        return 'No combined latency mode confirmed.'
    } catch { return 'Session log unavailable.' }
}

$latencyReport = Get-LastLatencyReport (Join-Path $Root "logs\play.log")
function Show-Experiments {
    $active = @($expRows | Where-Object { $values[(Row-Id $_)] -ne 'off' })
    if ($values['launcher:exp_latency'] -ne 'default') { $active += 'latency' }
    foreach ($extra in 'exp_spotify','exp_leonida','exp_trainer','exp_otter','exp_otter_mods') { if ($values['launcher:' + $extra] -eq 'on') { $active += $extra } }
    $summary = switch ($active.Count) {
        0 { 'All experiments off' }
        1 { '1 experiment selected' }
        default { "$($active.Count) experiments selected" }
    }
    $reset = Btn 'Turn all off' $null {
        foreach ($row in $expRows) { $values[(Row-Id $row)] = 'off' }
        $values['launcher:exp_latency'] = 'default'
        $values['launcher:exp_trainer'] = 'off'
        $values['launcher:exp_otter'] = 'off'
        $values['launcher:exp_otter_mods'] = 'off'
        $values['launcher:exp_leonida'] = 'off'
        $values['launcher:exp_spotify'] = 'off'
        $values['launcher:exp_ds_police_radio'] = 'off'
        Update-Status
        Render $true
    }
    $reset.IsEnabled = $active.Count -gt 0
    $guide = New-Object Windows.Controls.StackPanel
    [void]$guide.Children.Add((Text $summary 17 $accent 'SemiBold'))
    $hint = Text 'Save and restart after each change. Compare the same route with one experiment at a time. Turning all off keeps your audio tuning for later.' 13 $muted
    $hint.Margin = '0,5,0,0'
    [void]$guide.Children.Add($hint)
    [void]$guide.Children.Add((Text ("Last session · " + $latencyReport) 13 $muted))
    $included = Text 'Built in   ' 13 $muted
    $included.Margin = '0,5,0,0'
    [void]$included.Inlines.Add('Menu shortcuts ')
    [void]$included.Inlines.Add((New-TopicLink 1189))
    [void]$included.Inlines.Add(' and automatic PlayStation prompts ')
    [void]$included.Inlines.Add((New-TopicLink 1191))
    [void]$included.Inlines.Add(' with Prompts set to Auto. Vibration follows the last input even with fixed prompts.')
    [void]$guide.Children.Add($included)
    $panel = Frame-Row $guide $reset '18,14'
    $panel.Background = Brush '#302039'; $panel.BorderBrush = Brush '#5D3357'
    $panel.BorderThickness = '1'; $panel.CornerRadius = '8'
    [void]$ui.Content.Children.Add($panel)
    $visible = foreach ($section in $expTab.sections) {
        if (($section.name -eq 'Audio' -and $values['launcher:exp_audio_offload'] -ne 'on') -or
            ($section.name -eq 'DualSense' -and $values['launcher:exp_ds_speaker'] -ne 'on')) {
            [pscustomobject]@{ name=$section.name; rows=@($section.rows[0]) }
        } else { $section }
    }
    Show-Rows $visible
}
function Show-Rows($sections, [string]$q = '') {
    $c = $ui.Content
    if (-not @($sections).Count) { $t = Text 'No option matches that search.' 14 $muted; $t.Margin = '0,24,0,0'; [void]$c.Children.Add($t); return }
    $help = $true
    foreach ($s in $sections) {
        $rows = @($s.rows | Where-Object { For-Card $_ }); if (-not $rows.Count) { continue }
        [void]$c.Children.Add((Heading (([string]$s.name) -replace ' \(several keys.*\)$', '')))
        if ($help -and $script:tab -ne 'Controls' -and -not $q -and $rows[0].src -eq 'controls') { $help = $false; $h = Text 'Click a key and press the new one. + adds a second key, Delete removes one. A key used twice in one group is marked.' 13 $muted; $h.Margin = '0,0,0,8'; [void]$c.Children.Add($h) }
        foreach ($r in $rows) { [void]$c.Children.Add((New-Row $r $q $s)) }
    }
}
function Render([bool]$keep = $false) {
    $at = $ui.Scroll.VerticalOffset
    $q = $ui.Search.Text.Trim().ToLowerInvariant()
    $ui.Content.Children.Clear(); $script:chart = $null
    $list = $script:showChanges -and -not $q
    $archives = $script:tab -eq 'Save Manager'
    if (!$archives) { $script:archiveIndex = $null; $script:archiveNotice = '' }
    $editingArchive = $archives -and $script:archiveEditor -and !$list
    $ui.Search.IsEnabled = !$editingArchive
    $ui.SearchHint.Text = if ($archives) { 'Search names, notes or slots' } else { 'Search all options' }
    $ui.Title.Text = $(if ($q) { 'Search' } elseif ($list) { 'Changes' } else { $script:tab })
    $ui.Play.Visibility = $(if ($editingArchive -or (-not $q -and -not $list -and $script:tab -eq 'Play')) { 'Collapsed' } else { 'Visible' })
    if ($list) { Show-Changes }
    elseif ($archives) { $ui.Title.Text = 'Save Manager'; Show-SaveManager $q }
    elseif ($q) {
        $hits = @()
        foreach ($t in $data.tabs) { foreach ($s in $t.sections) {
            $rows = @($s.rows | Where-Object {
                (For-Card $_) -and (
                    "$($t.name) $($s.name) $($_.l) $($_.k) $($_.a) #$($topicIds[$_.k])".ToLowerInvariant().Contains($q) -or
                    ($_.src -eq 'controls' -and (Keys-Of $values[(Row-Id $_)] | ForEach-Object { Get-KeyLabel $_ }) -contains $q)
                )
            })
            if ($rows.Count) { $hits += [pscustomobject]@{ name = "$($t.name) - $($s.name)"; rows = $rows } }
        } }
        if (@($hits | Where-Object { $_.rows.src -contains 'controls' }).Count) { Show-ControlSource }
        $saveHit = 'save manager archives backups restore'.Contains($q)
        if ($saveHit) {
            $go = Btn 'Open' $null { ($ui.Nav.Children | Where-Object Tag -eq 'Save Manager').IsChecked = $true }
            [void]$ui.Content.Children.Add((Plain-Row 'Save Manager' 'Create, rename and restore named archives.' $go))
        }
        if ($hits.Count -or !$saveHit) { Show-Rows $hits $q }
    } elseif ($script:tab -eq 'Play') { Show-Play }
    elseif ($script:tab -eq 'Benchmark') { Show-Bench }
    elseif ($script:tab -eq 'Experimental') { Show-Experiments }
    else {
        if ($script:tab -eq 'Controls') { Show-KeyPresets }
        if ($script:tab -eq 'Maintenance') { Show-Tools }
        $t = $data.tabs | Where-Object { $_.name -eq $script:tab -and -not $_.hidden } | Select-Object -First 1
        Show-Rows @($t.sections)
    }
    if ($keep) { $ui.Scroll.ScrollToVerticalOffset($at) } else { $ui.Scroll.ScrollToTop() }
}
function Add-Nav([string]$name, [bool]$on = $false) {
    $rb = New-Object Windows.Controls.RadioButton
    $rb.Style = $win.Resources['Nav']; $rb.Content = $name; $rb.GroupName = 'nav'; $rb.Tag = $name; $rb.IsChecked = $on; $rb.Margin = '0,1'
    $rb.Add_Checked({ param($s, $e) $script:tab = $s.Tag; $script:showChanges = $false; Update-Status; if ($ui.Search.Text) { $ui.Search.Text = '' } else { Render } })
    # a click on the page that is chosen already leaves the list of changes too
    $rb.Add_Click({ param($s, $e) if ($script:showChanges) { $script:showChanges = $false; Update-Status; Render } })
    [void]$ui.Nav.Children.Add($rb)
}
Add-Nav 'Play' $true; Add-Nav 'Benchmark'; Add-Nav 'Experimental'; Add-Nav 'Save Manager'
$group = ''
foreach ($t in $data.tabs) {
    if ($t.hidden) { continue }
    if ($t.group -ne $group) { $group = $t.group; $g = Text $group.ToUpperInvariant() 12 $dim; $g.Margin = '12,18,0,6'; [void]$ui.Nav.Children.Add($g) }
    Add-Nav $t.name
}
function Save-Changes {
    try { Save-All; return $true }
    catch {
        if ($Shot -or $TestSet) { throw }
        Say $_.Exception.Message
        return $false
    }
}
function Save-All {
    $set = @{}; $o = @{}; $keys = @{}; $mine = @{}
    foreach ($id in @($values.Keys)) {
        if ($values[$id] -eq $orig[$id]) { continue }
        $src, $k = $id -split ':', 2
        switch ($src) { 'settings' { $set[$k] = $values[$id] } 'options' { $o[$k] = $values[$id] } 'controls' { $keys[$k] = $values[$id] } 'launcher' { $mine[$k] = $values[$id] } 'state' { $mine['console'] = $values[$id] } }
    }
    if ($keys.Count) {
        # A first binding edit switches the runtime to Custom. Save the whole visible
        # layout then, so every unchanged shortcut and the driving mode stay the same.
        # Editing just driving or flight mode must leave the selected profile intact.
        $editedBindings = @($keys.Keys | Where-Object { $_ -notin 'keyboard_driving','flight_mouse','vehicle_auto_center' }).Count
        if ($script:applyDriving -or $editedBindings) {
            $keys.profile = 'custom'
            if (-not $keySet.ContainsKey('keyboard_driving')) { $keys.keyboard_driving = $values['controls:keyboard_driving'] }
            if ($script:applyDriving -or -not $script:keysBound) {
                foreach ($name in $classicKeys.Keys) { $keys[$name] = $values["controls:$name"] }
            }
        }
        Save-ControlKeys $keys
        if ($script:applyDriving -or $editedBindings) { $script:keysBound = $true }
        $script:applyDriving = $false
    }
    if ($set.Count) { Write-Ini $settingsFile $set '[picture]' }
    if ($o.Count) { Write-Ini $ini $o }
    if ($mine.Count -or -not (Test-Path $state)) { Write-Launcher $mine }
    foreach ($id in @($values.Keys)) { $orig[$id] = $values[$id] }
    Update-Status
}
$ui.Search.Add_TextChanged({ $ui.SearchHint.Visibility = if ($ui.Search.Text) { 'Collapsed' } else { 'Visible' }; if ($ui.Search.Text -and $script:showChanges) { $script:showChanges = $false; Update-Status }; Render })
$ui.Status.Add_Click({ $script:showChanges = -not $script:showChanges; Update-Status; Render })
$ui.Save.Add_Click({ if (Save-Changes) { Render $true } })
$ui.Discard.Add_Click({ $script:applyDriving = $false; $script:importedKeys = $false; foreach ($id in @($values.Keys)) { $values[$id] = $orig[$id] }; Update-Status; Render $true })
$ui.Play.Add_Click({ Start-Game })
Render; Update-Status
if ($TestUpdate) { $u = Find-Update; if ($u -is [string]) { $u } else { "offer: $($u.new) (have $($u.have)), $($u.mb) MB, sha $($u.sha), $($u.url)" }; return }
if ($TestSet) {
    foreach ($pair in $TestSet -split ';') {
        $id, $v = $pair -split '=', 2
        if ($id -eq 'export') { Export-Profile $v; "exported: $(@(Share-Ids).Count) options"; continue }
        if ($id -eq 'import') { $got = Import-Profile $v; "imported: $($got.taken) of $($got.seen)"; continue }
        if (-not $values.ContainsKey($id)) { throw "unknown option $id" }; $values[$id] = $v
    }
    "changed: $((Changed-Ids).Count)"; Save-All; "saved; changed now: $((Changed-Ids).Count)"; return
}
if ($Shot) {
    # for checking the layout: the window as a picture, without showing it on the desktop
    $win.WindowStartupLocation = 'Manual'; $win.Left = -4000; $win.Top = 0; $win.ShowInTaskbar = $false
    $win.Add_ContentRendered({
        foreach ($n in $ui.Nav.Children) { if ($n -is [Windows.Controls.RadioButton] -and $n.Tag -eq $ShotTab) { $n.IsChecked = $true } }
        if ($ShotSearch) { $ui.Search.Text = $ShotSearch }
        switch ($ShotDo) {
            'changes' { $values['settings:upscaler'] = 'off'; $values['settings:frame_rate'] = '30'; $script:showChanges = $true; Update-Status; Render $true }
            'settings' { $r = @(Read-Runs | Where-Object { $_.set }); if ($r.Count) { $script:opened = @($r[-1].t) }; $two = @(Read-Runs | Where-Object { $_.curve } | Select-Object -Last 2 | ForEach-Object { $_.t }); $script:drawn = $two; Render $true }
            'first' { $script:showFirst = $true; Render $true }
            'changespage' {
                $said = @(); $idle = { $win.Dispatcher.Invoke([action]{}, 'ApplicationIdle') }
                $click = { param($b) $b.RaiseEvent((New-Object Windows.RoutedEventArgs ([Windows.Controls.Primitives.ButtonBase]::ClickEvent))); & $idle }
                $find = { param($e, $text) if ($e -is [Windows.Controls.Button] -and "$($e.Content)" -eq $text) { return $e }; foreach ($k in [Windows.LogicalTreeHelper]::GetChildren($e)) { if ($k -is [Windows.DependencyObject]) { $r = & $find $k $text; if ($r) { return $r } } }; $null }
                $state = { "list=$($script:showChanges) title='$($ui.Title.Text)' changes=$((Changed-Ids).Count) status='$($ui.Status.Content)'" }
                $values['settings:upscaler'] = 'off'; $values['settings:frame_rate'] = '30'; Update-Status; Render $true; & $idle
                $said += "two changes, list closed: $(& $state)"
                & $click $ui.Status; $said += "status clicked: $(& $state) undo-buttons=$([bool](& $find $ui.Content 'Undo'))"
                $nav = @($ui.Nav.Children | Where-Object { $_ -is [Windows.Controls.RadioButton] -and $_.IsChecked })[0]
                & $click $nav; $said += "chosen page clicked: $(& $state)"
                & $click $ui.Status; & $click (& $find $ui.Content 'Undo'); $said += "one undone: $(& $state)"
                $ui.Search.Text = 'thread'; & $idle; $said += "search typed: $(& $state)"
                $ui.Search.Text = ''; & $idle; & $click $ui.Status; & $click (& $find $ui.Content 'Undo'); $said += "last undone: $(& $state)"
                [IO.File]::WriteAllLines("$Shot.txt", [string[]]$said)
            }
            'building' { $script:preparing = [Diagnostics.Process]::GetCurrentProcess(); Render $true }
        }
        $win.Dispatcher.Invoke([action]{}, 'ApplicationIdle')
        if ($ShotDo -eq 'settings') { $ui.Scroll.ScrollToVerticalOffset(520); $win.Dispatcher.Invoke([action]{}, 'ApplicationIdle') }
        $root = $win.Content
        $bmp = New-Object Windows.Media.Imaging.RenderTargetBitmap ([int]$root.ActualWidth), ([int]$root.ActualHeight), 96, 96, ([Windows.Media.PixelFormats]::Pbgra32)
        $bmp.Render($root)
        $enc = New-Object Windows.Media.Imaging.PngBitmapEncoder
        $enc.Frames.Add([Windows.Media.Imaging.BitmapFrame]::Create($bmp))
        $fs = [IO.File]::Create($Shot); $enc.Save($fs); $fs.Close()
        $win.Close()
    })
} else {
    $win.Add_ContentRendered({ Check-Update $true })
    $script:sizeTask = [LarpLauncher3.Native]::DirSizeAsync((Cache-Dir)); $timer.Start()
    if ($OpenOn) { $win.Add_ContentRendered({ foreach ($n in $ui.Nav.Children) { if ($n -is [Windows.Controls.RadioButton] -and $n.Tag -eq $OpenOn) { $n.IsChecked = $true } } }) }
}
[void]$win.ShowDialog()
