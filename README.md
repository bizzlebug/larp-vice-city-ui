# Vice City UI 1.5.9

**Launcher-only update for existing standard Vice City UI 1.5.8 installs on LARP AMD 4.7.4.** This cannot install the runtime or upgrade a stock LARP folder. No executable, game files, shaders, trainer or plugin binaries are bundled.

[Download the update](https://github.com/bizzlebug/larp-vice-city-ui/releases/download/v1.5.9/Vice-City-UI-1.5.9-Launcher-Only.zip) · [Release and checksums](https://github.com/bizzlebug/larp-vice-city-ui/releases/tag/v1.5.9) · [Route 1 findings](https://github.com/bizzlebug/larp-vice-city-ui/blob/v1.5.9/benchmarks/1.5.9.md)

## Update and rollback

1. Close the game and launcher. Back up your settings and saves. Use the launcher-only ZIP above. Skip the automatic GitHub source archives and older Install.cmd.
2. Verify the SHA-256 against SHA256SUMS.txt. If Windows blocks the scripts, review them before using Properties → Unblock on the trusted ZIP. Extract into a separate folder.
3. Run **Update.cmd** and select the existing folder containing launcher.cmd, bin and vice-city. The updater checks the standard runtime and both copies of the original scripts. If it refuses a modified install, leave it unchanged.
4. Use your usual shortcut. Keep the extracted update and vice-city-ui-backup-1.5.8. To revert, select **Use saved settings**, disable optional plugins, save, close the launcher and run **Rollback.cmd** from this same update. Rollback restores the launcher scripts and guard file only. It leaves settings and downloads in place.

## Frame generation

Under **Experimental → Low latency → Frame generation latency**, choose one profile, save and restart the game. Keep upscaling enabled and MVFG off.

- **Anti-Lag 2 + FSR 3.1** uses AMD's proxy swap chain with 2× frame generation.
- **FSR 3.1 only (control)** tests that same path without Anti-Lag 2.
- **XeLL + XeSS** uses Intel 2× frame generation and may download the Intel SDK on first use. The 1.5.8 runtime reports XeSS frames but lacks the extra XeLL diagnostics used in our local test.
- **Use saved settings** removes the override.

These are experimental latency options. We verified activation locally but did not measure input-to-display latency. XeSS had a visible hitch in our run.

## Optional integrations

Both are off by default. Enabling either allows third-party code to download and run on Play. Review the linked projects before enabling. Benchmark runs skip these integrations.

- [Spotify Radio](https://github.com/c4k3ss/GTA-VI-Spotify-Radio/releases/tag/v0.3.3-rc.1) needs Spotify Desktop with a track queued. In a car hold Left Arrow and use the mouse to choose the station.
- [Leonida Map Tracker 1.18](https://github.com/dimouch-design/Leonida-Map-Tracker/releases/tag/v1.18) uses ViceHook without the trainer. Open the pause map, press N for the menu or O for the overlay.

## Earlier launcher preview

![Launcher preview from 1.5.7](Play157.png)

[Previous feature notes and credits](https://github.com/bizzlebug/larp-vice-city-ui/blob/v1.5.8/README.md)
