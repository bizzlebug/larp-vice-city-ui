# Vice City UI 1.6.0 Preview 2

**Experimental Windows launcher update for existing standard 1.5.8, 1.5.9 or 1.6.0 Preview 1 installs.** This is an early test release. [1.5.9 remains stable](https://github.com/bizzlebug/larp-vice-city-ui/releases/tag/v1.5.9).

[Download launcher ZIP](https://github.com/bizzlebug/larp-vice-city-ui/releases/download/v1.6.0-preview.2/Vice-City-UI-1.6.0-preview.2-Launcher-Only.zip) · [Checksums and release notes](https://github.com/bizzlebug/larp-vice-city-ui/releases/tag/v1.6.0-preview.2) · [Route 1 results](https://github.com/bizzlebug/larp-vice-city-ui/blob/v1.6.0-preview.1/benchmarks/1.6.0-preview.1.md)

## Last planned manual launcher update

Install this once. Future compatible launcher updates are checked automatically on startup from bizzlebug/larp-vice-city-ui. Click the update button and confirm to download, verify the GitHub SHA-256, back up your scripts and install. Reopen using your usual shortcut. Right-click **Check for updates** to include previews. Stable releases are checked by default. Offline play still works. A no-update.txt file in the install root disables checks.

Only the two launcher scripts change through this channel. Runtime upgrades, plugin updates and incompatible builds may still need separate installation. For a later in-app rollback, close the launcher and copy the bin and vice-city folders from the relevant vice-ui-backup folder back over the installation.

## Update and rollback

1. Close the game and launcher. Back up settings and saves. Use the launcher ZIP above. It requires the unmodified standard 1.5.8 executable and original 1.5.8, 1.5.9 or 1.6.0 Preview 1 launcher scripts. It cannot install the runtime or update a trainer.
2. Check the ZIP against SHA256SUMS.txt. If Windows blocks the scripts, review them before using Properties → Unblock on the trusted ZIP. Extract into a separate folder.
3. Run **Update.cmd** and select the installation containing launcher.cmd, bin and vice-city. If the hash checks fail, leave that installation unchanged.
4. Use your normal shortcut. Keep this extracted ZIP folder and the backup folder vice-city-ui-before-160-preview2. To revert, select Use saved settings, disable optional plugins, save and close the launcher, then run **Rollback.cmd** from this preview. This restores the previous scripts and guard file. Settings and downloads remain in place.

## Experimental → Low latency → Frame generation latency

Save and restart after changing profiles. Keep upscaling enabled and MVFG off.

- **Anti-Lag 2 + saved FSR** respects your selected frame generation version. Default still uses 3.1 on the AMD proxy path. Check this setting before launching if you previously used the 1.5.9 AMD profile.
- **Anti-Lag 2 + FSR 4 (experimental)** requests 4.0 explicitly. Earlier builds have had device removal reports with this combination. Try 3.1 or revert if unstable.
- **Anti-Lag 2 + FSR 3.1** keeps the previous behaviour. **FSR saved version (control)** disables Anti-Lag 2 for comparison.
- **XeLL + XeSS** uses Intel 2× frame generation and may download its SDK. **Use saved settings** removes the override.

For HUD ghosting, try setting **HUD in frame generation** to **left out**. After exiting, check Experimental for the last session's FG version, Anti-Lag 2 status and latest HUD capture counts when available. Missing captures and motion artefacts remain possible. Our local RX 9070 XT run looked clean at speed, but the car motion fix did not match FSR 4.0.2. The public update retains your existing runtime and its logging limitations.

## OtterRR is a separate source experiment

The launcher ZIP does **not** enable OtterRR. [Integration code and build notes](https://github.com/bizzlebug/larp-vice-city-ui/tree/v1.6.0-preview.2/experimental/otterrr) are for developers with a compatible source checkout. No runtime, game files, trainer, external plugins or model weights are bundled. FSR remains our recommendation.

## Feedback

Please include your GPU, driver, selected profile, reported FG version and what happened. For ghosting, mention the HUD element, camera movement and location. Review any logs for personal information before sharing.
## Optional integrations

Both are off by default. Enabling either allows third-party code to download and run on Play. Review the linked projects before enabling. Benchmark runs skip these integrations.

- [Spotify Radio](https://github.com/c4k3ss/GTA-VI-Spotify-Radio/releases/tag/v0.3.3-rc.1) needs Spotify Desktop with a track queued. In a car hold Left Arrow and use the mouse to choose the station.
- [Leonida Map Tracker 1.18](https://github.com/dimouch-design/Leonida-Map-Tracker/releases/tag/v1.18) uses ViceHook without the trainer. Open the pause map, press N for the menu or O for the overlay.



![Earlier launcher preview from 1.5.7](Play157.png)

[Previous feature notes and credits](https://github.com/bizzlebug/larp-vice-city-ui/blob/v1.5.8/README.md)
