"""Windows smoke test for the optional AMD 4.7.4 launcher.

Run from the checkout with Python 3 and Windows PowerShell 5.1:
    python tests/test_release.py <stock-folder> <compiled-larp.exe>

Only temporary copies are modified. No game files or GPU are required.
"""

import argparse
import hashlib
import json
import os
from pathlib import Path
import shutil
import subprocess
from tempfile import TemporaryDirectory


SOURCE = Path(__file__).resolve().parents[1] / "vice-city"


def check(condition, message):
    if not condition:
        raise AssertionError(message)


def powershell(root, script, *args, reject=False):
    env = os.environ.copy()
    # Let Windows PowerShell load its own built-ins when invoked from PowerShell 7.
    env.pop("PSMODULEPATH", None)
    env["LARP_VEHICLE_LAYOUT"] = "2"  # Exercise stale-environment cleanup.
    env.update(LARP_DS_SPEAKER="1", LARP_DS_POLICE_RADIO="1", LARP_DS_SPEAKER_GAIN_DB="6")
    env.update(LARP_EXP_WINDOW_CULL_ORDER="1", LARP_EXP_INDIRECT_DRAW_BUDGET="1",
               LARP_EXP_FRAME_PACING="1", LARP_EXP_MVFG="4", LARP_PIPELINE_WAIT_MS="17")
    result = subprocess.run(
        ["powershell.exe", "-NoProfile", "-NonInteractive", "-ExecutionPolicy",
         "Bypass", "-STA", "-File", str(script), *args],
        cwd=root, env=env, capture_output=True, timeout=60,
    )
    if reject:
        check(result.returncode != 0, f"{script.name} accepted invalid input")
    elif result.returncode:
        raise RuntimeError(f"{script.name} failed\n{result.stderr.decode(errors='replace')}")
    return result.stdout.decode(errors="replace").strip()


def snapshot(folder):
    return {f.relative_to(folder): hashlib.sha256(f.read_bytes()).digest()
            for f in folder.rglob("*") if f.is_file()}


def check_guard(root, path, *args):
    # Even a single extra newline should invalidate the stored hash.
    original = path.read_bytes()
    path.write_bytes(original + b"\r\n")
    before = snapshot(root)
    powershell(root, root / "vice-city/theme.ps1", *args, reject=True)
    check(snapshot(root) == before, f"Guard modified files after a change to {path.name}")
    path.write_bytes(original)


def check_routes(root):
    # Run the installed script's real configuration and selection logic, ending
    # before it creates logs or starts a process. Neither executable is run.
    binary = root / "bin"
    script = binary / "vice-launch.ps1"
    prefix, boundary, _ = script.read_text("utf-8-sig").partition("$logs = Join-Path $here 'logs'")
    check(boundary and "start-process" not in prefix.lower(), "Review launch boundary in vice-launch.ps1")
    probe = binary / "route.ps1"
    probe.write_text(prefix + """
[ordered]@{
    runtime = Split-Path -Leaf $runtime
    m3 = "$env:LARP_X3D_PIPELINES,$env:LARP_SEND_AS_PREPARED,$env:LARP_SEND_AS_PREPARED_PARTS,$env:LARP_SEND_AS_PREPARED_MIN_WEIGHT,$env:LARP_RECORD_SPREAD,$env:LARP_THIN_THREADS,$env:LARP_THIN_PRIORITY,$env:LARP_RECORD_PRIORITY,$env:LARP_PIPELINE_WORKERS"
    layout = $env:LARP_VEHICLE_LAYOUT
    speed = $env:LARP_SPEED_VIGNETTE
    aim = $env:LARP_AIM_VIGNETTE
    hdr = $env:LARP_HDR
    white = $env:LARP_HDR_PAPER_WHITE
    threads = $env:LARP_PRELOAD_THREADS
    windows = $env:LARP_EXP_WINDOW_CULL_ORDER
    indirect = $env:LARP_EXP_INDIRECT_DRAW_BUDGET
    pacing = $env:LARP_EXP_FRAME_PACING
    mvfg = $env:LARP_EXP_MVFG
    wait = $env:LARP_PIPELINE_WAIT_MS
    speaker = $env:LARP_DS_SPEAKER
    police = $env:LARP_DS_POLICE_RADIO
    speaker_db = $env:LARP_DS_SPEAKER_GAIN_DB
} | ConvertTo-Json -Compress
""", encoding="utf-8-sig")

    def route(layout=None, speed=None, aim=None, hdr=None, white=None, threads="max",
              *, m3="1,1,3,256,1,8,normal,off,8", windows=None, indirect=None, pacing=None, mvfg=None, wait=None,
              speaker="0", police="0", speaker_db="0"):
        runtime = "larp-vice.exe"
        expected = dict(runtime=runtime, m3=m3, layout=layout, speed=speed, aim=aim, hdr=hdr,
                        white=white, threads=threads, windows=windows, indirect=indirect,
                        pacing=pacing, mvfg=mvfg, wait=wait,
                        speaker=speaker, police=police, speaker_db=speaker_db)
        actual = json.loads(powershell(root, probe).splitlines()[-1])
        for key in ("windows", "indirect", "pacing", "mvfg"):
            if actual[key] == "0":
                actual[key] = None
        check(actual == expected, f"Expected {expected}, got {actual}")

    def save(settings):
        # -Shot prevents the launcher from hiding the caller's console.
        result = powershell(root, binary / "launcher2.ps1", "-NoStart", "-Shot", "unused.png",
                            "-TestSet", settings)
        check("saved; changed now: 0" in result, f"Failed to save {settings}")

    # Toggle one experiment at a time through the WPF settings editor. A fresh
    # process reads the saved choices, independent of the inherited shell.
    options = root / "options.ini"
    controls = root / "controls.ini"
    game = root / "data/7952987A/settings.ini"
    originals = {path: path.read_bytes() for path in (game, options, controls)}
    route(windows="1", indirect="1")
    save("launcher:exp_indirect_draw_budget=off;launcher:exp_window_cull_order=off;launcher:exp_balanced=off")
    route(m3=",,,,,,,on,")
    save("launcher:exp_balanced=on")
    save("launcher:exp_ds_speaker=on")
    route(speaker="1")
    save("launcher:exp_ds_police_radio=on;launcher:exp_ds_speaker_db=12")
    route(speaker="1", police="1", speaker_db="12")
    save("launcher:exp_ds_speaker=off")
    route(speaker_db="12")
    save("launcher:exp_ds_police_radio=off;launcher:exp_ds_speaker_db=0")
    state = root / "launcher.ini"
    previous = state.read_bytes()
    state.write_text("x\nadvanced = DS_SPEAKER=1;LARP_DS_POLICE_RADIO=1;DS_SPEAKER_GAIN_DB=6\n",
                     encoding="ascii")
    route(windows="1", indirect="1")
    state.write_bytes(previous)
    save("launcher:exp_window_cull_order=on")
    route(windows="1")
    save("launcher:exp_window_cull_order=off;launcher:exp_indirect_draw_budget=on")
    route(indirect="1", wait=None)
    check(options.read_bytes() == originals[options], "Temporary wait budget changed options.ini")
    options.write_bytes(originals[options].replace(b"pipeline_wait = full", b"pipeline_wait = 4"))
    route(indirect="1", wait="4")
    options.write_bytes(originals[options])
    save("launcher:exp_indirect_draw_budget=off;launcher:exp_frame_pacing=on")
    route(pacing="1")
    for multiplier in ("2", "3", "4"):
        save(f"launcher:exp_frame_pacing=off;launcher:exp_mvfg={multiplier}")
        route(mvfg=multiplier)
        check(game.read_bytes() == originals[game], "MVFG changed the saved frame generator")
    save("launcher:exp_window_cull_order=on;launcher:exp_indirect_draw_budget=on;launcher:exp_frame_pacing=on")
    route(windows="1", indirect="1", pacing="1", mvfg="4", wait=None)
    save("launcher:exp_window_cull_order=off;launcher:exp_indirect_draw_budget=off;"
         "launcher:exp_frame_pacing=off;launcher:exp_mvfg=off")
    route()
    for path, content in originals.items():
        check(path.read_bytes() == content, f"Experimental switches rewrote {path.name}")

    save("launcher:vehicle_layout=pattern2;controls:keyboard_driving=1;controls:vehicle_action=Shift")
    route(layout="2")
    saved = controls.read_bytes()
    keys = saved.decode("utf-8-sig").lower().splitlines()
    for line in ["keyboard_driving = 1", "vehicle_action = shift", "headlights = m", "jump = j",
                 "horn = mouse3", "crouch = c", "flight_mouse = on"]:
        check(keys.count(line) == 1, f"Missing or duplicate binding: {line}")

    save("launcher:vehicle_layout=default;launcher:hdr=on;launcher:hdr_paper_white=200;options:compile_threads=4")
    route(hdr="1", white="200", threads="4")
    save("launcher:hdr=off;launcher:speed_vignette=off")
    route(speed="0", threads="4")
    save("launcher:speed_vignette=on;launcher:aim_vignette=off;options:compile_threads=2")
    route(aim="0", threads="2")
    save("launcher:vehicle_layout=pattern2;launcher:hdr=on;launcher:speed_vignette=off")
    route(layout="2", speed="0", aim="0", hdr="1", white="200", threads="2")
    check(controls.read_bytes() == saved, "Changing launcher options rewrote controls.ini")
    # With a sparse custom profile H and G are explicit edits, even though
    # those are the defaults for Classic. Leave any unrelated bindings intact.
    controls.write_text("profile = custom\nkeyboard_driving = 1\njump = J\n", encoding="ascii")
    save("controls:headlights=H;controls:horn=G")
    keys = controls.read_text("utf-8-sig").lower().splitlines()
    for line in ["headlights = h", "horn = g", "jump = j"]:
        check(keys.count(line) == 1, f"Sparse custom profile dropped {line}")
    for key, invalid in (("vehicle_layout", "invalid"), ("exp_window_cull_order", "invalid"),
                         ("exp_ds_speaker", "true"), ("exp_ds_police_radio", "2"), ("exp_ds_speaker_db", "18"),
                         ("exp_indirect_draw_budget", "invalid"), ("exp_frame_pacing", "invalid"),
                         ("exp_mvfg", "1"), ("exp_mvfg", "5")):
        (root / "launcher.ini").write_text(f"x\n{key} = {invalid}\n", encoding="ascii")
        powershell(root, probe, reject=True)
    probe.unlink()


def exercise(stock, companion, root):
    binary = root / "bin"
    binary.mkdir()
    for name in ("launcher2.ps1", "launcher-options.json", "logo.png"):
        shutil.copyfile(stock / "bin" / name, binary / name)
    (binary / "larp.exe").touch()
    (root / "game_scarlett_master.exe").touch()
    (root / "game-dir.txt").write_text(str(root), encoding="utf-8-sig")
    (root / "options.ini").write_text("xess_fg = off\npipeline_wait = full\n", encoding="ascii")
    game = root / "data/7952987A/settings.ini"
    game.parent.mkdir(parents=True)
    game.write_text("[picture]\nframe_generator = fsr\nframe_generation = 2x\nresolution = 1920x1080\n",
                    encoding="ascii")
    controls = root / "controls.ini"
    controls.write_text("profile = custom\nkeyboard_driving = 0\nheadlights = M\njump = J\n"
                        "horn = Mouse3\ncrouch = C\nflight_mouse = on\n", encoding="ascii")
    initial = snapshot(binary)
    original_keys = controls.read_bytes()
    package = root / "vice-city"
    package.mkdir()
    for name in ("theme.ps1", "launcher2.ps1", "vice-launch.ps1", "save-manager.ps1",
                 "save-manager-ui.ps1", "vice-logo.png", "vice-sunset.png", "vice-city.ico"):
        shutil.copyfile(SOURCE / name, package / name)
    shutil.copytree(stock / "bin/shader-replace", binary / "shader-replace")
    initial = snapshot(binary)
    assets = companion.parent
    for folder in ("n8","shadow-fixes"):
        shutil.copytree(assets / folder, package / folder)
    shutil.copyfile(SOURCE / "shadow-fixes.ps1", package / "shadow-fixes.ps1")
    shutil.copyfile(companion, package / "larp-vice.exe")
    theme = package / "theme.ps1"
    check_guard(root, binary / "launcher-options.json")
    check_guard(root, binary / "launcher2.ps1")
    powershell(root, theme, "-ShortcutDirectory", str(root))
    link = root / "LARP Vice City N8.lnk"
    check(link.is_file(), "Missing N8 shortcut")
    check(controls.read_bytes() == original_keys, "Installation changed existing bindings")
    check((binary / "larp-vice.exe").read_bytes() == companion.read_bytes(), "Wrong companion")
    check_routes(root)
    saved = controls.read_bytes()
    check_guard(root, binary / "launcher2.ps1", "-Restore")
    powershell(root, theme, "-Restore", "-ShortcutDirectory", str(root))
    check(not link.exists(), "Shortcut remained after restore")
    check(snapshot(binary) == initial, "Restore did not put the stock files back")
    check(controls.read_bytes() == saved, "Restore changed saved bindings")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("stock", type=Path)
    parser.add_argument("companion", type=Path)
    args = parser.parse_args()
    with TemporaryDirectory(prefix="Vice City test ") as temp:
        exercise(args.stock, args.companion, Path(temp))
    print("PASS install and restore guards, saved controls, independent and combined experiments, "
          "pipeline budgets, runtime selection and stock restore")
