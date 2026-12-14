"""Test the supplied AutoSetup release in a disposable Desktop, without launching the game."""
from pathlib import Path
import tempfile,sys,zipfile,shutil
from test_release import powershell,snapshot
archive,stock=map(Path,sys.argv[1:])
with tempfile.TemporaryDirectory(prefix='Vice M3 ') as tmp:
    root=Path(tmp)
    desk=root/'Desktop'
    with zipfile.ZipFile(archive) as z:
        trainer='vice-city/Trainer.cmd' in z.namelist()
        z.extractall(desk)
    package=desk/'vice-city'
    setup=package/'setup.ps1'
    (package/'unrelated.txt').write_text('ignore')
    def find():
        return powershell(desk,setup,'-DetectOnly','-SearchRoot',str(desk)).splitlines()
    def install(dest,problem=''):
        try:
            powershell(desk,setup,'-InstallRoot',str(dest),'-ShortcutDirectory',str(desk))
        except RuntimeError as err:
            if not problem or problem not in str(err):raise
        else:assert not problem
    def fixture(name):
        p=desk/name
        (p/'bin').mkdir(parents=True)
        for f in ('launcher.cmd','bin/launcher2.ps1','bin/launcher-options.json'):
            shutil.copyfile(stock/f,p/f)
        (p/'bin/larp.exe').touch()
        (p/'data').mkdir()
        (p/'data/save').write_bytes(b'save')
        return p
    assert find()==[]
    install(desk,'Select the LARP')
    game=fixture('LARP [4.7.3]')
    original=snapshot(game/'bin')
    assert find()==[str(game)],find()
    second=fixture('Second')
    assert sorted(find())==sorted([str(game),str(second)])
    (second/'bin/launcher2.ps1').write_text('modified')
    install(second,'do not match')
    assert find()==[str(game)]
    (game/'vice-city').mkdir()
    install(game,'already exists')
    (game/'vice-city').rmdir()
    (game/'bin/larp-vice.exe').write_bytes(b'protected')
    install(game,'Existing larp-vice.exe')
    assert not (game/'vice-city').exists() and (game/'bin/larp-vice.exe').read_bytes()==b'protected'
    (game/'bin/larp-vice.exe').unlink()
    # Exercise selection logic with simulated replies. Keep the actual setup file intact.
    def simulate(reply, browse):
        s=setup.read_text('utf-8-sig')
        confirm="[Windows.Forms.MessageBox]::Show($message, $title, 'YesNoCancel', 'Question')"
        assert confirm in s and '$picker.ShowDialog()' in s
        s=s.replace(confirm,reply).replace('$picker.ShowDialog()',browse)
        probe=package/'test-dialog.ps1'
        probe.write_text(s,'utf-8-sig')
        return powershell(desk,probe,'-Interactive','-SearchRoot',str(desk),'-ShortcutDirectory',str(desk))
    assert 'cancelled' in simulate("'Cancel'","'Cancel'")
    assert 'cancelled' in simulate("'No'","'Cancel'")
    assert snapshot(game/'bin')==original and not (game/'vice-city').exists()
    shutil.copyfile(stock/'bin/launcher2.ps1',second/'bin/launcher2.ps1')
    assert 'cancelled' in simulate("'Cancel'","'Cancel'")
    (second/'bin/launcher2.ps1').write_text('modified')
    simulate("'Yes'","'Cancel'")
    assert not (game/'vice-city/test-dialog.ps1').exists()
    assert not (game/'vice-city/unrelated.txt').exists()
    assert (game/'bin/larp-vice.exe').read_bytes()==(package/'larp-vice.exe').read_bytes()
    if (package/'shadow-fixes.ps1').is_file():
        assert (game/'vice-city/shadow-fixes.ps1').read_bytes()==(package/'shadow-fixes.ps1').read_bytes()
        shadows=snapshot(package/'shadow-fixes')
        assert len(shadows)==8 and Path('manifest.json') in shadows
        assert snapshot(game/'vice-city/shadow-fixes')==shadows
    assert (game/'bin/larp-trainer-menu.exe').exists()==trainer
    assert (game/'bin/vice-menu-input/ViceMenu.asi').exists()==trainer
    assert len(list(desk.glob('*.lnk')))==1+int(trainer)
    install(game,'already installed')
    assert find()==[]
    def restore():
        powershell(game,game/'vice-city/theme.ps1','-Restore','-ShortcutDirectory',str(desk))
        assert not list(desk.glob('*.lnk'))
        assert snapshot(game/'bin')==original and (game/'data/save').read_bytes()==b'save'
    restore()
    powershell(game,game/'vice-city/setup.ps1','-NoShortcut')
    assert not list(desk.glob('*.lnk'))
    restore()
    print('PASS',archive.name,flush=True)
