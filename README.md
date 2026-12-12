# Vice City UI and key presets for LARP AMD 4.7.1

![Play page with the sunset skyline, GTA VI logo and pink Play button](https://raw.githubusercontent.com/bizzlebug/larp-vice-city-ui/v1.3.0/preview.png)

An unofficial Windows launcher theme with a Miami skyline, purple backgrounds and pink accents. Requires the [original AMD 4.7.1 Windows release](https://github.com/iceboerg00/larp-amd/releases/tag/amd-4.7.1). The installer checks the original launcher SHA-256 before applying changes.

## Experimental display and camera settings

![Display with HDR10 output](https://raw.githubusercontent.com/bizzlebug/larp-vice-city-ui/v1.3.0/Display471.png)

**Display → HDR10 output** defaults to Off. Enable Windows HDR on your gaming display first. This passes LARP_HDR=1 to the existing renderer. An SDR display can still give SDR output.

![Graphics camera settings](https://raw.githubusercontent.com/bizzlebug/larp-vice-city-ui/v1.3.0/Graphics471.png)

**Graphics → Camera effects** has separate **Speed vignette** and **Aim vignette** switches. Both default to On. Leave the regular vignette setting unchanged when comparing. Turning either switch off selects the included experimental larp-vice.exe for play and shader preparation. This can rebuild shaders and affect exposure as well as edge shading. The runtime checks the game build and original instructions before changing memory. Game files and the original larp.exe stay intact. Turn both back on to use the stock runtime.

Clear conflicting Advanced switches or manual overrides, save, then restart the game through the launcher. All eight settings combinations passed launcher tests. Visual results in gameplay still need confirmation.

## Keyboard and mouse controls

![Controls page with GTA V PC and LARP Classic presets](https://raw.githubusercontent.com/bizzlebug/larp-vice-city-ui/v1.3.0/controls.png)

Open **Controls** and select **GTA V PC** or **LARP Classic**. Click a binding and press the new key or mouse button. Use **+** for alternatives where supported, **Delete** to clear a slot and **Discard** to cancel unsaved changes. Search by action or key name, such as `NUM8`. Select **Save** and restart the game.

The GTA V-inspired preset covers 44 entries including menus, puzzles and flight. Use Shift to sprint, Space to jump or handbrake, F to enter vehicles, E for D-pad Right interactions or the horn, and H for headlights. With Num Lock on, use Num 8/5 for pitch and Num 4/6 for roll.

LARP shares some actions across controller buttons. R sends the contextual X action and cannot guarantee a dedicated reload. Primary mouse triggers remain game-controlled. Presets enable keyboard driving. Installation alone leaves your controls untouched. Back up `controls.ini` before saving a preset if you want to recover custom mappings later. Restoring the launcher keeps saved controls.

## Upgrading from an earlier theme

Finish shader preparation and close the launcher and game. Run the restore command below with your old theme still in place before replacing the vice-city folder. For 1.2.0 on AMD 4.7.1, then follow Install.

## Upgrading from 4.7

For a themed 4.7 installation, restore the original 4.7 launcher before updating LARP. Update to AMD 4.7.1, then install theme 1.3.0. If you already have stock 4.7.1, go straight to Install. Keep your controls.ini. The 4.7.1 update requires a one-time shader rebuild. [Theme for 4.7](https://github.com/bizzlebug/larp-vice-city-ui/releases/tag/v1.1.0).

## Install

1. Finish any shader build and close the launcher.
2. [Download the theme ZIP](https://github.com/bizzlebug/larp-vice-city-ui/releases/download/v1.3.0/Vice-City-UI-1.3.0.zip). Extract the entire `vice-city` folder next to `launcher.cmd`. Keep that folder there for the artwork.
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
$env:LARP_VERSION = 'amd-4.7.1-vice'
$env:LARP_RELEASE_VERSION = $env:LARP_VERSION
$env:CARGO_PROFILE_RELEASE_LTO = 'off'
$env:CARGO_PROFILE_RELEASE_DEBUG = '0'
$env:RUSTFLAGS = "--remap-path-prefix=$env:USERPROFILE=/build"
cargo build --release --locked -p larp
Copy-Item target/release/larp.exe tools/vice-city/larp-vice.exe
~~~

Copy tools/vice-city next to launcher.cmd and follow Install. The companion is built from AMD 4.7.1 with changes in apps/larp/src/hooks.rs and run.rs.

## Credits

Based on the [LARP AMD launcher](https://github.com/iceboerg00/larp-amd). Theme code under GPLv3. Sunset generated with OpenAI. GTA VI logo and trademarks belong to their respective owners. Unofficial fan project.
