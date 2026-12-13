# Vice City UI and key presets for LARP AMD 4.7.2

**[Download Vice-City-UI-1.4.2.zip](https://github.com/bizzlebug/larp-vice-city-ui/releases/download/v1.4.2/Vice-City-UI-1.4.2.zip)** · [Install](#install) · [Upgrade](#upgrading) · [Optional story trainer](#optional-story-trainer)

![Play page with the sunset skyline, GTA VI logo and pink Play button](https://raw.githubusercontent.com/bizzlebug/larp-vice-city-ui/v1.4.2/Play472.png)

An unofficial Windows launcher theme with a Miami skyline, purple backgrounds and pink accents. Requires the [original AMD 4.7.2 Windows release](https://github.com/iceboerg00/larp-amd/releases/tag/amd-4.7.2). The installer checks the original launcher and options file hashes before applying changes. No game files are included.

## Vehicle controls in 1.4.2

If the headlights key moves the door instead of turning on the lights, check which control layout you use in the game. This update adds an optional mapping for the second layout reported in [LARP AMD #1143](https://github.com/iceboerg00/larp-amd/issues/1143). The standard and trainer launchers both support it. Installation keeps your existing settings.

![Pattern 2 with Shift for vehicle interaction, Mouse3 for the horn and M for headlights](https://raw.githubusercontent.com/bizzlebug/larp-vice-city-ui/v1.4.2/Pattern2.png)

1. Search for **Pattern 2** in the launcher. Set **Keyboard driving** to **On** and **Vehicle layout** to **Pattern 2** if you use the second layout in the game. The launcher leaves the in-game layout alone.
2. Set **Headlights** to your preferred key, such as H or M. If you tried the earlier workaround, remove the extra H from your on-foot X binding first.
3. Optionally set **Vehicle interaction (X)** to Shift. While driving, this replaces Shift lean. Leave it empty to keep leaning.
4. Choose a **Horn** key, then **Save** and restart from the launcher. An assigned horn key prevents the on-foot left-stick key from also honking. With no horn key set, the original left-stick binding still works.

Pattern 2 sends Xbox X for both headlights and the extra interaction key. The game decides what X does in each situation. On-screen prompts may still show the original X key. The change applies to the keyboard and mouse in the driver’s seat. Choose **Default** and restart to undo the layout change. The standard launcher uses the included companion for Pattern 2, leaving the original executable intact.

The input tests cover the reported key combinations, both layouts and the driver-only overrides. The launcher tests cover saving, installation, switching executables and restoring the stock files. In-game feedback on the second layout is welcome on [#1143](https://github.com/iceboerg00/larp-amd/issues/1143).

## Other features

This package targets AMD 4.7.2. Both launch modes now use the official HDR10 and HDR paper white settings. The default is 150 nits. If pipeline preparation stalls near the end, search for **Shader build threads** and try 4 or 2 on your next launch. [One user reported success with 2](https://github.com/iceboerg00/larp-amd/issues/1142#issuecomment-7663266309).

The standard launcher adds arrow-key flight controls and a mouse flight switch. The optional story trainer adds phone key prompts, menu input capture and a [327-model vehicle spawner](vice-city/vice-menu-input/vehicle-list.md). It checks nearby traffic, remembers a model for the session, prepares keys, starts the engine on first driver entry and offers road-car boost. Tracker removal is experimental. It retries for five seconds and at first driver entry, keeping the factory appearance. Some presets may still trigger alerts.

![Mouse flight and Play with trainer](https://raw.githubusercontent.com/bizzlebug/larp-vice-city-ui/v1.4.0/Trainer140.png)

### Optional story trainer

Follow Install through extraction. For both launchers, use this command **instead of** the normal install command, from the folder containing launcher.cmd.

~~~powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\vice-city\theme.ps1 -Trainer
~~~

Open **vice-city\Trainer.cmd** for the trainer or **launcher.cmd** for ordinary play. Press **Insert** or **F4**, navigate with the arrows, select with Enter and go back with Backspace. On foot, choose **Vehicle → Vehicle spawner** in an open area. Placement checks vehicles only. The trainer loads native plugins from bin\vice-menu-input even when normal LARP mods are disabled. Keep that folder free of other plugins. Back up saves before experimenting.

## HDR and camera settings

![Display with HDR10 output](https://raw.githubusercontent.com/bizzlebug/larp-vice-city-ui/v1.4.2/Display472.png)

**Display → HDR10 output** defaults to Off. Enable Windows HDR on your gaming display first. This passes LARP_HDR=1 to the existing renderer. An SDR display can still give SDR output.

![Graphics camera settings](https://raw.githubusercontent.com/bizzlebug/larp-vice-city-ui/v1.4.0/Graphics471.png)

**Graphics → Camera effects** has separate **Speed vignette** and **Aim vignette** switches. Both default to On. Leave the regular vignette setting unchanged when comparing. Turning either switch off selects the included experimental larp-vice.exe for play and shader preparation. This can rebuild shaders and affect exposure as well as edge shading. The runtime checks the game build and original instructions before changing memory. Game files and the original larp.exe stay intact. For the stock runtime, turn both back on and use the Default vehicle layout in the standard launcher.

Clear conflicting Advanced switches or manual overrides, save, then restart the game through the launcher. All eight settings combinations passed launcher tests. Visual results in gameplay still need confirmation.

## Keyboard and mouse controls

![Controls page with GTA V PC and LARP Classic presets](https://raw.githubusercontent.com/bizzlebug/larp-vice-city-ui/v1.4.0/controls.png)

Open **Controls** and select **GTA V PC** or **LARP Classic**. Click a binding and press the new key or mouse button. Use **+** for alternatives where supported, **Delete** to clear a slot and **Discard** to cancel unsaved changes. Search by action or key name, such as `NUM8`. Select **Save** and restart the game.

The GTA V-inspired preset covers menus, puzzles and flight. Use Shift to sprint, Space to jump or handbrake, F to enter vehicles, E for D-pad Right interactions or the horn, and H for headlights. Use the arrow keys or Num 8/5 and 4/6 for pitch and roll. The GTA V PC preset also enables mouse flight. Pull back to climb. Search for Mouse flight to disable it.

LARP shares some actions across controller buttons. R sends the contextual X action and cannot guarantee a dedicated reload. Primary mouse triggers remain game-controlled. Presets enable keyboard driving. Installation alone leaves your controls untouched. Back up `controls.ini` before saving a preset if you want to recover custom mappings later. Restoring the launcher keeps saved controls.

## Upgrading

**Already using Vice City UI on AMD 4.7.2?** Close the game and launcher. [Restore the original launcher](#restore-before-updating) with the old theme before extracting the new ZIP. If a trainer install leaves logs in `bin\vice-menu-input`, move that leftover folder to a backup location. Then follow [Install](#install). Use the trainer install command if you previously used the trainer.

**Upgrading LARP itself?** Close the game and launcher. Install stock 4.7.2 in a new folder. Copy data, cache, game-dir.txt, options.ini, launcher.ini, bindings.ini and controls.ini from your old installation if present. Keep the old folder as a backup. 4.7.1 shaders can be reused. For an in-place upgrade restore the previous theme before updating LARP.

## Install

1. Finish any shader build and close the launcher.
2. [Download Vice-City-UI-1.4.2.zip](https://github.com/bizzlebug/larp-vice-city-ui/releases/download/v1.4.2/Vice-City-UI-1.4.2.zip). Extract the entire `vice-city` folder next to `launcher.cmd`. Keep that folder there for the artwork.
3. Open PowerShell in the folder containing `launcher.cmd` and run

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\vice-city\theme.ps1
```

Open `launcher.cmd` as usual. The installer saves the original as `bin\launcher2.ps1.vice-original`.

## Restore before updating

Close the launcher and run this from the same directory.

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\vice-city\theme.ps1 -Restore
```

After a successful restore you can remove the vice-city folder. The restore guard stops if the launcher changed since installation. For a newer release use the launcher from its own release archive.

## Build the companion

The release ZIP includes the executable. For a source build, use the Windows build prerequisites from [LARP AMD](https://github.com/iceboerg00/larp-amd) with Rust, MSVC and the Windows SDK. Start in an empty build folder in PowerShell. Use the exact source tag below for the standard runtime.

~~~powershell
git clone --branch vice-ui-1.4.2-standard --depth 1 https://github.com/bizzlebug/larp-amd.git
Set-Location larp-amd
$env:LARP_VERSION = 'amd-4.7.2-vice-1.4.2'
$env:LARP_RELEASE_VERSION = $env:LARP_VERSION
$env:CARGO_PROFILE_RELEASE_LTO = 'off'
$env:CARGO_PROFILE_RELEASE_DEBUG = '0'
$env:RUSTFLAGS = "--remap-path-prefix=$env:USERPROFILE=/build"
cargo test --release --locked -p larp-hle --lib modules::gameinput::
cargo build --release --locked -p larp
Copy-Item target/release/larp.exe tools/vice-city/larp-vice.exe
~~~

Use the **vice-city** scripts from this UI repository at v1.4.2. Copy the normal larp-vice.exe built above into that folder.

For the optional trainer, repeat the Rust build in a separate checkout at [vice-ui-1.4.2-trainer](https://github.com/bizzlebug/larp-amd/tree/vice-ui-1.4.2-trainer), naming the output **larp-trainer-menu.exe** in vice-city. Build [ViceHook and ViceMenu](https://github.com/bizzlebug/vicehook/tree/42c932e1a348b3160be97f69099fa740a7ac1b30) with MSVC and CMake in Release mode. Put ViceHook.dll and ViceMenu.asi in vice-city/vice-menu-input beside the included notices. Copy vice-city next to launcher.cmd and follow Install.

To check a packaged build on Windows, run `python tests/test_release.py <zip> <stock-folder>` from the UI repository. This checks both launcher modes in temporary folders without starting the game.

## Credits

Based on the [LARP AMD launcher](https://github.com/iceboerg00/larp-amd). Theme code under GPLv3. Sunset generated with OpenAI. GTA VI logo and trademarks belong to their respective owners. Unofficial fan project.
