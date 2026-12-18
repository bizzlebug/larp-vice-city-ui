# Vice City UI 1.6.2

**Already on 1.6.1 or 1.6.0 Preview 2?** Open the launcher, click **Update to 1.6.2**, confirm and reopen using your usual shortcut. You do not need to download the ZIP manually. Preview 2 was the last planned manual launcher update for compatible installations.

[Download 1.6.2 for existing standard installations](https://github.com/bizzlebug/larp-vice-city-ui/releases/download/v1.6.2/Vice-City-UI-1.6.2-Launcher-Only.zip) · [Checksums and release assets](https://github.com/bizzlebug/larp-vice-city-ui/releases/tag/v1.6.2) · [OtterRR test results](https://github.com/bizzlebug/larp-vice-city-ui/blob/v1.6.2/benchmarks/1.6.0-preview.1.md)

Existing compatible installs can select **Update to 1.6.2**, confirm and reopen the launcher. Close the game first.

Under **Experimental → Story mode and rendering**, enable **OtterRR** and **Allow mods with OtterRR** to use the normal mod loader. Save and relaunch. The new switch defaults to off. It overrides NO_MODS for OtterRR sessions and allows all installed DLL and ASI mods to load. Use only trusted mods. Keep the launcher trainer, Spotify and Leonida off. Keep OtterRR.asi in bin only.

Our local test recorded 1,440 of 1,440 OtterRR dispatches with ViceHook active. Individual DLC mods remain untested. If you see issues, disable the new switch and compare.

This launcher update requires an existing OtterRR-compatible runtime for that feature. It includes no runtime or game files. Custom runtimes may require a manual script update.

## Story mode and rendering

Trainer and OtterRR start off in a standard install. Find them under **Experimental → Story mode and rendering**. Save, close the game and start again. Choose one at a time and switch off Spotify and Leonida first. Benchmarks and shader preparation skip both. The existing map still uses Leonida 1.18.

- **Story trainer · Insert** loads ViceHook 0.3.2 and our modified ViceMenu for offline story mode. Back up your saves before using it. Press Insert in game. The trainer is bundled in the manual ZIP. The in-app upgrade downloads the same verified trainer archive on first enabled Play. The launcher checks for conflicting plugins, stages two files for the session and removes its own copies after exit. Turn the switch off for normal play. The map uses a different ViceHook version. Existing third-party mods are not removed.
- **OtterRR · local bridge only** is experimental. **Standard 1.5.8 runtimes do not support it.** The switch checks for the local D3D12 bridge and an existing supported nvngx_dlssd.dll before downloading [OtterRR 2.0.1](https://github.com/TheAutomatic/OtterRR/releases/tag/v2.0.1). On a compatible build select FSR upscaling. The bridge replaces the upscaling pass and can keep FSR frame generation. Look for increasing OtterRR recorded counts in logs/play.log. If unsupported, leave it off. [Developer integration notes](https://github.com/bizzlebug/larp-vice-city-ui/tree/v1.6.2/experimental/otterrr). Apply the launcher update to a standard copy before adding a compatible local runtime. A modified runtime may need manual updates.

Our local comparison measured 44.27 rendered FPS with FSR 4 and 41.05 with OtterRR. Image quality improvements remain unconfirmed. We recommend FSR for normal play. The trainer archive is unchanged from 1.6.1.

## Manual update and rollback

1. Close the game and launcher. Back up saves and settings. The Launcher-Only ZIP keeps the filename required by the updater and includes a separate inactive trainer archive. No LARP runtime, game files, model weights or OtterRR binaries are distributed.
2. Check SHA256SUMS.txt, extract the ZIP separately and run **Update.cmd**. Select the folder containing launcher.cmd, bin and vice-city. Supported bases are unmodified standard Vice City UI 1.5.8, 1.5.9 1.6.0 Preview 1 or 2, and 1.6.1. Older users can go directly to 1.6.2. Do not use the GitHub source archives or the legacy Install.cmd.
3. For a manual rollback, disable both switches and other plugins, save and close everything. Keep vice-city-ui-before-162 and run the matching Rollback.cmd. For an in-app rollback, restore the bin and vice-city folders from the vice-ui-backup folder created by the launcher. Settings, downloads and saves are retained.

## Automatic launcher checks

The launcher checks bizzlebug/larp-vice-city-ui in the background on startup. It asks before downloading, verifies the GitHub SHA-256 and backs up the scripts. Right-click **Check for updates** to include previews. Put no-update.txt in the installation root to disable checks. This covers compatible launcher scripts only. It does not automatically replace runtimes or update installed mods.

## Credits

Thanks to Ethan Aldrich and contributors for [ViceHook](https://github.com/ACDevkit/vicehook), the NativeDB contributors and MinHook. The trainer archive includes licence and attribution files. ViceMenu includes local modifications for the vehicle spawner, wallet and controls. Thanks to TheAutomatic for OtterRR and Matheus Ferreira for OpenRR.
## Experimental → Low latency → Frame generation latency

Save and restart after changing profiles. Keep upscaling enabled and MVFG off.

- **Anti-Lag 2 + saved FSR** respects your selected frame generation version. Default still uses 3.1 on the AMD proxy path. Check this setting before launching if you previously used the 1.5.9 AMD profile.
- **Anti-Lag 2 + FSR 4 (experimental)** requests 4.0 explicitly. Earlier builds have had device removal reports with this combination. Try 3.1 or revert if unstable.
- **Anti-Lag 2 + FSR 3.1** keeps the previous behaviour. **FSR saved version (control)** disables Anti-Lag 2 for comparison.
- **XeLL + XeSS** uses Intel 2× frame generation and may download its SDK. **Use saved settings** removes the override.

For HUD ghosting, try setting **HUD in frame generation** to **left out**. After exiting, check Experimental for the last session's FG version, Anti-Lag 2 status and latest HUD capture counts when available. Missing captures and motion artefacts remain possible. Our local RX 9070 XT run looked clean at speed, but the car motion fix did not match FSR 4.0.2. The public update retains your existing runtime and its logging limitations.

## Feedback

Please include your GPU, driver, selected profile, reported FG version and what happened. For ghosting, mention the HUD element, camera movement and location. Review any logs for personal information before sharing.
## Optional integrations

Both are off by default. Enabling either allows third-party code to download and run on Play. Review the linked projects before enabling. Benchmark runs skip these integrations.

- [Spotify Radio](https://github.com/c4k3ss/GTA-VI-Spotify-Radio/releases/tag/v0.3.3-rc.1) needs Spotify Desktop with a track queued. In a car hold Left Arrow and use the mouse to choose the station.
- [Leonida Map Tracker 1.18](https://github.com/dimouch-design/Leonida-Map-Tracker/releases/tag/v1.18) uses ViceHook without the trainer. Open the pause map, press N for the menu or O for the overlay.




![Earlier launcher preview from 1.5.7](Play157.png)

[Previous feature notes and credits](https://github.com/bizzlebug/larp-vice-city-ui/blob/v1.5.8/README.md)
