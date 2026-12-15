# Vice City UI 1.5.8 for LARP AMD 4.7.4

[Download the Windows launcher](https://github.com/bizzlebug/larp-vice-city-ui/releases/download/v1.5.8/Vice-City-UI-1.5.8.zip) · [Full companion source](https://github.com/bizzlebug/larp-amd/tree/5f7c3b8d8c31ef25cd93e2d7dab4335ff20ca409) · [Checksums](https://github.com/bizzlebug/larp-vice-city-ui/releases/download/v1.5.8/SHA256SUMS.txt)

Install this unofficial standard launcher into a fresh [LARP AMD 4.7.4](https://github.com/iceboerg00/larp-amd/releases/tag/amd-4.7.4) folder. Back up saves first. Extract the launcher ZIP and run **vice-city/Install.cmd**. The original executable stays intact. The trainer and N10 experiments are excluded.

**N8 is enabled by default** under Experimental → Performance. It combines eight pipeline workers, earlier submission and X3D scheduling with eight additional shader replacements from Project Kovak v0.8.0. Disable N8 and restart to remove that layer. The launcher retains Save Manager, key remapping, USB DualSense speaker and reconnect support.

[Route 1 results](https://github.com/bizzlebug/larp-vice-city-ui/blob/v1.5.8/benchmarks/1.5.8.md) on a Ryzen 7 9800X3D and RX 9070 XT, repeat pair, generated frames excluded.

| Metric | Stock 4.7.4 | 1.5.8 N8 |
|---|---:|---:|
| Average FPS | 44.28 | 46.43 |
| 1% low FPS | 25.40 | 26.33 |
| P99 frame time | 33.912 ms | 34.940 ms |
| Worst frame | 134.22 ms | 42.41 ms |

Average FPS improved by 4.9%, while P99 was slightly worse. This single route does not establish visual parity or predict performance on other systems.

![Launcher preview from 1.5.7](Play157.png)

## N8 profile

Experimental → Performance enables N8 by default. It sets eight pipeline workers, early submission at weight 256 and X3D scheduling. It layers eight Project Kovak v0.8.0 shader replacements over the shadow fixes when stock replacements are enabled. Custom shader directories take precedence. Disabling the profile removes the N8 layer and scheduling overrides on the next launch. Use a separate unmodified installation for a stock comparison.

The old optional ray guard is retired because upstream removed two of its three inputs. Window ordering, indirect draw budgeting and audio offload default to on. Full pipeline waits remain full. GPU crash diagnostics are separate.
## Changes retained from 1.5.7

- **DualSense reconnect.** Player one keeps the same device ID when moving between the keyboard and a single USB pad. Connect the controller after starting the game, then press a button. Automatic prompts follow your input. Try a bound keyboard key and switch back to the pad. For the optional USB speaker, see [DualSense feedback](#dualsense-feedback).
- **Quit with a controller.** Save your progress first. Open LARP settings with **F10**, **View + Menu** or **Create + Options**. Select **Display → Menu → Quit game** or the last row of the first classic page. Confirm twice. Moving away cancels confirmation.
- **Driving.** Hold the wheel key and press the cover key to change panels (normally **Tab + Q**). Shift, Ctrl and the handbrake key use their regular bindings in the wheel and shop menus. Pattern 2 keeps its dedicated horn and headlight keys in normal driving.
- **Camera.** Press **F8** to see the current mode. Press it again within three seconds to change and save it. In **Auto**, the camera can return behind the vehicle after 1.5 seconds of mouse inactivity. The camera filters out small mouse movements while you use the controller.
- **Map.** Move a stick to take the cursor back. Move the mouse at least two pixels or click to resume mouse control.
- **Graphics and audio.** This build updates shadow shaders, checks ray tracing input ranges, clears retired descriptor slots and keeps translated shaders usable when cache writes fail. It also improves XMA audio continuity and checks reverb samples for invalid values.

The Windows allocator also releases its lock after a failed allocation. Credit to [larpcity/larp #5691](https://github.com/larpcity/larp/pull/5691) for the MSVC exception handling fix.

On a fresh profile the benchmark now counts completed drives and skips the CSV header, so requesting two drives runs both.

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

This release adapts [DanOSG’s menu and input work](https://github.com/iceboerg00/larp-amd/pull/1189), including Nicolas Ferreira’s menu pointer and [Triston1228’s native Settings work](https://github.com/larpcity/larp/pull/4099). Standard Play, shader preparation and benchmarks use the 1.5.8 companion, leaving the original executable intact. Click a numbered reference in the launcher to open its GitHub discussion.

- **Controls → Driving camera recenter → After 1.5 s** lets you look around with the mouse. Once movement stops, the game takes over centring the camera. **Free look** disables this. **Game default** follows the regular camera.
- Use Esc to go back in menus, Q/E to change tabs and Enter to select. Rebind the three menu shortcuts in Controls. On AZERTY, the movement keys follow their physical positions.
- **Experimental → Mouse menu controls** adds hover, click, wheel and drag support on compatible game menus. Use Q/E for tabs. The pointer stays visible when idle. The map and F10 still use their own controls.
- **Experimental → Native game settings** adds key bindings under **Settings → Controller** and graphics options under **Settings → Display** on supported builds. Press Enter and choose a new key. The row updates immediately, even when the pointer stays still. Esc cancels the change. Reset backs up the active controls file and restores key bindings. Close and reopen the launcher after changing keys in the game. Restart the game to refresh any key icons that still show an old binding.
- Save and restart when changing either experiment. Both default to off. Disable them independently to diagnose an issue.
- For [#1191](https://github.com/iceboerg00/larp-amd/issues/1191) use automatic prompts. Test a DualSense connected before launch, a bound keyboard key, then a controller button again. Try the same steps after connecting the controller at the account picker. Fixed icon choices stay fixed.

## Save Manager

Save in the game and close it. Open **Save Manager** in the launcher and choose **+ New archive**. Give the archive a name and optional notes about your mission, location or test. **Rename** edits either field later. Search by name, notes, date or slot ID. The list also shows when each archive was created, the files it contains and its size.

Each archive keeps the entire set of slots and the matching profile storage together. It copies both `saves` and `storage` from `data\7952987A` into `save-archives` beside `launcher.cmd`. Names and notes stay in the archive metadata. The game's own filenames and 15-slot menu stay the same. You can keep more than 15 archives as long as you have disk space.

**Restore** asks for confirmation, checks the archive and automatically backs up the current set before replacing it. To undo, select **Automatic** and restore the backup from just before the change. If the launcher reports an interrupted restore, keep the game closed and preserve both the current data and the entire archive folder for recovery.

Use the standard data location. Custom DATA_DIR settings and linked save folders are unsupported. When moving installations, copy the entire `save-archives` folder along with your game data. Keep a separate backup on another drive for protection against disk failure.

## Earlier release credits (1.5.7)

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
