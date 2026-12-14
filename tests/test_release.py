"""Windows smoke test for a trusted release ZIP and a stock AMD 4.7.3 folder.

Run: python tests/test_release.py <zip> <stock-folder>
The game and packaged binaries are never run. Each mode gets a fresh temp folder.
"""

import argparse
import hashlib
import json
import os
from pathlib import Path
import shutil
import subprocess
from tempfile import TemporaryDirectory
from zipfile import ZipFile


def check(condition, message):
    if not condition:
        raise AssertionError(message)


def powershell(root, script, *args):
    env = os.environ.copy()
    # Windows PowerShell must load its own built-ins when called from PowerShell 7.
    env.pop("PSMODULEPATH", None)
    env["LARP_VEHICLE_LAYOUT"] = "2"  # Stale shell settings must not override the UI.
    result = subprocess.run(
        ["powershell.exe", "-NoProfile", "-NonInteractive", "-ExecutionPolicy",
         "Bypass", "-STA", "-File", str(script), *args],
        cwd=root, env=env,
        capture_output=True, timeout=60,
    )
    if result.returncode:
        raise RuntimeError(f"{script.name} failed\n{result.stderr.decode(errors='replace')}")
    return result.stdout.decode(errors="replace").strip()


def snapshot(folder):
    return {f.relative_to(folder): hashlib.sha256(f.read_bytes()).digest()
            for f in folder.rglob("*") if f.is_file()}


def check_shader_routes(root, probe):
    """Verify the 1.5.7 shadow layer and optional ray guard against stock."""
    assets = root / "vice-city"
    original = root / "bin/shader-replace"
    stock = snapshot(original)
    shadows = {Path(h + ".compute.dxil") for h in (
        "002e93a6cc2aa355", "0e64f14fae060d04", "191ecaed66eea3b1",
        "96ccb14ef981fd85", "b8f3f7979d6bbc50", "dbdbf36298727135",
        "eae3498e6553afa8",
    )}
    rays = {Path(h + ".compute.dxil") for h in (
        "3592426e3e9142d8", "6d7fe7745ab9c6d8", "b58eb3ca6ee46427",
    )}
    check(len(stock) == 156 and shadows - stock.keys() == {Path("eae3498e6553afa8.compute.dxil")},
          "Expected stock AMD 4.7.3 shader files")
    expected = stock.copy()
    for folder, changed, state in (("shadow-fixes", shadows, "off"), ("ray-guard", rays, "on")):
        payload = snapshot(assets / folder)
        check(set(payload) == changed | {Path("manifest.json")}, f"Unexpected {folder} assets")
        for name in changed:
            check(payload[name] != stock.get(name), f"Unchanged shader {name}")
            expected[name] = payload[name]
        (root / "launcher.ini").write_text(f"x\nexp_ray_guard={state}\n", encoding="ascii")
        for mode in [(), ("-PrepareShaders",), ("-BenchRuns", "1")]:
            result = json.loads(powershell(root, probe, *mode).splitlines()[-1])
            overlay = Path(result["shaders"]).resolve(strict=True)
            check(root.resolve() in overlay.parents and overlay != original, "Missing local shader overlay")
            check(snapshot(overlay) == expected, f"Wrong {folder} overlay or changed sidecar for {mode}")
    check(snapshot(original) == stock, "Launcher changed the stock shader files")
    print("PASS 157-file shadow and ray guard overlays for play, shader preparation and benchmarks", flush=True)


def check_routes(root, trainer):
    # Keep the installed launch script intact. Run only its option processing and
    # runtime selection in a copy alongside it. Stop before logging or any launch.
    bin_dir = root / "bin"
    script = bin_dir / ("trainer-launch.ps1" if trainer else "vice-launch.ps1")
    prefix, marker, _ = script.read_text("utf-8-sig").partition("$logs = Join-Path $here 'logs'")
    check(marker and "start-process" not in prefix.lower(), f"Check launch boundary in {script.name}")
    probe = bin_dir / "check-route.ps1"
    probe.write_text(prefix + """
[ordered]@{
    runtime = Split-Path -Leaf $runtime
    shaders = $env:LARP_SHADER_REPLACE
    pointer = $env:LARP_MENU_POINTER
    native = $env:LARP_NATIVE_SETTINGS
    speaker = $env:LARP_DS_SPEAKER
    radio = $env:LARP_DS_POLICE_RADIO
    gain = $env:LARP_DS_SPEAKER_GAIN_DB
    layout = $env:LARP_VEHICLE_LAYOUT
    speed = $env:LARP_SPEED_VIGNETTE
    aim = $env:LARP_AIM_VIGNETTE
} | ConvertTo-Json -Compress
""", encoding="utf-8-sig")

    def route(layout=None, speed=None, aim=None):
        runtime = "larp-vice.exe"
        if trainer:
            runtime = "larp-trainer-menu.exe"
        expected = dict(runtime=runtime, pointer="0", native="0", speaker="0", radio="0", gain="0", layout=layout, speed=speed, aim=aim)
        actual = json.loads(powershell(root, probe).splitlines()[-1])
        actual.pop("shaders")
        check(actual == expected, f"{script.name} expected {expected}, got {actual}")

    ui = bin_dir / ("trainer-ui.ps1" if trainer else "launcher2.ps1")

    def save(settings):
        result = powershell(root, ui, "-NoStart", "-Shot", "unused.png", "-TestSet", settings)
        check("saved; changed now: 0" in result, f"{ui.name} did not save {settings}")

    route()
    save("launcher:vehicle_layout=pattern2;controls:keyboard_driving=1;controls:vehicle_action=Shift")
    route(layout="2")
    keys = (root / "controls.ini").read_text("utf-8-sig").lower().splitlines()
    for line in ["keyboard_driving = 1", "vehicle_action = shift", "headlights = m", "jump = j",
                 "horn = mouse3", "crouch = c", "flight_mouse = on"]:
        check(keys.count(line) == 1, f"Missing or duplicate binding: {line}")

    save("launcher:vehicle_layout=default")
    route()
    state = root / "launcher.ini"
    for layout, speed, aim in [("default", "off", "on"), ("default", "on", "off"),
                               ("pattern2", "off", "off")]:
        state.write_text(f"x\nvehicle_layout = {layout}\nspeed_vignette = {speed}\n"
                         f"aim_vignette = {aim}\n", encoding="ascii")
        route("2" if layout == "pattern2" else None,
              "0" if speed == "off" else None, "0" if aim == "off" else None)
    for setting in ("exp_window_cull_order=on", "exp_indirect_draw_budget=on", "exp_frame_pacing=on", "exp_mvfg=3"):
        state.write_text("x\n" + setting + "\n", encoding="ascii")
        runtime = json.loads(powershell(root, probe).splitlines()[-1])["runtime"]
        check(runtime == ("larp-trainer-menu.exe" if trainer else "larp-vice.exe"), f"Wrong runtime for {setting}")
    for pointer, native in [(True, False), (False, True), (True, True)]:
        state.write_text("x\nexp_menu_pointer = {}\nexp_native_settings = {}\n".format(
            "on" if pointer else "off", "on" if native else "off"), encoding="ascii")
        for mode in [(), ("-PrepareShaders",), ("-BenchRuns", "1")]:
            result = json.loads(powershell(root, probe, *mode).splitlines()[-1])
            expected = "larp-trainer-menu.exe" if trainer and not mode else "larp-vice.exe"
            check(result["runtime"] == expected, f"Unexpected runtime for {mode}")
            check((result["pointer"], result["native"]) == (str(int(pointer)), str(int(native))),
                  f"Unexpected menu switches for {mode}")
    for enabled, radio, gain in [("on", "on", "0"), ("on", "off", "6"), ("off", "on", "-12"), ("on", "on", "12")]:
        state.write_text(f"x\nexp_ds_speaker = {enabled}\nexp_ds_police_radio = {radio}\n"
                         f"exp_ds_speaker_db = {gain}\n", encoding="ascii")
        for mode in [(), ("-PrepareShaders",), ("-BenchRuns", "1")]:
            result = json.loads(powershell(root, probe, *mode).splitlines()[-1])
            expected = "larp-trainer-menu.exe" if trainer and not mode else "larp-vice.exe"
            check(result["runtime"] == expected, f"Wrong speaker runtime for {mode}")
            check(result["speaker"] == str(int(enabled == "on")), "Wrong speaker setting")
            check(result["radio"] == str(int(enabled == radio == "on")), "Radio ignored speaker state")
            check(result["gain"] == gain, "Wrong speaker gain")
    if "shadow-fixes.ps1" in prefix:
        check_shader_routes(root, probe)
    probe.unlink()


def exercise(package, stock, root, trainer):
    bin_dir = root / "bin"
    bin_dir.mkdir()
    for name in ("launcher2.ps1", "launcher-options.json", "logo.png"):
        shutil.copyfile(stock / "bin" / name, bin_dir / name)
    shutil.copytree(stock / "bin/shader-replace", bin_dir / "shader-replace")
    (bin_dir / "larp.exe").touch()
    (root / "game_scarlett_master.exe").touch()
    (root / "game-dir.txt").write_text(str(root), encoding="utf-8-sig")
    (root / "options.ini").write_text("xess_fg = off\n", encoding="ascii")
    controls = root / "controls.ini"
    controls.write_text("profile = custom\nkeyboard_driving = 0\nheadlights = M\njump = J\n"
                        "horn = Mouse3\ncrouch = C\nflight_mouse = on\n", encoding="ascii")
    (bin_dir / ".test-install").touch()
    probe = bin_dir / "save_ui.ps1"
    shutil.copyfile(Path(__file__).with_name("save_ui.ps1"), probe)
    initial = snapshot(bin_dir)
    original_keys = controls.read_bytes()
    with ZipFile(package) as archive:
        archive.extractall(root)
    theme = root / "vice-city" / "theme.ps1"
    powershell(root, theme, "-ShortcutDirectory", str(root), *(["-Trainer"] if trainer else []))
    check(controls.read_bytes() == original_keys, "Install changed existing bindings")
    for name in ("larp-trainer-menu.exe", "trainer-launch.ps1", "trainer-ui.ps1", "vice-menu-input"):
        check((bin_dir / name).exists() == trainer, f"Unexpected install state for {name}")
    check((root / "LARP Vice City M3.lnk").exists(), "Missing M3 shortcut")
    check((root / "LARP Vice City M3 Trainer.lnk").exists() == trainer, "Unexpected trainer shortcut state")
    check_routes(root, trainer)
    saved = controls.read_bytes()
    for folder in ("saves", "storage"):
        path = root / "data" / "7952987A" / folder
        path.mkdir(parents=True, exist_ok=True)
        (path / "fixture").write_bytes(b"synthetic data")
    ui = "trainer-ui.ps1" if trainer else "launcher2.ps1"
    result = powershell(root, probe, "-Launcher", ui)
    check("PASS" in result, result)
    print(result.splitlines()[-1], flush=True)
    archives = snapshot(root / "save-archives")
    powershell(root, theme, "-Restore", "-ShortcutDirectory", str(root))
    check(not list(root.glob("LARP Vice City M3*.lnk")), "Shortcut left behind")
    check(archives == snapshot(root / "save-archives"), "Restore changed archives")
    check(snapshot(bin_dir) == initial, "Restore did not put the stock files back")
    check(controls.read_bytes() == saved, "Restore changed saved bindings")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("zip", type=Path)
    parser.add_argument("stock", type=Path)
    args = parser.parse_args()
    with ZipFile(args.zip) as archive:
        has_trainer = "vice-city/Trainer.cmd" in archive.namelist()
        if not has_trainer:
            check(not any(any(word in path.lower() for word in ("trainer", "vicehook", "vice-menu-input"))
                          for path in archive.namelist()), "Unexpected plugin or trainer in standard ZIP")
    for trainer in ((False, True) if has_trainer else (False,)):
        with TemporaryDirectory(prefix="Vice City test ") as temp:
            exercise(args.zip, args.stock, Path(temp), trainer)
        print(f"PASS {'trainer' if trainer else 'standard'} install, UI saves, runtime routes, restore")
