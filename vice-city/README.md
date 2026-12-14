# Vice City UI 1.5.7 for LARP AMD 4.7.3

An optional Windows launcher for the [AMD 4.7.3 Windows package](https://github.com/iceboerg00/larp-amd/releases/tag/amd-4.7.3). Installation preserves existing controls and keeps `bin\larp.exe` in place.

## Installing the standard build

Close the launcher and game. Extract the entire ZIP into a separate folder. Open **vice-city/Install.cmd** and select a clean AMD 4.7.3 installation. If an earlier theme is installed, restore it using that version's installer and move its vice-city folder aside first. Keep a backup of your saves and settings. The standard package contains no trainer.

## What's new in 1.5.7

- **DualSense reconnect.** Player one keeps the same device ID when moving between the keyboard and a single USB pad. Connect the controller after starting the game, then press a button. Automatic prompts follow your input. Try a bound keyboard key and switch back to the pad. For the optional USB speaker, see [DualSense feedback](#dualsense-feedback).
- **Quit with a controller.** Save your progress first. Open LARP settings with **F10**, **View + Menu** or **Create + Options**. Select **Display → Menu → Quit game** or the last row of the first classic page. Confirm twice. Moving away cancels confirmation.
- **Driving.** Hold the wheel key and press the cover key to change panels (normally **Tab + Q**). Shift, Ctrl and the handbrake key use their regular bindings in the wheel and shop menus. Pattern 2 keeps its dedicated horn and headlight keys in normal driving.
- **Camera.** Press **F8** to see the current mode. Press it again within three seconds to change and save it. In **Auto**, the camera can return behind the vehicle after 1.5 seconds of mouse inactivity. The camera filters out small mouse movements while you use the controller.
- **Map.** Move a stick to take the cursor back. Move the mouse at least two pixels or click to resume mouse control.
- **Graphics and audio.** This build updates shadow shaders, checks ray tracing input ranges, clears retired descriptor slots and keeps translated shaders usable when cache writes fail. It also improves XMA audio continuity and checks reverb samples for invalid values.

The Windows allocator also releases its lock after a failed allocation. Credit to [larpcity/larp #5691](https://github.com/larpcity/larp/pull/5691) for the MSVC exception handling fix.

On a fresh profile the benchmark now counts completed drives and skips the CSV header, so requesting two drives runs both.

## Build M3

[Standard Windows releases](https://github.com/bizzlebug/larp-vice-city-ui/releases) · [Earlier M3 benchmarks](https://github.com/iceboerg00/larp-amd/issues/1235)

**Experimental → Performance → M3 performance profile** defaults to on in this optional launcher. It changes pipeline preparation and CPU scheduling while keeping graphics settings intact. Restart the game after changing the profile. For a baseline, turn off M3 separately from the nine linked experiments and remove any overlapping Advanced switches. **Turn all off** only affects the linked experiments.

In the original M3 benchmark on a Ryzen 7 9800X3D and Radeon RX 9070 XT, four Route 1 drives averaged 50.71 rendered FPS versus 49.76 in the earlier baseline. The mean 1% low dropped from 31.35 to 30.04 FPS. These figures exclude generated frames and describe one machine.

## DualSense feedback

Using the keyboard or mouse stops controller vibration, adaptive trigger effects and speaker playback. Press a controller button, pull a trigger or deliberately move a stick to bring feedback back. This works even with fixed button prompts. Small amounts of stick drift should leave feedback off.

### Try the speaker over USB

1. Connect one DualSense over USB before launch or while the game is running. Allow a few seconds for Windows to detect the controller, then press a button. Leave its headphone jack empty and keep haptics enabled.
2. In **Experimental → DualSense**, turn on **DualSense speaker**. Start at **0 dB**. **Police radio on controller** is a separate option that requires the speaker. Both switches default to off.
3. Save and restart. With the game in focus, use the controller to preview ringtones in the in-game phone settings. Try the mouse, then use the pad again. Switching windows pauses feedback and new phone sounds return to the main audio device.

Steam is optional. For a direct USB test, disable Steam Input and other controller remappers. The wired DualSense uses blue until the title chooses a colour, unless you have selected a fixed colour or turned the light off.

**If audio is quiet, broken or missing**, try closing SignalRGB before launch. Its Sony DualSense plugin can overwrite the speaker volume and output routing when it updates the lights. To keep other lights running, try disabling just the controller in SignalRGB. Check for other controller utilities before increasing gain. Boosting loud sounds can introduce distortion.

In the standard build, we heard clear ringtones at 0 dB with SignalRGB closed, including after switching back from the mouse. We have not verified calls, alerts, the keypad, police radio, GPS or mini-game audio. Only sounds the game sends to the pad can play there. The speaker option targets wired USB. Native Bluetooth playback is unsupported and USB wireless adapters remain untested.

Thanks to [Harmer2 for the request and testing leads](https://github.com/iceboerg00/larp-amd/issues/1174#issuecomment-7676764597). This adapts [a-elkaim’s speaker work](https://github.com/larpcity/larp/pull/3116) at `8e3c7ba`, with USB audio fields identified by cparedes and qweeren. The USB speaker settings draw on [up2urheadlights and DS5Dongle](https://github.com/awalol/DS5Dongle/pull/263), [the speaker output correction](https://github.com/awalol/DS5Dongle/commit/77d378effcda11abee87f9be1ac31d6518e87560) and [DS5_Bridge](https://github.com/SundayMoments/DS5_Bridge/commit/98ce02c1d560ace247d25fa3bdf2de28e563405b). This port selects the speaker when the pad becomes active and repeats the selection once after USB audio starts. It releases the speaker on keyboard or mouse input and on exit.

## PC controls and menus

This release adapts [DanOSG’s menu and input work](https://github.com/iceboerg00/larp-amd/pull/1189), including Nicolas Ferreira’s menu pointer and [Triston1228’s native Settings work](https://github.com/larpcity/larp/pull/4099). Standard Play, shader preparation and benchmarks use the 1.5.7 companion, leaving the original executable intact. Click a numbered reference in the launcher to open its GitHub discussion.

- **Controls → Driving camera recenter → After 1.5 s** lets you look around with the mouse. Once movement stops, the game takes over centring the camera. **Free look** disables this. **Game default** follows the regular camera.
- Use Esc to go back in menus, Q/E to change tabs and Enter to select. Rebind the three menu shortcuts in Controls. On AZERTY, the movement keys follow their physical positions.
- **Experimental → Mouse menu controls** adds hover, click, wheel and drag support on compatible game menus. Use Q/E for tabs. The pointer stays visible when idle. The map and F10 still use their own controls.
- **Experimental → Native game settings** adds key bindings under **Settings → Controller** and graphics options under **Settings → Display** on supported builds. Press Enter and choose a new key. The row updates immediately, even when the pointer stays still. Esc cancels the change. Reset backs up the active controls file and restores key bindings. Close and reopen the launcher after changing keys in the game. Restart the game to refresh any key icons that still show an old binding.
- Save and restart when changing either experiment. Both default to off. Disable them independently to diagnose an issue.
- For [#1191](https://github.com/iceboerg00/larp-amd/issues/1191) use automatic prompts. Test a DualSense connected before launch, a bound keyboard key, then a controller button again. Try the same steps after connecting the controller at the account picker. Fixed icon choices stay fixed.

## Ray tracing input checks

Under **Experimental → Rendering**, enable **Ray tracing input checks**, save and restart. This tests a proposed workaround for [#1150](https://github.com/iceboerg00/larp-amd/issues/1150). It skips rays with non-finite coordinates or a zero direction vector at 23 inline ray queries across three replacement shaders. It needs the stock AMD 4.7.3 shader set. The launcher checks those files and creates an isolated copy in the cache. A switch may trigger a pipeline reload. Turn it off and restart to return to the original shader folder.

Keep **GPU crash data** on when collecting crash evidence. To measure its overhead, leave the ray checks off and run the same benchmark with crash data on and off. You can compare the selected modes in the system log. A successful drive cannot establish a fix for intermittent crashes.

Thanks to [amarovndres](https://github.com/larpcity/larp/issues/5420#issuecomment-7657979145) for the validation idea and [Kovcsvok](https://github.com/iceboerg00/larp-amd/issues/1150#issuecomment-7673438772), dvdtiago and yebiwaka for crash reports and tests.

[Benchmark results and limits](https://github.com/bizzlebug/larp-vice-city-ui/blob/v1.5.3/benchmarks/1150.md)

## Audio and weather

In **Experimental**, enable **Asynchronous audio processing**, save and restart. Try the defaults first (4 decoding threads, 2 reverb threads, 60 ms of buffered audio). Repeat a route with traffic and the radio on. Listen for static, missing sounds, changes to reverb and extra delay. A larger buffer can add latency. Switch it off and restart to go back to inline processing. **Turn all off** leaves your thread and buffer choices saved.

For measurements, add `AUDIO_DIAG=1` under **Advanced switches** for both runs. Copy `logs\play.log` after closing the game each time. Compare five-second entries with similar call counts. These times measure work on the calling thread. Total CPU usage and audible quality need separate checks. Remove the diagnostic switch afterwards.

In **Graphics**, enable **Dynamic weather fix**, save and restart. This exposes the AMD 4.7.3 weather and season hooks on supported game builds. It does not force an immediate weather change. Existing `WEATHER_FIX=1` in Advanced is recognised until you set the dedicated control. Weather is independent of the Experimental reset.

## Save Manager

Save in the game and close it. Open **Save Manager** in the launcher and choose **+ New archive**. Give the archive a name and optional notes about your mission, location or test. **Rename** edits either field later. Search by name, notes, date or slot ID. The list also shows when each archive was created, the files it contains and its size.

Each archive keeps the entire set of slots and the matching profile storage together. It copies both `saves` and `storage` from `data\7952987A` into `save-archives` beside `launcher.cmd`. Names and notes stay in the archive metadata. The game's own filenames and 15-slot menu stay the same. You can keep more than 15 archives as long as you have disk space.

**Restore** asks for confirmation, checks the archive and automatically backs up the current set before replacing it. To undo, select **Automatic** and restore the backup from just before the change. If the launcher reports an interrupted restore, keep the game closed and preserve both the current data and the entire archive folder for recovery.

Use the standard data location. Custom DATA_DIR settings and linked save folders are unsupported. When moving installations, copy the entire `save-archives` folder along with your game data. Keep a separate backup on another drive for protection against disk failure.

## Experimental

All nine experiments default to off. Save the settings and restart the game after each change. **Turn all off** turns off all nine experiments. The choices persist in `launcher.ini` until you turn them off.

For a comparison, first try the same spot or benchmark route with all nine off. Select just one change and repeat the route. Choose **mine** in Benchmark to test frame generation. The fixed benchmark disables frame generation. F9 shows performance in game. The next launch replaces `logs\play.log` and `logs\system.log`, so save the logs after each run.

| Option | What to check |
| --- | --- |
| [DualSense speaker](https://github.com/iceboerg00/larp-amd/issues/1174) | Preview a ringtone over USB. Switch to the mouse, then try the controller again. |
| [Mouse menu controls](https://github.com/iceboerg00/larp-amd/pull/1189) | Hover, wheel and select on the pause menu. Verify the camera responds after leaving. |
| [Native game settings](https://github.com/iceboerg00/larp-amd/pull/1189) | Verify key changes, graphics settings and saved preferences after restarting. |
| [Ray tracing input checks](https://github.com/iceboerg00/larp-amd/issues/1150) | Test repeated entries into the world with GPU crash data on. Watch for device loss, missing reflections or broken lighting. |
| [Asynchronous audio processing](https://github.com/iceboerg00/larp-amd/issues/1161) | Listen for crackling, latency or missing audio during a busy drive. |
| [Night window flicker fix](https://github.com/iceboerg00/larp-amd/pull/1127) | Pan the camera across a skyline at night. Check whether a building's lit windows flicker or change colour. |
| [Pipeline stutter reduction](https://github.com/iceboerg00/larp-amd/pull/1126) | Compare short freezes while driving. An eligible draw can be skipped for one frame. A saved numeric **Pipeline wait** is respected. Full becomes 8 ms for this run only. Set 8 ms manually for both runs if you want to isolate the change to indirect draws. |
| [Even frame pacing](https://github.com/iceboerg00/larp-amd/pull/1103) | Use frame generation with DLSS, MVFG or FSR with the proxy off. Check smoothness during camera pans. XeSS and the FSR proxy control their own presentation. |
| [Motion vector frame generation](https://github.com/iceboerg00/larp-amd/pull/1102) | Use FSR or DLSS upscaling. Start at 2x, then try 3x or 4x. Compare ghosting, latency, base FPS and displayed FPS. Off restores the previous generator and multiplier on the next launch. |

These are experimental builds. Save before testing. If a change causes a crash, turn it off and restart. A change of executable can trigger a pipeline cache check. Keep your cache.

## Building from source

Set the DXC environment variable to the path of dxc.exe from Windows SDK 10.0.26100.0. Use DXC 1.8.2502.11 to build the separate optional ray checks from the unmodified shader sources. Supply a clean, unpacked 4.7.3 release. The builder checks every original target against the shipped bytes, verifies the shader interfaces and counts all 23 guarded queries after optimisation. Include the generated folder alongside `ray-guard.ps1` in the launcher package.

~~~powershell
python tools/vice-city/build_ray_guard.py C:/LARP/stock473 tools/vice-city/ray-guard --dxc "$env:DXC"
~~~

Use the project's Windows build prerequisites, including Rust, MSVC, the Windows SDK and DXC. Save Manager runs entirely in the launcher. From the root of this source checkout, build the companion and copy it into the theme folder.

```powershell
$env:LARP_VERSION = 'amd-4.7.3-vice-1.5.7'
$env:LARP_RELEASE_VERSION = $env:LARP_VERSION
$env:CARGO_PROFILE_RELEASE_LTO = 'off'
$env:CARGO_PROFILE_RELEASE_DEBUG = '0'
$env:RUSTFLAGS = "--remap-path-prefix=$env:USERPROFILE=/build"
cargo build --release --locked -p larp
Copy-Item -LiteralPath target\release\larp.exe -Destination tools\vice-city\larp-vice.exe
Copy-Item -LiteralPath LICENSE -Destination tools\vice-city\LICENSE.txt
python tools/vice-city/build_shadow_fixes.py C:/LARP/stock473 tools/vice-city/shadow-fixes
```

Keep the generated `shadow-fixes` folder in the package. The builder checks the clean AMD 4.7.3 shader set and packages six updated shadow shaders and the new tile counter.

1. Finish any shader build and close the launcher and game. If an earlier theme is installed, restore it using its own folder before replacing anything.
2. Copy the full `tools\vice-city` folder next to `launcher.cmd` in an unpacked AMD 4.7.3 release. Keep the folder there for the artwork and restore script.
3. Double-click `vice-city/Install.cmd` to install with a desktop shortcut. Alternatively, add `-NoShortcut` to the following command to skip it. Open PowerShell beside `launcher.cmd` and run the following command.

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\vice-city\theme.ps1
```

The installer verifies the original launcher and options table by SHA-256, then backs up the launcher as `bin\launcher2.ps1.vice-original`. Open `launcher.cmd` as usual.

## Keyboard and mouse

Open **Controls** to edit individual bindings or apply **GTA V PC** or **LARP Classic**. Search by action or key, click a binding and press the new key or mouse button. Use **+** for alternatives where supported and **Delete** to clear a slot. Back up `controls.ini` before saving a preset if you want to recover your previous bindings.

The GTA V PC preset enables **Mouse flight**. Pull back to climb, push forward to dive and move sideways to roll. The arrow keys and numpad also control pitch and roll. Use **Save** and restart the game after changing controls.

### Recover existing bindings

**Controls** shows which local file the launcher uses. It checks `controls.ini` beside `launcher.cmd` first, then `data\7952987A\controls.ini`, then `bin\controls.ini`. An empty file counts as a choice to use defaults. An explicit `CONTROLS_INI` in Advanced switches can override the file the game reads. The editor only saves to the local LARP folder.

- If your controls are in **bin** or **data**, the launcher reads them automatically. The first saved control edit creates a root copy and a timestamped `controls.ini.*.bak` backup of the source. Your original stays in place. Opening the launcher or changing only the vehicle layout leaves control files alone.
- If an earlier launcher already created a root file, choose **Import from bin** or **Import from data** on the Controls page. Review the changes, then choose **Save** or **Discard**. The import applies the listed bindings and driving and flight modes. It keeps root-only actions such as a separate vehicle interaction key and backs up the old root file when you save.
- To restore a backup, close the game and launcher, set the current root file aside and copy the desired backup to `controls.ini` beside `launcher.cmd`.

### Pattern 2 vehicle controls

Use this with the game's second control layout. The launcher cannot detect the in-game layout.

1. In **Controls**, turn on **Keyboard driving** and set **Vehicle layout** to **Pattern 2**.
2. Assign **Headlights** and **Horn**, for example `H` and `Mouse3`. If you used the workaround from [#1143](https://github.com/iceboerg00/larp-amd/issues/1143), remove the extra `H` from **Jump** first. Keep your usual jump key.
3. Optionally assign **Vehicle interaction (X)**. Choosing `Shift` replaces lean while driving. Leave the slot empty to keep lean.
4. Save and restart. Choose **Default** to switch back.

Pattern 2 sends Xbox X for headlights while driving. The default layout uses B. X is contextual, so the game decides what it does and may still show the original prompt. Assigning a dedicated horn prevents the on-foot left-stick binding from also honking. These changes apply at the wheel and leave on-foot, flight and gamepad controls alone.

## Display, camera and shaders

- **Display** uses the AMD 4.7.3 **HDR10** and **HDR paper white** settings. Enable Windows HDR on your gaming display first.
- **Graphics → Camera effects** has independent **Speed vignette** and **Aim vignette** switches. Both default to On. Disabling either is experimental and may change exposure or trigger shader rebuilding.
- The shader compilation thread selector offers **4** and **2** for systems where pipeline preparation stalls. Fewer threads may slow a full build.


## Restore before upgrading

Close the launcher and game. Run this from the folder containing `launcher.cmd`.

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\vice-city\theme.ps1 -Restore
```

The script verifies the installed launcher and backup before restoring the original. It keeps saved controls. After a successful restore you can remove the `vice-city` folder.

## Tests

From the checkout root, supply a clean unpacked release and the companion built above. The Windows smoke test uses temporary copies, exercises the launcher settings and verifies restoration without starting the game.

```powershell
cargo test --release --locked -p larp-hle --lib modules::gameinput::
cargo test --release --locked -p larp-hle --lib -- settings:: mapmouse:: vehicle::
python tools\vice-city\tests\ui154.py 'C:\path\to\stock-4.7.3'
python tools\vice-city\tests\standard.py 'C:\path\to\stock-4.7.3' tools\vice-city\larp-vice.exe
python tools\vice-city\tests\controls_migration.py 'C:\path\to\stock-4.7.3' tools\vice-city\larp-vice.exe
powershell.exe -STA -NoProfile -ExecutionPolicy Bypass -File tools\vice-city\tests\save_manager.ps1
cargo test --release --locked -p larp-hle --lib -- modules::apu:: modules::dsp:: modules::audio::
python tools\vice-city\tests\experimental153.py 'C:\path\to\stock-4.7.3' 'C:\path\to\Vice-City-UI-1.5.7.zip'
python tools\vice-city\tests\experimental152.py 'C:\path\to\stock-4.7.3' 'C:\path\to\Vice-City-UI-1.5.7.zip'
python tools\vice-city\tests\save_ui.py 'C:\path\to\stock-4.7.3' 'C:\path\to\Vice-City-UI-1.5.7.zip'
```

## Credits

The Vice City UI team added the DualSense connection change for [#1174](https://github.com/iceboerg00/larp-amd/issues/1174). It shares the existing prompt and feedback handling across native PlayStation, SDL and XInput devices.

Thanks to [Triv89](https://github.com/Triv89) for the following LARP AMD contributions adapted in 1.5.7.

- Driving controls [#1274](https://github.com/iceboerg00/larp-amd/pull/1274), camera [#1261](https://github.com/iceboerg00/larp-amd/pull/1261), map cursor [#1269](https://github.com/iceboerg00/larp-amd/pull/1269) and controller quit [#1270](https://github.com/iceboerg00/larp-amd/pull/1270).
- Barrier merging [#1256](https://github.com/iceboerg00/larp-amd/pull/1256), descriptor reuse [#1291](https://github.com/iceboerg00/larp-amd/pull/1291), ray tracing bounds [#1279](https://github.com/iceboerg00/larp-amd/pull/1279), invalid geometry handling [#1286](https://github.com/iceboerg00/larp-amd/pull/1286), local and sun shadows [#1266](https://github.com/iceboerg00/larp-amd/pull/1266) and shader cache recovery [#1289](https://github.com/iceboerg00/larp-amd/pull/1289).
- XMA voice continuity [#1273](https://github.com/iceboerg00/larp-amd/pull/1273) and the finite-value reverb guard from [#1258](https://github.com/iceboerg00/larp-amd/pull/1258). Decoder priority stays unchanged.

Thanks to [basrodriguezr](https://github.com/basrodriguezr) for the packet ownership changes in [#1294](https://github.com/iceboerg00/larp-amd/pull/1294). This build adopts the packet lifetime fix only and keeps its existing audio threads.

The linked ports credit the original [LarpCity](https://github.com/larpcity/larp) and [VODKA](https://github.com/skuza-oss/vodka) contributors. The shadow changes build on work by Hoernchen, lysergia25 and michaelcaxias. The ray tracing and XMA changes draw on work by DixonEurAnoos, gamingwithhomie and s3lverd.

Thanks to [gussXX for the audio patch and investigation](https://github.com/iceboerg00/larp-amd/issues/1161), [HolyRoses for the unity-rate conversion work](https://github.com/larpcity/larp/pull/2903), and the upstream contributors credited there, including Androtim/MiniXS, ReTerryDavis/ReVIctory #37, DropItLikeItsHot and LarpCity. This opt-in adaptation includes APU and DSP workers, buffered PCM and non-blocking refill. It keeps the AMD 4.7.3 XMA decoder. Parallel XMA decoding and frame carry from the attachment are excluded.

The weather control uses [sov87’s fix](https://github.com/sov87/larp-weather-fix) as ported by LARP AMD. See [#1095](https://github.com/iceboerg00/larp-amd/issues/1095).

Based on the [LARP AMD launcher](https://github.com/iceboerg00/larp-amd). Theme code under GPLv3. Sunset generated with OpenAI. GTA VI logo and trademarks belong to their respective owners. Unofficial fan project.
