# Vice City UI 1.5.7 for LARP AMD 4.7.3

**[Download the standard launcher](https://github.com/bizzlebug/larp-vice-city-ui/releases/download/v1.5.7/Vice-City-UI-1.5.7.zip)** · [Install](#install) · [Upgrade](#upgrading) · [Recover bindings](#recover-existing-bindings) · [Save Manager](#save-manager) · [Release notes and checksum](https://github.com/bizzlebug/larp-vice-city-ui/releases/tag/v1.5.7)

## What's new in 1.5.7

**Plug in a DualSense while you play.** Sign in with the keyboard, connect the controller by USB and press a button. If you unplug it again, the same player can keep playing on the keyboard. For speaker audio, enable **Experimental → DualSense → DualSense speaker**, save and restart once.

- **Driving and menus.** Press F8 to check the recenter mode and press it again within three seconds to change it. Tab + Q switches wheel panels with default bindings. Move a stick to take the map cursor back from the mouse. Quit game is available in F10 settings with confirmation.
- **Graphics.** Corrected barrier merging, descriptor reuse, ray tracing bounds and invalid geometry handling. Seven updated shadow shaders load separately from the original shader folder. If a cache write fails, a successful shader translation remains usable.
- **Audio.** Keep XMA overlap at full precision, preserve queued Opus input and stop invalid samples from affecting reverb. The existing asynchronous audio option and scheduling defaults remain unchanged.
- **Benchmarks.** On a fresh profile, the launcher counts completed drives and skips the CSV heading.

[1.5.7 in-game checks and limitations](benchmarks/1.5.7.md) · [Contributors](#credits) · [Upstream PR #1075](https://github.com/iceboerg00/larp-amd/pull/1075)

![Vice City UI 1.5.7 with optional mouse, native settings, USB speaker and audio processing enabled](Play157.png)

## Automatic installation

1. Close the game and launcher. Back up your saves. If upgrading, restore the previous theme with its own installer and move the old `vice-city` folder aside.
2. Extract **Vice-City-UI-1.5.7.zip** anywhere, including your Desktop. Run **vice-city/Install.cmd**.
3. Confirm the detected stock AMD 4.7.3 installation or browse to the folder containing both `launcher.cmd` and `bin`. Leave the installed `vice-city` folder there for artwork and restore.

Use the **LARP Vice City M3** desktop shortcut for standard play. This package contains no trainer. The existing M3 profile stays on by default and preserves your graphics settings. No new performance experiments are included.

An unofficial Windows launcher for the [original AMD 4.7.3 Windows package](https://github.com/iceboerg00/larp-amd/releases/tag/amd-4.7.3). The standard download includes the launcher and its companion executable. It contains no game files or trainer components. The [separate 1.5.6 story trainer edition](https://github.com/bizzlebug/larp-vice-city-ui/releases/tag/v1.5.6-trainer) has its own source, download and setup instructions.

## DualSense feedback

Using the keyboard or mouse stops controller vibration, adaptive trigger effects and speaker playback. Press a controller button, pull a trigger or deliberately move a stick to bring feedback back. This works even with fixed button prompts. Small amounts of stick drift should leave feedback off.

### Try the speaker over USB

1. Connect a single DualSense over USB before or during play. Allow a few seconds for the audio device to appear. Leave its headphone jack empty and keep haptics enabled.
2. In **Experimental → DualSense**, turn on **DualSense speaker**. Start at **0 dB**. **Police radio on controller** is a separate option that requires the speaker. Both switches default to off.
3. Save and restart. With the game in focus, use the controller to preview ringtones in the in-game phone settings. Try the mouse, then use the pad again. Switching windows pauses feedback and new phone sounds return to the main audio device.

**If audio is quiet, broken or missing**, try closing SignalRGB before launch. Its Sony DualSense plugin can overwrite the speaker volume and output routing when it updates the lights. To keep other lights running, try disabling just the controller in SignalRGB. Check for other controller utilities before increasing gain. Boosting loud sounds can introduce distortion.

In 1.5.7 we verified wired USB reconnect, vibration and a ringtone at 0 dB with Steam and SignalRGB closed. We have not verified calls, alerts, the keypad, police radio, GPS or mini-game audio. Only sounds the game sends to the pad can play there. The speaker option targets wired USB. Native Bluetooth playback is unsupported and USB wireless adapters remain untested.

![Experimental tab showing the wired DualSense speaker, volume and police radio controls](Experimental155.png)

Thanks to [Harmer2 for the request and testing leads](https://github.com/iceboerg00/larp-amd/issues/1174#issuecomment-7676764597). This adapts [a-elkaim’s speaker work](https://github.com/larpcity/larp/pull/3116) at `8e3c7ba`, with USB audio fields identified by cparedes and qweeren. The USB speaker settings draw on [up2urheadlights and DS5Dongle](https://github.com/awalol/DS5Dongle/pull/263), [the speaker output correction](https://github.com/awalol/DS5Dongle/commit/77d378effcda11abee87f9be1ac31d6518e87560) and [DS5_Bridge](https://github.com/SundayMoments/DS5_Bridge/commit/98ce02c1d560ace247d25fa3bdf2de28e563405b). This port selects the speaker when the pad becomes active and repeats the selection once after USB audio starts. It releases the speaker on keyboard or mouse input and on exit.

## PC controls and menus

This release adapts [DanOSG’s menu and input work](https://github.com/iceboerg00/larp-amd/pull/1189), including Nicolas Ferreira’s menu pointer and [Triston1228’s native Settings work](https://github.com/larpcity/larp/pull/4099). Standard Play, shader preparation and benchmarks use the 1.5.7 companion, leaving the original executable intact. Click a numbered reference in the launcher to open its GitHub discussion.

- **Controls → Driving camera recenter → After 1.5 s** lets you look around with the mouse. Once movement stops, the game takes over centring the camera. **Free look** disables this. **Game default** follows the regular camera.
- Use Esc to go back in menus, Q/E to change tabs and Enter to select. Rebind the three menu shortcuts in Controls. On AZERTY, the movement keys follow their physical positions.
- **Experimental → Mouse menu controls** adds hover, click, wheel and drag support on compatible game menus. Use Q/E for tabs. The pointer stays visible when idle. The map and F10 still use their own controls.
- **Experimental → Native game settings** adds key bindings under **Settings → Controller** and graphics options under **Settings → Display** on supported builds. Press Enter and choose a new key. The row updates immediately, even when the pointer stays still. Esc cancels the change. Reset backs up the active controls file and restores key bindings. Close and reopen the launcher after changing keys in the game. Restart the game to refresh any key icons that still show an old binding.
- Save and restart when changing either experiment. Both default to off. Disable them independently to diagnose an issue.
- For [#1191](https://github.com/iceboerg00/larp-amd/issues/1191) use automatic prompts. Test a DualSense connected before launch, a bound keyboard key, then a controller button again. Try the same steps after connecting the controller at the account picker. Fixed icon choices stay fixed.

![Driving camera recenter set to After 1.5 s](Controls155.png)

## Ray tracing input checks

Under **Experimental → Rendering**, enable **Ray tracing input checks**, save and restart. This tests a proposed workaround for [#1150](https://github.com/iceboerg00/larp-amd/issues/1150). It skips rays with non-finite coordinates or a zero direction vector at 23 inline ray queries across three replacement shaders. It needs the stock AMD 4.7.3 shader set. The launcher checks those files and creates an isolated copy in the cache. A switch may trigger a pipeline reload. Turn it off and restart to return to the original shader folder.

Keep **GPU crash data** on when collecting crash evidence. To measure its overhead, leave the ray checks off and run the same benchmark with crash data on and off. You can compare the selected modes in the system log. A successful drive cannot establish a fix for intermittent crashes.

Thanks to [amarovndres](https://github.com/larpcity/larp/issues/5420#issuecomment-7657979145) for the validation idea and [Kovcsvok](https://github.com/iceboerg00/larp-amd/issues/1150#issuecomment-7673438772), dvdtiago and yebiwaka for crash reports and tests.

[Earlier 1.5.3 benchmark results and limits](benchmarks/1150.md)

## Audio and weather

In **Experimental**, enable **Asynchronous audio processing**, save and restart. Try the defaults first (4 decoding threads, 2 reverb threads, 60 ms of buffered audio). Repeat a route with traffic and the radio on. Listen for static, missing sounds, changes to reverb and extra delay. A larger buffer can add latency. Switch it off and restart to go back to inline processing. **Turn all off** leaves your thread and buffer choices saved.

For measurements, add `AUDIO_DIAG=1` under **Advanced switches** for both runs. Copy `logs\play.log` after closing the game each time. Compare five-second entries with similar call counts. These times measure work on the calling thread. Total CPU usage and audible quality need separate checks. Remove the diagnostic switch afterwards.

In **Graphics**, enable **Dynamic weather fix**, save and restart. This exposes the AMD 4.7.3 weather and season hooks on supported game builds. It does not force an immediate weather change. Existing `WEATHER_FIX=1` in Advanced is recognised until you set the dedicated control. Weather is independent of the Experimental reset.

![Graphics page with the dynamic weather toggle](Graphics473.png)

## Save Manager

![Named save archives with notes and an automatic backup, using sample data](SaveManager473.png)

Save in the game and close it. Open **Save Manager** in the launcher and choose **+ New archive**. Give the archive a name and optional notes about your mission, location or test. **Rename** edits either field later. Search by name, notes, date or slot ID. The list also shows when each archive was created, the files it contains and its size.

Each archive keeps the entire set of slots and the matching profile storage together. It copies both `saves` and `storage` from `data\7952987A` into `save-archives` beside `launcher.cmd`. Names and notes stay in the archive metadata. The game's own filenames and 15-slot menu stay the same. You can keep more than 15 archives as long as you have disk space.

**Restore** asks for confirmation, checks the archive and automatically backs up the current set before replacing it. To undo, select **Automatic** and restore the backup from just before the change. If the launcher reports an interrupted restore, keep the game closed and preserve both the current data and the entire archive folder for recovery.

Use the standard data location. Custom DATA_DIR settings and linked save folders are unsupported. When moving installations, copy the entire `save-archives` folder along with your game data. Keep a separate backup on another drive for protection against disk failure.

Thanks to [GnarlySloth for the archive request](https://github.com/iceboerg00/larp-amd/issues/1155). Verification so far covers offline file restores and the launcher interface. Loading restored progress in-game still needs testing.

## Controls and graphics

- **Recover missing controls.** See the active file, import earlier keyboard and mouse bindings, and review changes before saving. Thanks to [massa-bixo for testing Pattern 2 and finding the file conflict](https://github.com/iceboerg00/larp-amd/issues/1143#issuecomment-7665380519).
- **Test nine experimental options separately.** All start off. The Play page shows which experiments are selected. **Turn all off** clears them together.
- **AMD 4.7.3 support.** Keeps the launcher’s searchable control presets, mouse flight, HDR10 settings, shader build thread choices and camera effects.

## Install

For manual installation only, follow the steps below instead of running AutoSetup.

1. Close the game and launcher. Back up your settings and saves. Use a clean LARP AMD **4.7.3** Windows installation.
2. Extract **Vice-City-UI-1.5.7.zip** from the release assets. Keep the entire `vice-city` folder next to `launcher.cmd`. GitHub’s automatic source archives omit compiled programs.
3. In PowerShell, from the folder containing `launcher.cmd`, run

~~~powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\vice-city\theme.ps1
~~~

Open `launcher.cmd`. The installer verifies the original launcher and options table and backs up the stock launcher. It keeps `bin\larp.exe` in place. Switching executables may cause a pipeline cache check or a shader rebuild. Keep your cache.

## Upgrading

**Updating LARP itself?** Keep the old folder as a backup. Install stock 4.7.3 in a new folder. With the game closed, copy your `data` folder, including both saves and storage, your entire `save-archives` folder if present, and your cache and settings as needed. If your old bindings only exist in `bin\controls.ini`, copy that one file to the new installation’s `bin` folder. Leave the old binaries behind. Then follow [Install](#install).

**Already running a theme on 4.7.3?** [Restore it](#restore-before-upgrading) using its own installer before replacing the old `vice-city` folder. Keep a backup of that folder until the upgrade is complete.

## Experimental

![Audio processing and its thread and buffer settings](Audio473.png)

All nine experiments default to off. Save the settings and restart the game after each change. **Turn all off** turns off all nine experiments. The choices persist in `launcher.ini` until you turn them off.

For a comparison, first try the same spot or benchmark route with all nine off. Select just one change and repeat the route. Choose **mine** in Benchmark to test frame generation. The fixed benchmark disables frame generation. F9 shows performance in game. The next launch replaces `logs\play.log` and `logs\system.log`, so save the logs after each run.

| Option | What to check |
| --- | --- |
| [DualSense speaker](https://github.com/iceboerg00/larp-amd/issues/1174) | Preview a phone ringtone over USB, switch to the mouse and then try the controller again. |
| [Mouse menu controls](https://github.com/iceboerg00/larp-amd/pull/1189) | Hover, wheel and select on the pause menu. Verify the camera responds after leaving. |
| [Native game settings](https://github.com/iceboerg00/larp-amd/pull/1189) | Verify key changes, graphics settings and saved preferences after restarting. |
| [Ray tracing input checks](https://github.com/iceboerg00/larp-amd/issues/1150) | Test repeated entries into the world with GPU crash data on. Watch for device loss, missing reflections or broken lighting. |
| [Asynchronous audio processing](https://github.com/iceboerg00/larp-amd/issues/1161) | Listen for crackling, latency or missing audio during a busy drive. |
| [Night window flicker fix](https://github.com/iceboerg00/larp-amd/pull/1127) | Pan the camera across a skyline at night. Check whether a building's lit windows flicker or change colour. |
| [Pipeline stutter reduction](https://github.com/iceboerg00/larp-amd/pull/1126) | Compare short freezes while driving. An eligible draw can be skipped for one frame. A saved numeric **Pipeline wait** is respected. Full becomes 8 ms for this run only. Set 8 ms manually for both runs if you want to isolate the change to indirect draws. |
| [Even frame pacing](https://github.com/iceboerg00/larp-amd/pull/1103) | Use frame generation with DLSS, MVFG or FSR with the proxy off. Check smoothness during camera pans. XeSS and the FSR proxy control their own presentation. |
| [Motion vector frame generation](https://github.com/iceboerg00/larp-amd/pull/1102) | Use FSR or DLSS upscaling. Start at 2x, then try 3x or 4x. Compare ghosting, latency, base FPS and displayed FPS. Off restores the previous generator and multiplier on the next launch. |

These are experimental builds. Save before testing. If a change causes a crash, turn it off and restart. A change of executable can trigger a pipeline cache check. Keep your cache.

## Keyboard and mouse

Open **Controls** to edit individual bindings or apply **GTA V PC** or **LARP Classic**. Search by action or key, click a binding and press the new key or mouse button. Use **+** for alternatives where supported and **Delete** to clear a slot. Back up `controls.ini` before saving a preset if you want to recover your previous bindings.

The GTA V PC preset enables **Mouse flight**. Pull back to climb, push forward to dive and move sideways to roll. The arrow keys and numpad also control pitch and roll. Use **Save** and restart the game after changing controls.

### Recover existing bindings

![Choose Import from bin to recover an older profile](Controls473.png)

**Controls** shows which local file the launcher uses. It checks `controls.ini` beside `launcher.cmd` first, then `data\7952987A\controls.ini`, then `bin\controls.ini`. An empty file counts as a choice to use defaults. An explicit `CONTROLS_INI` in Advanced switches can override the file the game reads. The editor only saves to the local LARP folder.

- If your controls are in **bin** or **data**, the launcher reads them automatically. The first saved control edit creates a root copy and a timestamped `controls.ini.*.bak` backup of the source. Your original stays in place. Opening the launcher or changing only the vehicle layout leaves control files alone.
- If an earlier launcher already created a root file, choose **Import from bin** or **Import from data** on the Controls page. Review the changes, then choose **Save** or **Discard**. The import applies the listed bindings and driving and flight modes. It keeps root-only actions such as a separate vehicle interaction key and backs up the old root file when you save.
- To restore a backup, close the game and launcher, set the current root file aside and copy the desired backup to `controls.ini` beside `launcher.cmd`.

### Pattern 2 vehicle controls

![Keyboard driving and Pattern 2 vehicle controls](Pattern2473.png)

Use this with the game's second control layout. The launcher cannot detect the in-game layout.

1. In **Controls**, turn on **Keyboard driving** and set **Vehicle layout** to **Pattern 2**.
2. Assign **Headlights** and **Horn**, for example `H` and `Mouse3`. If you used the workaround from [#1143](https://github.com/iceboerg00/larp-amd/issues/1143), remove the extra `H` from **Melee / contextual action (X)** first. Keep your usual jump key.
3. Optionally assign **Vehicle interaction (X)**. Choosing `Shift` replaces lean while driving. Leave the slot empty to keep lean.
4. Save and restart. Choose **Default** to switch back.

Pattern 2 sends Xbox X for headlights while driving. The default layout uses B. X is contextual, so the game decides what it does and may still show the original prompt. Assigning a dedicated horn prevents the on-foot left-stick binding from also honking. These changes apply at the wheel and leave on-foot, flight and gamepad controls alone.

## Display, camera and shaders

- **Display** uses the AMD 4.7.3 **HDR10** and **HDR paper white** settings. Enable Windows HDR on your gaming display first.
- **Graphics → Camera effects** has independent **Speed vignette** and **Aim vignette** switches. Both default to On. Disabling either is experimental and may change exposure or trigger shader rebuilding.
- The shader compilation thread selector offers **4** and **2** for systems where pipeline preparation stalls. Fewer threads may slow a full build.

Clear conflicting advanced switches before comparing settings.

## Restore before upgrading

Close the launcher and game. Run this from the folder containing `launcher.cmd`.

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\vice-city\theme.ps1 -Restore
```

The script verifies the installed launcher and backup before restoring the original. It keeps saved controls. After a successful restore you can remove the `vice-city` folder.

## Build and verification

[Download the complete 1.5.7 source](https://github.com/bizzlebug/larp-vice-city-ui/releases/download/v1.5.7/Vice-City-UI-1.5.7-Source.zip) or use [the exact runtime commit](https://github.com/bizzlebug/larp-amd/tree/96461250e2bd0a4eb86883f4e1ffc35b0e4896d6). Follow the [Windows build instructions](https://github.com/bizzlebug/larp-amd/blob/96461250e2bd0a4eb86883f4e1ffc35b0e4896d6/tools/vice-city/README.md#building-from-source) in that checkout, including the shadow shader and optional ray guard builders. The launcher-only repository has no precompiled runtime or shader files.

For an offline installation and restore check, run the following command with the release ZIP and a clean, unpacked 4.7.3 installation.

~~~powershell
python tests/auto_setup.py Vice-City-UI-1.5.7.zip C:\LARP\stock473
python tests/test_release.py Vice-City-UI-1.5.7.zip C:\LARP\stock473
~~~

We tested the standard build in game on Windows with a DualSense and a copied profile. The menu shortcuts worked, the cursor stayed visible and the Controller row updated immediately after rebinding. The LARP Display options appeared. Switching from DualSense to keyboard and back kept the last device's icons. While driving, the camera returned after the mouse was idle.

The physical AZERTY layout, all graphics choices and every slider still need more testing. Some gameplay prompts can keep the old key name until a restart.

## Credits

The Vice City UI team added the DualSense connection change for [#1174](https://github.com/iceboerg00/larp-amd/issues/1174). It shares the existing prompt and feedback handling across native PlayStation, SDL and XInput devices.

Thanks to [Triv89](https://github.com/Triv89) for the following LARP AMD contributions adapted in 1.5.7.

- Driving controls [#1274](https://github.com/iceboerg00/larp-amd/pull/1274), camera [#1261](https://github.com/iceboerg00/larp-amd/pull/1261), map cursor [#1269](https://github.com/iceboerg00/larp-amd/pull/1269) and controller quit [#1270](https://github.com/iceboerg00/larp-amd/pull/1270).
- Barrier merging [#1256](https://github.com/iceboerg00/larp-amd/pull/1256), descriptor reuse [#1291](https://github.com/iceboerg00/larp-amd/pull/1291), ray tracing bounds [#1279](https://github.com/iceboerg00/larp-amd/pull/1279), invalid geometry handling [#1286](https://github.com/iceboerg00/larp-amd/pull/1286), local and sun shadows [#1266](https://github.com/iceboerg00/larp-amd/pull/1266) and shader cache recovery [#1289](https://github.com/iceboerg00/larp-amd/pull/1289).
- XMA voice continuity [#1273](https://github.com/iceboerg00/larp-amd/pull/1273) and the finite-value reverb guard from [#1258](https://github.com/iceboerg00/larp-amd/pull/1258). Decoder priority stays unchanged.

Thanks to [basrodriguezr](https://github.com/basrodriguezr) for the packet ownership changes in [#1294](https://github.com/iceboerg00/larp-amd/pull/1294). This build adopts the packet lifetime fix only and keeps its existing audio threads.

The linked ports credit the original [LarpCity](https://github.com/larpcity/larp) and [VODKA](https://github.com/skuza-oss/vodka) contributors. The shadow changes build on work by Hoernchen, lysergia25 and michaelcaxias. The ray tracing and XMA changes draw on work by DixonEurAnoos, gamingwithhomie and s3lverd.

Thanks to [Harmer2](https://github.com/iceboerg00/larp-amd/issues/1174) for reporting the connection issue. The allocator recovery change follows [LarpCity #5691](https://github.com/larpcity/larp/pull/5691).

Thanks to [gussXX for the audio patch and investigation](https://github.com/iceboerg00/larp-amd/issues/1161), [HolyRoses for the unity-rate conversion work](https://github.com/larpcity/larp/pull/2903), and the upstream contributors credited there, including Androtim/MiniXS, ReTerryDavis/ReVIctory #37, DropItLikeItsHot and LarpCity. This opt-in adaptation includes APU and DSP workers, buffered PCM and non-blocking refill. It keeps the AMD 4.7.3 XMA decoder. Parallel XMA decoding and frame carry from the attachment are excluded.

The weather control uses [sov87’s fix](https://github.com/sov87/larp-weather-fix) as ported by LARP AMD. See [#1095](https://github.com/iceboerg00/larp-amd/issues/1095).

The Experimental tab integrates work from TheDragonClaw-dev ([#1127](https://github.com/iceboerg00/larp-amd/pull/1127), [#1126](https://github.com/iceboerg00/larp-amd/pull/1126)) and neonfile ([#1103](https://github.com/iceboerg00/larp-amd/pull/1103), [#1102](https://github.com/iceboerg00/larp-amd/pull/1102)). You can try each experiment independently.

Based on [LARP AMD](https://github.com/iceboerg00/larp-amd). Launcher code under [GPLv3](LICENSE.txt). Sunset generated with OpenAI. GTA VI logo and trademarks belong to their respective owners. Unofficial fan project.
