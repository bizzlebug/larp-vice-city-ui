# Vice City UI and key presets for LARP AMD 4.7.2

**[Download Vice-City-UI-1.4.1.zip](https://github.com/bizzlebug/larp-vice-city-ui/releases/download/v1.4.1/Vice-City-UI-1.4.1.zip)** · [Install](#install) · [Upgrade](#upgrading) · [Optional story trainer](#optional-story-trainer)

![Play page with the sunset skyline, GTA VI logo and pink Play button](https://raw.githubusercontent.com/bizzlebug/larp-vice-city-ui/v1.4.1/Play472.png)

An unofficial Windows launcher theme with a Miami skyline, purple backgrounds and pink accents. Requires the [original AMD 4.7.2 Windows release](https://github.com/iceboerg00/larp-amd/releases/tag/amd-4.7.2). The installer checks the original launcher and options file hashes before applying changes. No game files are included.

## New in 1.4.1

This package targets AMD 4.7.2. Both launch modes now use the official HDR10 and HDR paper white settings. The default is 150 nits. If pipeline preparation stalls near the end, search for **Shader build threads** and try 4 or 2 on your next launch. [One user reported success with 2](https://github.com/iceboerg00/larp-amd/issues/1142#issuecomment-7663266309). Existing settings are preserved. The optional trainer and vignette binaries are unchanged because the upstream runtime is unchanged.

The standard launcher adds arrow-key flight controls and a mouse flight switch. The optional story trainer adds phone key prompts, menu input capture and a [327-model vehicle spawner](vice-city/vice-menu-input/vehicle-list.md). It checks nearby traffic, remembers a model for the session, prepares keys, starts the engine on first driver entry and offers road-car boost. Tracker removal is experimental. It retries for five seconds and at first driver entry, keeping the factory appearance. Some presets may still trigger alerts.

![Mouse flight and Play with trainer](https://raw.githubusercontent.com/bizzlebug/larp-vice-city-ui/v1.4.0/Trainer140.png)

### Optional story trainer

Follow Install through extraction. For both launchers, use this command **instead of** the normal install command, from the folder containing launcher.cmd.

~~~powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\vice-city\theme.ps1 -Trainer
~~~

Open **vice-city\Trainer.cmd** for the trainer or **launcher.cmd** for ordinary play. Press **Insert** or **F4**, navigate with the arrows, select with Enter and go back with Backspace. On foot, choose **Vehicle → Vehicle spawner** in an open area. Placement checks vehicles only. The trainer loads native plugins from bin\vice-menu-input even when normal LARP mods are disabled. Keep that folder free of other plugins. Back up saves before experimenting.

## HDR and camera settings

![Display with HDR10 output](https://raw.githubusercontent.com/bizzlebug/larp-vice-city-ui/v1.4.1/Display472.png)

**Display → HDR10 output** defaults to Off. Enable Windows HDR on your gaming display first. This passes LARP_HDR=1 to the existing renderer. An SDR display can still give SDR output.

![Graphics camera settings](https://raw.githubusercontent.com/bizzlebug/larp-vice-city-ui/v1.4.0/Graphics471.png)

**Graphics → Camera effects** has separate **Speed vignette** and **Aim vignette** switches. Both default to On. Leave the regular vignette setting unchanged when comparing. Turning either switch off selects the included experimental larp-vice.exe for play and shader preparation. This can rebuild shaders and affect exposure as well as edge shading. The runtime checks the game build and original instructions before changing memory. Game files and the original larp.exe stay intact. Turn both back on to use the stock runtime.

Clear conflicting Advanced switches or manual overrides, save, then restart the game through the launcher. All eight settings combinations passed launcher tests. Visual results in gameplay still need confirmation.

## Keyboard and mouse controls

![Controls page with GTA V PC and LARP Classic presets](https://raw.githubusercontent.com/bizzlebug/larp-vice-city-ui/v1.4.0/controls.png)

Open **Controls** and select **GTA V PC** or **LARP Classic**. Click a binding and press the new key or mouse button. Use **+** for alternatives where supported, **Delete** to clear a slot and **Discard** to cancel unsaved changes. Search by action or key name, such as `NUM8`. Select **Save** and restart the game.

The GTA V-inspired preset covers menus, puzzles and flight. Use Shift to sprint, Space to jump or handbrake, F to enter vehicles, E for D-pad Right interactions or the horn, and H for headlights. Use the arrow keys or Num 8/5 and 4/6 for pitch and roll. The GTA V PC preset also enables mouse flight. Pull back to climb. Search for Mouse flight to disable it.

LARP shares some actions across controller buttons. R sends the contextual X action and cannot guarantee a dedicated reload. Primary mouse triggers remain game-controlled. Presets enable keyboard driving. Installation alone leaves your controls untouched. Back up `controls.ini` before saving a preset if you want to recover custom mappings later. Restoring the launcher keeps saved controls.

## Upgrading

Close the game and launcher. Install stock 4.7.2 in a new folder. Copy data, cache, game-dir.txt, options.ini, launcher.ini, bindings.ini and controls.ini from your old installation if present. Keep the old folder as a backup. 4.7.1 shaders can be reused. For an in-place upgrade restore the previous theme before updating LARP.

## Install

1. Finish any shader build and close the launcher.
2. [Download Vice-City-UI-1.4.1.zip](https://github.com/bizzlebug/larp-vice-city-ui/releases/download/v1.4.1/Vice-City-UI-1.4.1.zip). Extract the entire `vice-city` folder next to `launcher.cmd`. Keep that folder there for the artwork.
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

The release ZIP includes the executable. For a source build, use the Windows build prerequisites from [LARP AMD](https://github.com/iceboerg00/larp-amd) with Rust, MSVC and the Windows SDK. Start in an empty build folder in PowerShell. Use the exact source tag below. The source checkout also includes the theme scripts.

~~~powershell
git clone --branch vice-ui-1.3.0 --depth 1 https://github.com/bizzlebug/larp-amd.git
Set-Location larp-amd
$env:LARP_VERSION = 'amd-4.7.2-vice'
$env:LARP_RELEASE_VERSION = $env:LARP_VERSION
$env:CARGO_PROFILE_RELEASE_LTO = 'off'
$env:CARGO_PROFILE_RELEASE_DEBUG = '0'
$env:RUSTFLAGS = "--remap-path-prefix=$env:USERPROFILE=/build"
cargo build --release --locked -p larp
Copy-Item target/release/larp.exe tools/vice-city/larp-vice.exe
~~~

Use the **vice-city** scripts from this UI repository at v1.4.1. Copy the normal larp-vice.exe built above into that folder. The normal runtime is unchanged from 1.3.0.

For the optional trainer, repeat the Rust build in a separate checkout at [vice-ui-1.4.0](https://github.com/bizzlebug/larp-amd/tree/vice-ui-1.4.0), naming the output **larp-trainer-menu.exe** in vice-city. Build [ViceHook and ViceMenu](https://github.com/bizzlebug/vicehook/tree/42c932e1a348b3160be97f69099fa740a7ac1b30) with MSVC and CMake in Release mode. Put ViceHook.dll and ViceMenu.asi in vice-city/vice-menu-input beside the included notices. Copy vice-city next to launcher.cmd and follow Install.

## Credits

Based on the [LARP AMD launcher](https://github.com/iceboerg00/larp-amd). Theme code under GPLv3. Sunset generated with OpenAI. GTA VI logo and trademarks belong to their respective owners. Unofficial fan project.
