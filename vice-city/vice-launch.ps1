# Starts the game with the program in this folder, in its window, and waits for it to end. Started by
# series-x.cmd (the game sees an Xbox Series X) and series-s.cmd (which passes -SeriesS); both hand on
# -Intro, which keeps the game's intro video.
#
# The game's folder is read from game-dir.txt (configure.cmd writes it), the frame-rate cap and the
# stream budget from options.ini, both in the package's folder, at each launch. The shader cache, the
# game's saves and settings, and the log stay there too: cache\, data\, logs\play.log (written anew at
# each launch).
# The new launcher's additions: -BenchRuns <n> starts n benchmark runs by themselves once the world is there
# (-BenchRoute <n>: that route alone; -BenchFixed: fixed settings for comparing) and closes the game after the
# last; -PrepareShaders builds the shaders and pipelines without starting the game. The launcher's own options
# are the lines after the first of launcher.ini.
param([switch]$Intro, [switch]$SeriesS, [int]$BenchRuns = 0, [int]$BenchRoute = 0, [switch]$BenchFixed, [switch]$PrepareShaders)
$ErrorActionPreference = 'Stop'
$bin = $PSScriptRoot
$here = Split-Path -Parent $bin
if (Test-Path -LiteralPath (Join-Path $here 'save-archives\.restore-pending')) {
    throw 'Save Manager has an unfinished restore. Open Save Manager and check the recovery instructions before starting the game.'
}

$gameFile = Join-Path $here 'game-dir.txt'
if (-not (Test-Path $gameFile)) { throw 'no game-dir.txt: run configure.cmd first' }
$gameDir = (Get-Content $gameFile -TotalCount 1).Trim()
$title = Join-Path $gameDir 'game_scarlett_master.exe'
if (-not (Test-Path $title)) { throw "no game at ${title}: run configure.cmd again" }

# options.ini: `key = value` lines, `;` starts a comment. A key left out keeps the value below.
$ini = Join-Path $here 'options.ini'
$opt = @{ frame_rate = 'default'; stream_budget = 'default'; wave_lanes = 'default'; darner_mouse = 'default'; fsr_fg_version = 'default'; gpu_debug = 'on'; mesh_counts = 'default'; heap_first_lane = 'default'; audio_gain = 'default'; audio_reverb = 'on'; byte_views = 'default'; shader_replace = 'on' ; pipeline_wait = 'full'; cpu_cores = 'fast'; compile_threads = 'max'; leave_out = 'none'; fg_hudless = 'on'; heap_nonuniform = 'default'; no_live_quads = 'default'; amd_leave_out = 'default'; defer_discards = 'off'; pipeline_hold = 'all'; fg_proxy = 'off'; antilag2 = 'menu'; xess_fg = 'off'; game_taa = 'auto'; prompts = 'auto'; bindings_only = 'off'; fg_record = 'off'; fg_car_fix = 'on'; fg_edge_fix = 'off'; record_priority = 'on'; join_wake = 'off' }
if (Test-Path $ini) {
    foreach ($line in Get-Content $ini) {
        $t = ($line -replace '[;#].*$', '').Trim()
        if (-not $t) { continue }
        $k, $v = $t -split '=', 2 | ForEach-Object { $_.Trim().ToLowerInvariant() }
        if ($null -eq $v -or -not $opt.ContainsKey($k)) { throw "${ini}: not an option: $line" }
        $opt[$k] = $v
    }
}
if ($opt['frame_rate'] -notin 'default', '30', '40', '60') {
    throw "${ini}: frame_rate is default, 30, 40 or 60, not $($opt['frame_rate'])"
}
if ($opt['stream_budget'] -notmatch '^(default|[1-9][0-9]{0,6})$') {
    throw "${ini}: stream_budget is default or a number of MB (as 2000), not $($opt['stream_budget'])"
}
if ($opt['wave_lanes'] -notin 'default', '32', '64') {
    throw "${ini}: wave_lanes is default, 32 or 64, not $($opt['wave_lanes'])"
}
if ($opt['darner_mouse'] -notin 'default', 'off', 'on') {
    throw "${ini}: darner_mouse is default, off or on, not $($opt['darner_mouse'])"
}
if ($opt['fsr_fg_version'] -notin 'default', '3.1', '4.0') {
    throw "${ini}: fsr_fg_version is default, 3.1 or 4.0, not $($opt['fsr_fg_version'])"
}
if ($opt['gpu_debug'] -notin 'off', 'on') {
    throw "${ini}: gpu_debug is off or on, not $($opt['gpu_debug'])"
}
if ($opt['pipeline_wait'] -notmatch '^(full|[1-9][0-9]?)$') {
    throw "${ini}: pipeline_wait is full or a number of milliseconds (as 8), not $($opt['pipeline_wait'])"
}
if ($opt['cpu_cores'] -notin 'fast', 'free', 'title') {
    throw "${ini}: cpu_cores is fast, free or title, not $($opt['cpu_cores'])"
}
if ($opt['compile_threads'] -notmatch '^(default|low|medium|high|max|[1-9]|[12][0-9]|3[0-2])$') {
    throw "${ini}: compile_threads is default, max or a number from 1 to 32, not $($opt['compile_threads'])"
}
if ($opt['leave_out'] -notmatch '^(none|[0-9a-f]{16}(,[0-9a-f]{16})*)$') {
    throw "${ini}: leave_out is none or shader hashes of 16 hex digits separated by commas, not $($opt['leave_out'])"
}
if ($opt['fg_hudless'] -notin 'off', 'on') {
    throw "${ini}: fg_hudless is off or on, not $($opt['fg_hudless'])"
}
if ($opt['heap_nonuniform'] -notmatch '^(default|off|on|(default,)?[0-9a-f]{16}(,[0-9a-f]{16})*)$') {
    throw "${ini}: heap_nonuniform is default, on, off or shader hashes of 16 hex digits separated by commas, not $($opt['heap_nonuniform'])"
}
if ($opt['no_live_quads'] -notmatch '^(default|off|all|[0-9a-f]{16}(,[0-9a-f]{16})*)$') {
    throw "${ini}: no_live_quads is default, off, all or shader hashes of 16 hex digits separated by commas, not $($opt['no_live_quads'])"
}
if ($opt['amd_leave_out'] -notmatch '^(default|off|on|((default|on),)?[0-9a-f]{16}(,[0-9a-f]{16})*)$') {
    throw "${ini}: amd_leave_out is default, off, on or shader hashes of 16 hex digits separated by commas, not $($opt['amd_leave_out'])"
}
if ($opt['pipeline_hold'] -notin 'all', 'drawn') {
    throw "${ini}: pipeline_hold is all or drawn, not $($opt['pipeline_hold'])"
}
if ($opt['fg_proxy'] -notin 'off', 'on') {
    throw "${ini}: fg_proxy is off or on, not $($opt['fg_proxy'])"
}
if ($opt['prompts'] -notin 'auto', 'keys', 'playstation', 'xbox') {
    throw "${ini}: prompts is auto, keys, playstation or xbox, not $($opt['prompts'])"
}
if ($opt['bindings_only'] -notin 'off', 'on') {
    throw "${ini}: bindings_only is off or on, not $($opt['bindings_only'])"
}
if ($opt['game_taa'] -notin 'auto', 'keep') {
    throw "${ini}: game_taa is auto or keep, not $($opt['game_taa'])"
}
if ($opt['xess_fg'] -notin 'off', '2', '3', '4') {
    throw "${ini}: xess_fg is off, 2, 3 or 4, not $($opt['xess_fg'])"
}
if ($opt['antilag2'] -notin 'menu', 'off', 'on') {
    throw "${ini}: antilag2 is menu, off or on, not $($opt['antilag2'])"
}
if ($opt['defer_discards'] -notin 'off', 'on') {
    throw "${ini}: defer_discards is off or on, not $($opt['defer_discards'])"
}
if ($opt['mesh_counts'] -notin 'default', 'exact') {
    throw "${ini}: mesh_counts is default or exact, not $($opt['mesh_counts'])"
}
if ($opt['heap_first_lane'] -notin 'default', 'on', 'off') {
    throw "${ini}: heap_first_lane is default, on or off, not $($opt['heap_first_lane'])"
}
if ($opt['audio_gain'] -notmatch '^(default|[0-4](\.[0-9]+)?)$') {
    throw "${ini}: audio_gain is default or a number from 0 to 4 (as 0.5), not $($opt['audio_gain'])"
}
if ($opt['audio_reverb'] -notin 'on', 'off') {
    throw "${ini}: audio_reverb is on or off, not $($opt['audio_reverb'])"
}
if ($opt['byte_views'] -notin 'default', 'off') {
    throw "${ini}: byte_views is default or off, not $($opt['byte_views'])"
}
if ($opt['shader_replace'] -notin 'on', 'off') {
    throw "${ini}: shader_replace is on or off, not $($opt['shader_replace'])"
}

# launcher.ini: the console on its first line, then the launcher's own `key = value` lines.
$mine = @{ vehicle_layout = 'default'; hdr = 'off'; hdr_paper_white = 'default'; speed_vignette = 'on'; aim_vignette = 'on'; perf_overlay = 'off'; defer_lists = 'on'; list_priority = 'above'; unpack_threads = 'default'; advanced = 'none'; cache_dir = 'default' }
$experiments = 'exp_window_cull_order','exp_indirect_draw_budget','exp_frame_pacing','exp_mvfg'
$mine.exp_balanced = 'on'
$mine.exp_menu_pointer = 'off'
$mine.exp_native_settings = 'off'
$mine.exp_latency = 'default'
$mine.exp_trainer = 'off'
$mine.exp_otter = 'off'
$mine.exp_otter_mods = 'off'
$mine.exp_leonida = 'off'
$mine.exp_spotify = 'off'
$mine.exp_ds_speaker = 'off'
$mine.exp_ds_police_radio = 'off'
$mine.exp_ds_speaker_db = '0'
$mine.exp_audio_offload = 'on'
$mine.exp_apu_threads = '4'
$mine.exp_dsp_threads = '2'
$mine.exp_audio_buffer = '60'
$mine.weather_fix = $null
foreach ($key in $experiments) { $mine[$key] = 'off' }
$mine.exp_window_cull_order = 'on'
$mine.exp_indirect_draw_budget = 'on'
$own = Join-Path $here 'launcher.ini'
if (Test-Path $own) {
    foreach ($line in @(Get-Content $own | Select-Object -Skip 1)) {
        if ($line -match '^\s*([a-z_]+)\s*=\s*(.*?)\s*$' -and $mine.ContainsKey($Matches[1])) { $mine[$Matches[1]] = $Matches[2] }
    }
}
if ($null -eq $mine.weather_fix) {
    $mine.weather_fix = 'off'
    foreach ($pair in ($mine.advanced -split ';')) {
        if ($pair -match '^\s*(?:LARP_)?WEATHER_FIX\s*=\s*(.*?)\s*$') {
            $mine.weather_fix = if ($Matches[1] -eq '1') { 'on' } else { 'off' }
        }
    }
}
$choices = @{
    weather_fix = 'off','on'
    exp_balanced = 'off','on'
    exp_menu_pointer = 'off','on'
    exp_native_settings = 'off','on'
    exp_latency = 'default','proxy','amd','amd4','amd31','xell'
    exp_trainer = 'off','on'
    exp_otter = 'off','on'
    exp_otter_mods = 'off','on'
    exp_leonida = 'off','on'
    exp_spotify = 'off','on'
    exp_ds_speaker = 'off','on'
    exp_ds_police_radio = 'off','on'
    exp_ds_speaker_db = '-12','0','6','12'
    exp_audio_offload = 'off','on'
    exp_apu_threads = '1','2','4','6','8'
    exp_dsp_threads = '1','2','3','4'
    exp_audio_buffer = '20','40','60','80','100','120'
}
foreach ($key in $choices.Keys) {
    if ($mine[$key] -notin $choices[$key]) { throw "Invalid $key in launcher.ini. Choose $($choices[$key] -join ', ')." }
}
foreach ($key in $experiments) {
    $valid = if ($key -eq 'exp_mvfg') { 'off','2','3','4' } else { 'off','on' }
    if ($mine[$key] -notin $valid) { throw "Invalid $key in launcher.ini. Choose $($valid -join ', ')." }
}
if ($BenchRuns -gt 0 -and $BenchFixed) {
    # The fixed benchmark promises a run without generated frames.
    $mine.exp_mvfg = 'off'
    $mine.exp_frame_pacing = 'off'
}
if ($BenchFixed -or $PrepareShaders) { $mine.exp_latency = 'default' }
if ($mine.exp_latency -ne 'default') {
    if ($mine.exp_mvfg -ne 'off') { throw 'Disable MVFG before selecting a low latency profile.' }
    $opt.xess_fg = if ($mine.exp_latency -eq 'xell') { '2' } else { 'off' }
}
$useMvfg = $mine.exp_mvfg -ne 'off'
if ($mine.vehicle_layout -notin 'default', 'pattern2') { throw "${own}: vehicle_layout must be default or pattern2." }
if ($mine['hdr'] -notin 'off', 'on') { throw "${own}: hdr is off or on, not $($mine['hdr'])" }
if ($mine['hdr_paper_white'] -ne 'default' -and ($mine['hdr_paper_white'] -notmatch '^[0-9]{2,3}$' -or [int]$mine['hdr_paper_white'] -lt 80 -or [int]$mine['hdr_paper_white'] -gt 500)) { throw "${own}: hdr_paper_white is default or a number from 80 to 500, not $($mine['hdr_paper_white'])" }
if ($mine['defer_lists'] -notin 'off', 'on') { throw "${own}: defer_lists is off or on, not $($mine['defer_lists'])" }
if ($mine['list_priority'] -notin 'normal', 'above', 'highest') { throw "${own}: list_priority is normal, above or highest, not $($mine['list_priority'])" }
if ($mine['unpack_threads'] -notin 'default', '4', '6', '8', '12') { throw "${own}: unpack_threads is default, 4, 6, 8 or 12, not $($mine['unpack_threads'])" }
if ($mine['perf_overlay'] -notin 'off', 'on', 'large', 'small') { throw "${own}: perf_overlay is off, large or small, not $($mine['perf_overlay'])" }
if ($mine['advanced'] -ne 'none' -and $mine['advanced'] -notmatch '^\s*[A-Za-z0-9_]+\s*=[^;]*(;\s*[A-Za-z0-9_]+\s*=[^;]*)*;?\s*$') {
    throw "${own}: advanced is none or NAME=VALUE pairs separated by semicolons, not $($mine['advanced'])"
}
if ($mine['cache_dir'] -ne 'default' -and -not (Test-Path -LiteralPath $mine['cache_dir'])) { throw "${own}: the shader cache folder $($mine['cache_dir']) is not there" }

# Intel XeSS frame generation: Intel's own SDK release, fetched once into bin\xess when xess_fg asks for it
# (pinned and checked against its SHA-256; not shipped: Intel's licence, and 77 MB). Only its two DLLs and the licence.
$XessUrl = 'https://github.com/intel/xess/releases/download/v3.0.2/XeSS_SDK_3.0.2.zip'
$XessSha = '88B8A373F30E33F3558A77A93E634F11B8132FC3047EA1A8EDEEAD32B8471990'
function Get-Xess {
    $dir = Join-Path $bin 'xess'
    if ((Test-Path (Join-Path $dir 'libxess_fg.dll')) -and (Test-Path (Join-Path $dir 'libxell.dll'))) { return $true }
    $tmp = Join-Path $env:TEMP "larp-xess-$(Get-Random)"
    try {
        New-Item -ItemType Directory -Force $tmp, $dir | Out-Null
        $zip = Join-Path $tmp 'xess.zip'
        Write-Host "Intel XeSS: downloading Intel's SDK once (77 MB) from github.com/intel/xess ..."
        [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
        $ProgressPreference = 'SilentlyContinue'
        Invoke-WebRequest $XessUrl -OutFile $zip -UseBasicParsing -TimeoutSec 900
        if ((Get-FileHash -LiteralPath $zip -Algorithm SHA256).Hash -ne $XessSha) { throw 'the download is not Intel''s file (hash mismatch)' }
        Expand-Archive -LiteralPath $zip -DestinationPath (Join-Path $tmp 'x')
        foreach ($f in 'libxess_fg.dll', 'libxell.dll') { Copy-Item -LiteralPath (Join-Path $tmp "x\bin\$f") $dir -Force }
        Copy-Item -LiteralPath (Join-Path $tmp 'x\LICENSE.txt') (Join-Path $dir 'LICENSE-XeSS.txt') -Force
        $true
    } catch {
        Write-Host "Intel XeSS: not downloaded ($($_.Exception.Message)); this run uses the frame generation of F10."
        $false
    } finally { if (Test-Path -LiteralPath $tmp) { Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue } }
}
$xess = !$useMvfg -and $opt['xess_fg'] -ne 'off' -and (Get-Xess)
# XeSS named as the frame generator in the game's menu (F10; settings.ini): Intel's files are fetched for it too.
# larp finds them in the xess folder beside larp.exe by itself.
if (!$useMvfg -and !$xess) {
    try {
        $named = Join-Path (Join-Path (Join-Path $here 'data') '7952987A') 'settings.ini'
        if ((Test-Path $named) -and (Select-String -Path $named -Pattern '^\s*frame_generator\s*=\s*xess\s*$' -Quiet)) { [void](Get-Xess) }
    } catch { }
}

# Only these switches: none taken over from the shell this is started in.
Get-ChildItem env:LARP_* | ForEach-Object { Remove-Item "env:$($_.Name)" }
$env:LARP_CACHE_DIR = $(if ($mine['cache_dir'] -ne 'default') { $mine['cache_dir'] } else { Join-Path $here 'cache' })
$env:LARP_DATA_DIR = Join-Path $here 'data'
if ($opt['frame_rate'] -ne 'default') { $env:LARP_FRAME_RATE = $opt['frame_rate'] }
$env:LARP_DLSS_PATH = Join-Path $bin 'dlss'
$env:LARP_FSR_PATH = Join-Path $bin 'fsr'
if ($opt['wave_lanes'] -ne 'default') { $env:LARP_HOST_MAX_WAVE = $opt['wave_lanes'] }
if ($opt['darner_mouse'] -eq 'on') { $env:LARP_MNK = '1' }
if ($opt['fsr_fg_version'] -ne 'default') { $env:LARP_FSR_FG_VERSION = $opt['fsr_fg_version'] }
# fg_proxy = on: FSR frame generation 3.1 unless asked. An RX 9070 XT lost the card as the 4.0 frame generation was
# made under AMD's swap chain (a player's log, 4.5); no test on an RX 9000 says it holds since. fsr_fg_version = 4.0 takes it.
if ($opt['fsr_fg_version'] -eq 'default' -and $opt['fg_proxy'] -eq 'on') { $env:LARP_FSR_FG_VERSION = '3.1' }
if ($opt['gpu_debug'] -eq 'on') { $env:LARP_D3D12_DRED = '1' }
if ($opt['pipeline_wait'] -ne 'full') { $env:LARP_PIPELINE_WAIT_MS = $opt['pipeline_wait'] }
if ($opt['cpu_cores'] -ne 'fast') { $env:LARP_CORES = $opt['cpu_cores'] }
if ($opt['compile_threads'] -ne 'default') { $env:LARP_PRELOAD_THREADS = $opt['compile_threads'] }
if ($opt['leave_out'] -ne 'none') { $env:LARP_LEAVE_OUT = $opt['leave_out'] }
if ($opt['fg_hudless'] -eq 'off') { $env:LARP_FG_HUDLESS = '0' }
if ($opt['heap_nonuniform'] -ne 'default') { $env:LARP_HEAP_NONUNIFORM = $opt['heap_nonuniform'] }
if ($opt['mesh_counts'] -eq 'exact') { $env:LARP_MESH_COUNTS = 'exact' }
if ($opt['no_live_quads'] -eq 'off') { $env:LARP_NO_LIVE_QUADS = '0' }
elseif ($opt['no_live_quads'] -ne 'default') { $env:LARP_NO_LIVE_QUADS = $opt['no_live_quads'] }
if ($opt['amd_leave_out'] -ne 'default') { $env:LARP_AMD_LEAVE_OUT = $opt['amd_leave_out'] }
if ($opt['defer_discards'] -eq 'on') { $env:LARP_DEFER_DISCARDS = '1' }
if ($opt['pipeline_hold'] -eq 'drawn') { $env:LARP_PIPELINE_HOLD = 'drawn' }
if ($opt['fg_proxy'] -eq 'on') { $env:LARP_FSR_FG_PROXY = '1' }
# fg_record = on: Ctrl+F9 with frame generation on writes the next 12 frames it is given to logs\fg-record.
if ($opt['fg_record'] -notin 'off', 'on') { throw "${ini}: fg_record is off or on, not $($opt['fg_record'])" }
if ($opt['fg_record'] -eq 'on') { $env:LARP_FG_RECORD = Join-Path $here 'logs\fg-record' }
# FSR 3.1 frame generation: AMD's passes swapped for patched ones (the car and its shadow; the screen's edges).
if ($opt['fg_car_fix'] -notin 'off', 'on') { throw "${ini}: fg_car_fix is off or on, not $($opt['fg_car_fix'])" }
if ($opt['fg_edge_fix'] -notin 'off', 'on') { throw "${ini}: fg_edge_fix is off or on, not $($opt['fg_edge_fix'])" }
if ($opt['fg_car_fix'] -eq 'off') { $env:LARP_FG_CAR_FIX = '0' }
if ($opt['fg_edge_fix'] -eq 'off') { $env:LARP_FG_EDGE_FIX = '0' }
if ($opt['record_priority'] -notin 'off', 'on', 'all', 'key') { throw "${ini}: record_priority is off, on, all or key, not $($opt['record_priority'])" }
$env:LARP_RECORD_PRIORITY = $opt['record_priority']
if ($opt['join_wake'] -notin 'off', 'report', 'on', 'all') { throw "${ini}: join_wake is off, report, on or all, not $($opt['join_wake'])" }
if ($opt['join_wake'] -ne 'off') { $env:LARP_JOIN_WAKE = $(if ($opt['join_wake'] -eq 'on') { '1' } else { $opt['join_wake'] }) }
if ($xess) { $env:LARP_XESS_FG = $opt['xess_fg']; $env:LARP_XESS_PATH = Join-Path $bin 'xess' }
if ($opt['game_taa'] -eq 'keep') { $env:LARP_KEEP_GAME_TAA = '1' }
if ($opt['bindings_only'] -eq 'on') { $env:LARP_BINDINGS_ONLY = '1' }
if ($opt['prompts'] -ne 'auto') { $env:LARP_PROMPTS = $opt['prompts'] }
if ($opt['antilag2'] -eq 'on') { $env:LARP_ANTILAG2 = '1' }
if ($opt['antilag2'] -eq 'off') { $env:LARP_ANTILAG2 = '0' }
if ($opt['heap_first_lane'] -eq 'on') { $env:LARP_HEAP_FIRST_LANE = '1' }
if ($opt['heap_first_lane'] -eq 'off') { $env:LARP_HEAP_FIRST_LANE = '0' }
if ($opt['audio_gain'] -ne 'default') { $env:LARP_DSP_GAIN = $opt['audio_gain'] }
if ($opt['audio_reverb'] -eq 'off') { $env:LARP_DSP_CONVOLVE = '0' }
if ($opt['byte_views'] -eq 'off') { $env:LARP_BYTE_VIEWS = '0' }
# No replacement shaders: an empty folder of them (LARP_SHADER_REPLACE names a folder; '0' was read as one and larp quit).
if ($opt['shader_replace'] -eq 'off') { $none = Join-Path $bin 'shader-replace-none'; New-Item -ItemType Directory -Force $none | Out-Null; $env:LARP_SHADER_REPLACE = $none }

# The companion supplies menu keys, layout handling and native PlayStation prompt tracking.
$runtime = Join-Path $bin 'larp-vice.exe'
if (!(Test-Path -LiteralPath $runtime -PathType Leaf)) { throw 'Missing bin\larp-vice.exe. Restore the original standard companion.' }
if ($mine['hdr'] -eq 'on') { $env:LARP_HDR = '1'; if ($mine['hdr_paper_white'] -ne 'default') { $env:LARP_HDR_PAPER_WHITE = $mine['hdr_paper_white'] } }
if ($mine.vehicle_layout -eq 'pattern2') { $env:LARP_VEHICLE_LAYOUT = '2' }
if ($mine.speed_vignette -eq 'off') { $env:LARP_SPEED_VIGNETTE = '0' }
if ($mine.aim_vignette -eq 'off') { $env:LARP_AIM_VIGNETTE = '0' }
# The launcher's own options, after options.ini's (an advanced switch wins over both).
if ($mine['perf_overlay'] -in 'on', 'large') { $env:LARP_PERF_OVERLAY = '1' }
if ($mine['perf_overlay'] -eq 'small') { $env:LARP_PERF_OVERLAY = 'mini' }
if ($mine['defer_lists'] -eq 'on') { $env:LARP_DEFER_LISTS = '1' }
if ($mine['list_priority'] -ne 'above') { $env:LARP_THIN_PRIORITY = $mine['list_priority'] }
if ($mine['unpack_threads'] -ne 'default') { $env:LARP_DSTORAGE_WORKERS = $mine['unpack_threads'] }
if ($mine.exp_balanced -eq 'on') {
    $env:LARP_X3D_PIPELINES = '1'
    $env:LARP_SEND_AS_PREPARED = '1'
    $env:LARP_SEND_AS_PREPARED_PARTS = '3'
    $env:LARP_SEND_AS_PREPARED_MIN_WEIGHT = '256'
    $env:LARP_PIPELINE_WORKERS = '8'
    $env:LARP_RECORD_SPREAD = '1'
    $env:LARP_THIN_THREADS = '8'
    if ($opt.record_priority -eq 'on') { $env:LARP_RECORD_PRIORITY = 'off' }
    if ($mine.list_priority -eq 'above') { $env:LARP_THIN_PRIORITY = 'normal' }
}
if ($mine['advanced'] -ne 'none') {
    foreach ($pair in ($mine['advanced'] -split ';')) {
        if ($pair -match '^\s*(?:LARP_)?([A-Za-z0-9_]+)\s*=\s*(.*?)\s*$') { Set-Item ('env:LARP_' + $Matches[1].ToUpperInvariant()) $Matches[2]; Write-Host "advanced: LARP_$($Matches[1].ToUpperInvariant())=$($Matches[2])" }
    }
}
# Dedicated controls take precedence over duplicated Advanced switches.
# Resolve overrides in this process only. The saved frame generator and wait budget stay intact.
$selected = @()
foreach ($var in 'WEATHER_FIX','AUDIO_OFFLOAD','APU_THREADS','DSP_THREADS','AUDIO_BUFFER_MS') {
    Remove-Item -LiteralPath "Env:LARP_$var" -ErrorAction SilentlyContinue
}
if ($mine.weather_fix -eq 'on') { $env:LARP_WEATHER_FIX = '1' }
if ($mine.exp_audio_offload -eq 'on') {
    $env:LARP_AUDIO_OFFLOAD = '1'
    $env:LARP_APU_THREADS = $mine.exp_apu_threads
    $env:LARP_DSP_THREADS = $mine.exp_dsp_threads
    $env:LARP_AUDIO_BUFFER_MS = $mine.exp_audio_buffer
    $selected += "LARP_AUDIO_OFFLOAD=1 LARP_APU_THREADS=$env:LARP_APU_THREADS LARP_DSP_THREADS=$env:LARP_DSP_THREADS LARP_AUDIO_BUFFER_MS=$env:LARP_AUDIO_BUFFER_MS"
}
else { $env:LARP_AUDIO_OFFLOAD = '0' }
if ($env:LARP_AUDIO_DIAG -eq '1') {
    # Diagnostics are info events. Some parent shells set RUST_LOG=warn.
    # Honour an explicit Advanced LOG filter over the diagnostic default.
    if (!$env:LARP_LOG) { $env:LARP_LOG = 'info' }
    $selected += 'LARP_AUDIO_DIAG=1'
}
foreach ($key in $experiments) {
    $envName = 'LARP_' + $key.ToUpperInvariant()
    if ($mine[$key] -eq 'off') {
        Set-Item -LiteralPath "Env:$envName" -Value 0
        continue
    }
    $setting = if ($key -eq 'exp_mvfg') { $mine[$key] } else { '1' }
    Set-Item -LiteralPath "Env:$envName" -Value $setting
    $selected += "$envName=$setting"
}
if ($useMvfg) {
    foreach ($other in 'XESS_FG','FSR_FG_PROXY','FRAME_GENERATOR','FRAME_GENERATION') {
        Remove-Item -LiteralPath "Env:LARP_$other" -ErrorAction SilentlyContinue
    }
}
if ($mine.exp_latency -ne 'default') {
    foreach ($other in 'XESS_FG','FSR_FG_PROXY','FSR_FG_VERSION','FRAME_GENERATOR','FRAME_GENERATION','ANTILAG2') {
        Remove-Item -LiteralPath "Env:LARP_$other" -ErrorAction SilentlyContinue
    }
    $env:LARP_FRAME_GENERATION = '2x'
    $env:LARP_ANTILAG2 = '0'
    if ($mine.exp_latency -eq 'xell') {
        if (!$xess) { throw 'Intel runtime unavailable. Select Use saved settings or retry the download.' }
        $env:LARP_FRAME_GENERATOR = 'xess'
        $env:LARP_XESS_FG = '2'
        $env:LARP_XESS_PATH = Join-Path $bin 'xess'
        $selected += 'XeLL with XeSS FG 2x requested'
    } else {
        $env:LARP_FRAME_GENERATOR = 'fsr'
        $env:LARP_FSR_FG_PROXY = '1'
        $env:LARP_FSR_FG_VERSION = switch ($mine.exp_latency) {
            'amd4' { '4.0' }
            'amd31' { '3.1' }
            default { if ($opt.fsr_fg_version -eq 'default') { '3.1' } else { $opt.fsr_fg_version } }
        }
        if ($mine.exp_latency -in 'amd','amd4','amd31') { $env:LARP_ANTILAG2 = '1' }
        $env:LARP_FG_HUDLESS = if ($opt.fg_hudless -eq 'on') { '1' } else { '0' }
        $selected += "AMD swap chain FSR $env:LARP_FSR_FG_VERSION 2x requested, Anti-Lag 2=$env:LARP_ANTILAG2 HUD capture=$env:LARP_FG_HUDLESS"

    }
}
# These switches are independent. Reset them explicitly even with Advanced overrides.
$env:LARP_MENU_POINTER = if ($mine.exp_menu_pointer -eq 'on') { '1' } else { '0' }
$env:LARP_NATIVE_SETTINGS = if ($mine.exp_native_settings -eq 'on') { '1' } else { '0' }
if ($env:LARP_MENU_POINTER -eq '1') { $selected += 'Mouse menu controls #1189' }
if ($env:LARP_NATIVE_SETTINGS -eq '1') { $selected += 'Native game settings #1189' }
# Speaker settings are independent of audio offload and never force haptics on.
$env:LARP_DS_SPEAKER = if ($mine.exp_ds_speaker -eq 'on') { '1' } else { '0' }
$env:LARP_DS_POLICE_RADIO = if ($mine.exp_ds_speaker -eq 'on' -and $mine.exp_ds_police_radio -eq 'on') { '1' } else { '0' }
$env:LARP_DS_SPEAKER_GAIN_DB = $mine.exp_ds_speaker_db
if ($env:LARP_DS_SPEAKER -eq '1') {
    $selected += "DualSense speaker #1174 ($env:LARP_DS_SPEAKER_GAIN_DB dB, police radio $($mine.exp_ds_police_radio))"
}
if ($opt.shader_replace -ne 'off' -and !$env:LARP_SHADER_REPLACE) {
    $env:LARP_SHADER_REPLACE = & (Join-Path $here 'vice-city\shadow-fixes.ps1') -InstallRoot $here -N8:($mine.exp_balanced -eq 'on')
    Write-Host "Shader directory: $env:LARP_SHADER_REPLACE"
}
$experimentLog = if ($selected.Count) { $selected -join ' ' } else { 'all off' }
$dredLog = if ($env:LARP_D3D12_DRED -and $env:LARP_D3D12_DRED.Trim() -notin '0','off','false','') { 'on' } else { 'off' }
Write-Host "Vice City UI 1.6.1 | GPU crash data: $dredLog | Weather fix: $($mine.weather_fix) | Experimental: $experimentLog"
Write-Host "Runtime: $runtime | HDR10: $env:LARP_HDR | Speed vignette: $env:LARP_SPEED_VIGNETTE | Aim vignette: $env:LARP_AIM_VIGNETTE | Vehicle layout: $($mine.vehicle_layout)"
# A benchmark that starts by itself: the runs, one route or all, and fixed settings where asked for (they fix
# the options for this run only; settings.ini stays as it is).
if ($BenchRuns -gt 0) {
    $env:LARP_BENCH_RUNS = "$BenchRuns"
    if ($BenchRoute -gt 0) { $env:LARP_BENCH_ROUTE = "$BenchRoute" }
    if ($BenchFixed) {
        $env:LARP_RESOLUTION = '1920x1080'; $env:LARP_UPSCALER = 'fsr'; $env:LARP_UPSCALER_SCALE = 'native'
        $env:LARP_FRAME_RATE = '60'; $env:LARP_FRAME_GENERATION = 'off'; $env:LARP_TEXTURE_DETAIL = 'full'
    }
}

$logs = Join-Path $here 'logs'
New-Item -ItemType Directory -Force $env:LARP_CACHE_DIR, $env:LARP_DATA_DIR, $logs | Out-Null
$log = Join-Path $logs 'play.log'

# logs\system.log: the hardware and Windows of this PC, for bug reports (no user or machine names).
try {
    $gpu = Get-CimInstance Win32_VideoController | Where-Object { $_.Name -notmatch 'Basic|Virtual|Remote' }
    $cpu = (Get-CimInstance Win32_Processor | Select-Object -First 1).Name
    $os = Get-CimInstance Win32_OperatingSystem
    $sys = @(
        "graphics: " + (($gpu | ForEach-Object { "$($_.Name) (driver $($_.DriverVersion))" }) -join '; ')
        "cpu:      $cpu"
        ("ram:      {0:N1} GB, commit limit (RAM + page file) {1:N1} GB" -f ($os.TotalVisibleMemorySize / 1MB), ($os.TotalVirtualMemorySize / 1MB))
        "windows:  $($os.Caption) $($os.Version) (build $($os.BuildNumber))"
        "console:  Xbox Series $(if ($SeriesS) { 'S' } else { 'X' })"
        "options:  " + (($opt.Keys | Sort-Object | ForEach-Object { "$_=$($opt[$_])" }) -join ' ')
        "Vice City UI 1.6.1 | $(Split-Path -Leaf $runtime) | GPU crash data: $dredLog | Weather fix: $($mine.weather_fix) | Experimental: $experimentLog"
    )
    Set-Content -Path (Join-Path $logs 'system.log') -Value $sys -Encoding utf8
} catch { }
# Series S: the game's global illumination is "low" there, whose bounce lighting flickers in dark patches
# (larp-amd issue 414; MrEikka/jaxe's testers too); "medium" does not and costs about 1 fps. Put in once
# when settings.ini names none: a value picked in F10 or the launcher stays.
if ($SeriesS) {
    try {
        $gameSettings = Join-Path (Join-Path (Join-Path $here 'data') '7952987A') 'settings.ini'
        $text = if (Test-Path $gameSettings) { [IO.File]::ReadAllText($gameSettings) } else { "[picture]`r`n" }
        if ($text -notmatch '(?m)^\s*global_illumination_quality\s*=') {
            New-Item -ItemType Directory -Force (Split-Path -Parent $gameSettings) | Out-Null
            $text = $text.TrimEnd() + "`r`nglobal_illumination_quality = medium`r`n"
            [IO.File]::WriteAllText($gameSettings, $text, (New-Object System.Text.UTF8Encoding($false)))
        }
    } catch { }
}
Set-Location $here
function Enable-ViceSpotify {
    param([string]$Root)
    $hash = '3d821b7e798a02c971b8798887cbe33c0ecec3f03d0296a5dc7cf91cbc7a8104'
    $folder = Join-Path $Root 'bin\mods'
    $asi = Join-Path $folder 'vi_radio.asi'
    $cfg = Join-Path $folder 'vi_radio.toml'
    $store = Join-Path $Root 'vice-city\spotify'
    $cached = Join-Path $store 'vi_radio-0.3.3-rc.1.cache'
    foreach ($dir in @("$Root\mods",$folder,"$env:LOCALAPPDATA\larp\mods")) {
        if (!(Test-Path -LiteralPath $dir)) { continue }
        if ((Get-Item -LiteralPath $dir -Force).Attributes -band [IO.FileAttributes]::ReparsePoint) { throw "Spotify cannot isolate linked mods folder $dir" }
        foreach ($file in Get-ChildItem -LiteralPath $dir -Force -File -ErrorAction Stop) {
            if ($file.Extension -in '.dll','.asi' -and $file.FullName -ne $asi) {
                throw "Spotify would enable another plugin ($($file.Name)). Use a clean standard installation or turn Spotify off."
            }
        }
    }
    if (Test-Path -LiteralPath $asi) { throw "Existing vi_radio.asi. Close the other game or move the existing mod before enabling Spotify." }
    [void][IO.Directory]::CreateDirectory($store)
    [void][IO.Directory]::CreateDirectory($folder)
    if (!(Test-Path -LiteralPath $cached)) {
        $tmp = "$cached.$([guid]::NewGuid()).tmp"
        try {
            Write-Host 'Downloading Spotify Radio v0.3.3-rc.1 from c4k3ss on GitHub...'
            Invoke-WebRequest -UseBasicParsing -Uri 'https://github.com/c4k3ss/GTA-VI-Spotify-Radio/releases/download/v0.3.3-rc.1/vi_radio.asi' -OutFile $tmp -TimeoutSec 90 -ErrorAction Stop
            if ((Get-FileHash -LiteralPath $tmp).Hash -ne $hash) { throw 'Spotify Radio download checksum mismatch.' }
            [IO.File]::Move($tmp,$cached)
        } finally { if (Test-Path -LiteralPath $tmp) { Remove-Item -LiteralPath $tmp } }
    }
    if ((Get-FileHash -LiteralPath $cached).Hash -ne $hash) { throw "Spotify Radio checksum mismatch. Remove $cached to download again." }
    if (!(Test-Path -LiteralPath $cfg)) {
        [IO.File]::WriteAllLines($cfg,@('auto_update = off','auto_update_rc = off'),[Text.Encoding]::ASCII)
    }
    foreach ($key in 'auto_update','auto_update_rc') {
        $entries = @(Get-Content -LiteralPath $cfg | Where-Object { $_ -match "^\s*$key\s*=" })
        if ($entries.Count -ne 1 -or $entries[0] -notmatch "^\s*$key\s*=\s*off\s*$") { throw "Set $key = off in $cfg for the pinned Spotify version." }
    }
    [IO.File]::WriteAllText($marker,'1.5.9')
    [IO.File]::Copy($cached,$asi,$false)
    if ((Get-FileHash -LiteralPath $asi).Hash -ne $hash) { throw 'Installed Spotify Radio checksum mismatch.' }
    $env:LARP_NO_MODS = '0'
    Write-Host 'Spotify Radio v0.3.3-rc.1 verified for this session.'
    return $asi
}

$ErrorActionPreference='Stop'
$radioRoot=Split-Path -Parent $PSScriptRoot
$marker = Join-Path $radioRoot 'vice-city\spotify\managed.txt'
$existing = Join-Path $radioRoot 'bin\mods\vi_radio.asi'
if ((Test-Path -LiteralPath $marker) -and (Test-Path -LiteralPath $existing)) {
    if ((Get-FileHash -LiteralPath $existing).Hash -eq '3d821b7e798a02c971b8798887cbe33c0ecec3f03d0296a5dc7cf91cbc7a8104') {
        Remove-Item -LiteralPath $existing -ErrorAction Stop
    } else { throw 'Spotify plugin changed outside the launcher. Inspect bin\mods\vi_radio.asi before continuing.' }
}
if (Test-Path -LiteralPath $marker) { Remove-Item -LiteralPath $marker }

$mapHashes = [ordered]@{
    'ViceHook.dll'='cff9d6d2a8a3e9999db6e93fe8c7d5f8e27f4dbb9f1ccacd666eaac42fa960bf'
    # LARP loads alphabetically. The ASI checks for ViceHook in DllMain and cannot initialise first.
    'Z_LeonidaNativeMap.asi'='1daf027f5e9461b1c19fdbda679b9f723f8bdc883352bf53751856cb84d897c7'
}
$mapStore = Join-Path $here 'vice-city\leonida-1.18'
$mapFolder = Join-Path $bin 'mods'
$mapFlag = Join-Path $mapStore 'session.txt'
function Clear-LeonidaSession {
    if (!(Test-Path -LiteralPath $mapFlag)) { return }
    foreach ($fileName in $mapHashes.Keys) {
        $path = Join-Path $mapFolder $fileName
        if (Test-Path -LiteralPath $path) {
            if ((Get-FileHash -LiteralPath $path).Hash -ne $mapHashes[$fileName]) { throw "Changed plugin at $path. Inspect it before restarting." }
            Remove-Item -LiteralPath $path -ErrorAction Stop
        }
    }
    Remove-Item -LiteralPath $mapFlag -ErrorAction Stop
}
function Get-LeonidaArchive($name,$url,$sha) {
    $file = Join-Path $mapStore "$name.zip"
    if (!(Test-Path -LiteralPath $file)) {
        $tmp="$file.$([guid]::NewGuid()).part"
        try {
            Invoke-WebRequest -UseBasicParsing -Uri $url -OutFile $tmp -TimeoutSec 90 -ErrorAction Stop
            if ((Get-FileHash -LiteralPath $tmp).Hash -ne $sha) { throw "Invalid $name download" }
            [IO.File]::Move($tmp,$file)
        } finally { if (Test-Path -LiteralPath $tmp) { Remove-Item -LiteralPath $tmp } }
    }
    if ((Get-FileHash -LiteralPath $file).Hash -ne $sha) { throw "Invalid $file. Remove it to retry." }
    return $file
}
function Enable-Leonida {
    foreach ($dir in @("$here\mods",$mapFolder,"$env:LOCALAPPDATA\larp\mods")) {
        if (!(Test-Path -LiteralPath $dir)) { continue }
        if ((Get-Item -LiteralPath $dir -Force).Attributes -band [IO.FileAttributes]::ReparsePoint) { throw "Linked mods folder $dir" }
        foreach ($f in Get-ChildItem -LiteralPath $dir -Force -File -ErrorAction Stop) {
            if ($f.Extension -in '.dll','.asi' -and $f.FullName -ne $radioFile) { throw "Map tracker would load another plugin ($($f.Name)). Use a clean folder or disable the map." }
        }
    }
    [void][IO.Directory]::CreateDirectory($mapStore)
    [void][IO.Directory]::CreateDirectory($mapFolder)
    $assets = Join-Path $mapFolder 'LeonidaMap'
    $owned = Join-Path $mapStore 'installed.txt'
    if ((Test-Path -LiteralPath $assets) -and !(Test-Path -LiteralPath $owned)) { throw "Existing map data at $assets. Back it up and move it before enabling." }
    $zip = Get-LeonidaArchive map 'https://github.com/dimouch-design/Leonida-Map-Tracker/releases/download/v1.18/Leonida-Map-Tracker-1.18.zip' '8cef3b87a9e308d6df366f751c1d698dc59af408c181a9902fa20bba6955b315'
    $hook = Get-LeonidaArchive hook 'https://github.com/0x000NULL/vicehook/releases/download/v0.10.0/ViceHook-0.10.0-windows-x64.zip' '47d0497a4c0b91bc5a308233564d52d322ee87d133654d9b31c215002b097b1e'
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    foreach ($archive in @($hook,$zip)) {
        $z = [IO.Compression.ZipFile]::OpenRead($archive)
        try {
            $entryName = if ($archive -eq $hook) { 'bin/ViceHook.dll' } else { 'Leonida-Map-Tracker-1.18/mods/LeonidaNativeMap.asi' }
            $entry=$z.GetEntry($entryName)
            $payloadName=if ($archive -eq $hook) { 'ViceHook.dll' } else { 'Z_LeonidaNativeMap.asi' }
            $payload=Join-Path $mapStore ($payloadName+'.cache')
            [IO.Compression.ZipFileExtensions]::ExtractToFile($entry,$payload,$true)
            if ((Get-FileHash -LiteralPath $payload).Hash -ne $mapHashes[$payloadName]) { throw 'Unexpected tracker file' }
            if ($archive -eq $zip -and !(Test-Path -LiteralPath $assets)) {
                $stage=Join-Path $mapStore ([guid]::NewGuid().ToString())
                [void][IO.Directory]::CreateDirectory($stage)
                foreach ($entryFile in $z.Entries) {
                    if (!$entryFile.FullName.StartsWith("Leonida-Map-Tracker-1.18/mods/LeonidaMap/") -or !$entryFile.Name) { continue }
                    $to=[IO.Path]::GetFullPath((Join-Path $stage $entryFile.FullName))
                    if (!$to.StartsWith([IO.Path]::GetFullPath($stage)+"\",[StringComparison]::OrdinalIgnoreCase)) { throw "Invalid map path" }
                    [void][IO.Directory]::CreateDirectory((Split-Path $to))
                    [IO.Compression.ZipFileExtensions]::ExtractToFile($entryFile,$to,$false)
                }
                [IO.Directory]::Move((Join-Path $stage 'Leonida-Map-Tracker-1.18\mods\LeonidaMap'),$assets)
                [IO.File]::WriteAllText($owned,'1.18')
            }
        } finally { $z.Dispose() }
    }
    [IO.File]::WriteAllText($mapFlag,'1.18')
    foreach ($name in $mapHashes.Keys) {
        [IO.File]::Copy((Join-Path $mapStore "$name.cache"),(Join-Path $mapFolder $name),$false)
    }
    $env:LARP_NO_MODS='0'
    Write-Host 'Leonida 1.18 and ViceHook 0.10.0 verified. Open the pause map and press N.'
}
# Vice City UI optional sessions
$trainerDir=Join-Path $here 'vice-city\trainer-161'
$trainerFlag=Join-Path $trainerDir 'active.txt'
$trainerHashes=[ordered]@{
 'ViceHook.dll'='96212D8861B5A3587045012209A9C3CAF218F0E079788FABF5A7715DD04ABF44'
 'ViceMenu.asi'='EF97F13341152B5FC06ACC15B56F9E21B098ED8134D741B1461517C7874DC7BB'
}
function Clear-Trainer161 {
    if(!(Test-Path -LiteralPath $trainerFlag)){return}
    if(Get-Process larp-vice,larp -ErrorAction SilentlyContinue){throw 'Close the running game first.'}
    if((Test-Path $mapFolder) -and ((Get-Item $mapFolder).Attributes -band [IO.FileAttributes]::ReparsePoint)){throw 'Linked mods directory.'}
    foreach($name in $trainerHashes.Keys){
        $path=Join-Path $mapFolder $name
        if(Test-Path -LiteralPath $path){
            if((Get-FileHash -LiteralPath $path).Hash -ne $trainerHashes[$name]){throw "Modified plugin preserved at $path."}
            Remove-Item -LiteralPath $path -ErrorAction Stop
        }
    }
    Remove-Item -LiteralPath $trainerFlag -ErrorAction Stop
}
function Get-OptionalZip($file,$url,$sha){
    $folder=Split-Path $file
    [void][IO.Directory]::CreateDirectory($folder)
    if((Get-Item $folder).Attributes -band [IO.FileAttributes]::ReparsePoint){throw 'Linked plugin cache.'}
    if(!(Test-Path -LiteralPath $file)){
        $part="$file.$([guid]::NewGuid()).part"
        try{
            Invoke-WebRequest -UseBasicParsing -Uri $url -OutFile $part -TimeoutSec 120 -ErrorAction Stop
            if((Get-FileHash $part).Hash -ne $sha){throw 'Plugin download failed SHA-256 verification.'}
            [IO.File]::Move($part,$file)
        }finally{if(Test-Path -LiteralPath $part){Remove-Item -LiteralPath $part}}
    }
    if((Get-FileHash $file).Hash -ne $sha){throw "Unexpected archive at $file. No plugin loaded."}
}
function Enable-Trainer161 {
    if(Get-Process larp-vice,larp -ErrorAction SilentlyContinue){throw 'Close the running game before starting the trainer.'}
    foreach($dir in @("$here\mods",$mapFolder,"$env:LOCALAPPDATA\larp\mods")){
        if(!(Test-Path $dir)){continue}
        if((Get-Item $dir).Attributes -band [IO.FileAttributes]::ReparsePoint){throw 'Linked mods directory.'}
        if(Get-ChildItem $dir -File -Force|Where-Object {$_.Extension -in '.dll','.asi'}){throw "Trainer needs a clean mods folder. Files preserved in $dir."}
    }
    $zip=Join-Path $trainerDir 'ViceTrainer-1.6.1.zip'
    Get-OptionalZip $zip 'https://github.com/bizzlebug/larp-vice-city-ui/releases/download/v1.6.1/ViceTrainer-1.6.1.zip' 'C8793F6E47C845A48B25D706F7C0D8149DB46187BFF595F9D54EA0187880C16E'
    $files=Join-Path $trainerDir 'files'
    if(!(Test-Path $files)){Expand-Archive -LiteralPath $zip -DestinationPath $files -ErrorAction Stop}
    foreach($name in $trainerHashes.Keys){
        if((Get-FileHash "$files\$name").Hash -ne $trainerHashes[$name]){throw "Modified trainer file $name."}
    }
    [void][IO.Directory]::CreateDirectory($mapFolder)
    [IO.File]::WriteAllText($trainerFlag,'1.6.1')
    foreach($name in $trainerHashes.Keys){[IO.File]::Copy("$files\$name","$mapFolder\$name",$false)}
    $env:LARP_NO_MODS='0'
    Write-Host 'Story trainer enabled. Press Insert. Use a separate save.'
}
function Enable-Otter161 {
    $text=[Text.Encoding]::ASCII.GetString([IO.File]::ReadAllBytes($runtime))
    foreach($mark in 'LARP_OTTER','OtterRR API 4','OnrRrGetApi'){
        if(!$text.Contains($mark)){throw 'OtterRR requires a local runtime with the Vice City D3D12 bridge. Disable OtterRR for standard builds.'}
    }
    $weights=Join-Path $bin 'dlss\nvngx_dlssd.dll'
    if(!(Test-Path $weights) -or ((Get-Item $weights).VersionInfo.FileVersion -replace ',\s*','.') -notin '310.9.16.0','310.9.1.0'){throw 'OtterRR requires a supported local nvngx_dlssd.dll. Turn it off to use FSR.'}
    $plugin=Join-Path $bin 'OtterRR.asi'
    $data=Join-Path $bin 'OtterRR'
    $sha='780CD4E873B18CAFF6B8A236411C8FD9736B773724DEC831E0C937004E0860EC'
    if(!(Test-Path $plugin) -and !(Test-Path $data)){
        $cache=Join-Path $here 'vice-city\otter-201'
        $zip=Join-Path $cache 'OtterRR-v2.0.1.zip'
        Get-OptionalZip $zip 'https://github.com/TheAutomatic/OtterRR/releases/download/v2.0.1/OtterRR-v2.0.1.zip' 'D6981B1CBC07AFD0D144E3160DC0E5EBBB1745365D89B4138C04888C672DA6D7'
        $stage=Join-Path $cache ([guid]::NewGuid().ToString())
        Expand-Archive -LiteralPath $zip -DestinationPath $stage -ErrorAction Stop
        $candidate="$stage\OptiScaler\plugins\OtterRR.asi"
        if((Get-FileHash $candidate).Hash -ne $sha){throw 'Unexpected OtterRR plugin.'}
        [IO.Directory]::Move("$stage\OtterRR",$data)
        try{[IO.File]::Move($candidate,$plugin)}catch{[IO.Directory]::Move($data,"$stage\OtterRR");throw}
    }
    if(!(Test-Path "$data\aco") -or !(Test-Path $plugin) -or (Get-FileHash $plugin).Hash -ne $sha){throw 'Existing OtterRR installation incomplete or modified. No files replaced.'}
    $env:LARP_OTTER='1'
    $env:LARP_NO_MODS='1'
    if ($mine.exp_otter_mods -eq 'on') {
        foreach ($dir in @("$here\mods",$mapFolder,"$env:LOCALAPPDATA\larp\mods")) {
            if (Test-Path -LiteralPath (Join-Path $dir 'OtterRR.asi')) { throw 'Duplicate OtterRR.asi in mods. Keep only the bridge copy in bin.' }
        }
        $env:LARP_NO_MODS='0'
        Write-Host 'OtterRR with installed mods enabled.'
    }
    Write-Host 'OtterRR requested. Verify recorded counters in logs\play.log.'
}
function Set-Optional161 {
    $env:LARP_OTTER='0'
    Clear-Trainer161
    if($PrepareShaders -or $BenchRuns -gt 0){$env:LARP_NO_MODS='1';return}
    if($mine.exp_trainer -eq 'on' -or $mine.exp_otter -eq 'on'){
        if($mine.exp_leonida -eq 'on' -or $mine.exp_spotify -eq 'on' -or ($mine.exp_trainer -eq 'on' -and $mine.exp_otter -eq 'on')){
            throw 'Test Trainer or OtterRR separately. Turn the other option, map and Spotify off first.'
        }
        if($mine.exp_otter -eq 'on'){Enable-Otter161}
    }
}
# End optional sessions

Clear-LeonidaSession
Set-Optional161

$radioFile = $null
if ($PrepareShaders -or $BenchRuns -gt 0) { $env:LARP_NO_MODS = '1' }

if ($PrepareShaders) {
    # The shaders and pipelines built ahead, with the switches a start would have: larp prints `PROGRESS done/total`
    # lines, which the launcher reads from logs\prepare-shaders.log.
    $made = Join-Path $logs 'prepare-shaders.log'
    Write-Host "building the shaders of $gameDir (log: $made)"
    $p = Start-Process -FilePath $runtime -ArgumentList @('prepare-shaders', "`"$gameDir`"", '--pipelines') -NoNewWindow -PassThru `
        -RedirectStandardOutput $made -RedirectStandardError "$made.err"
    $null = $p.Handle
    $p.WaitForExit()
    Write-Host "exit $($p.ExitCode)"
    exit $p.ExitCode
}
$args_ = @('run', "`"$title`"", '--execute')
if ($SeriesS) { $args_ += @('--console', 'series-s') }
if ($opt['stream_budget'] -ne 'default') { $args_ += @('--stream-budget', $opt['stream_budget']) }
$args_ += '--'
if (-not $Intro) { $args_ += '-skipToIIS' }
Write-Host "game: $title, as an Xbox Series $(if ($SeriesS) { 'S' } else { 'X' })"
Write-Host "options.ini: frame rate $($opt['frame_rate']) (default: the game's settings, F10 or the launcher), stream budget $($opt['stream_budget'])"
Write-Host "log:  $log"
if ($BenchRuns -gt 0) {
    $results = Join-Path $env:LARP_DATA_DIR 'benchmark\results.csv'
    # A new profile writes a heading and its first result together. Only
    # completed rows count, including legacy rows without a route column.
    $lines = {
        if (!(Test-Path -LiteralPath $results -PathType Leaf)) { return 0 }
        @(Get-Content -LiteralPath $results | Where-Object {
            $_ -match '^\d{4}-\d\d-\d\d [0-9:]+,(?:[0-9.]+,){8}[0-9.]+(?:,(?:all|\d+))?$'
        }).Count
    }
    $before = & $lines
}
if ($mine.exp_spotify -eq 'on' -and $BenchRuns -eq 0) {
    $radioFile = Enable-ViceSpotify $here
}
try {
if ($mine.exp_trainer -eq 'on' -and $BenchRuns -eq 0) { Enable-Trainer161 }
if ($mine.exp_leonida -eq 'on' -and $BenchRuns -eq 0) { Enable-Leonida }
$p = Start-Process -FilePath $runtime -ArgumentList $args_ -NoNewWindow -PassThru `
    -RedirectStandardOutput $log -RedirectStandardError "$log.err"
$null = $p.Handle
if ($BenchRuns -gt 0) {
    # The runs start by themselves once the world is there; each adds a line to results.csv. After the last one
    # the game's window is asked to close as a click on its X asks (WM_SYSCOMMAND with SC_CLOSE: larp ends the
    # title on that; a bare WM_CLOSE only takes the window away and leaves the game running without one). A game
    # that is still there a minute later is ended.
    Write-Host "benchmark: $BenchRuns run(s); get into the world (Enter at the title screen), the rides start by themselves"
    while (-not $p.HasExited -and ((& $lines) - $before) -lt $BenchRuns) { Start-Sleep -Seconds 2 }
    if (-not $p.HasExited) {
        Start-Sleep -Seconds 3
        Add-Type -Namespace LarpLaunch -Name Win -MemberDefinition '[DllImport("user32.dll")] public static extern bool PostMessage(System.IntPtr h, uint m, System.IntPtr w, System.IntPtr l);'
        Get-Process -Id $p.Id -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowHandle -ne 0 } | ForEach-Object { [void][LarpLaunch.Win]::PostMessage($_.MainWindowHandle, 0x0112, [IntPtr]0xF060, [IntPtr]::Zero) }
        if (-not $p.WaitForExit(60000)) { Write-Host 'benchmark: the game did not close by itself, ending it'; try { $p.Kill() } catch { } }
    }
}
$p.WaitForExit()
} finally {
    Clear-Trainer161
    Clear-LeonidaSession
    if ($radioFile -and (Test-Path -LiteralPath $radioFile) -and (Get-FileHash -LiteralPath $radioFile).Hash -eq '3d821b7e798a02c971b8798887cbe33c0ecec3f03d0296a5dc7cf91cbc7a8104') {
        Remove-Item -LiteralPath $radioFile
        Remove-Item -LiteralPath $marker
    }
}
Get-Content "$log.err" | Add-Content $log
Remove-Item -LiteralPath "$log.err"
Write-Host "exit $($p.ExitCode)"
exit $p.ExitCode
