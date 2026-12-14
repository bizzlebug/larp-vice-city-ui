from pathlib import Path
import tempfile,shutil,sys,zipfile

from test_release import powershell as ps,snapshot
package,stock,out=map(lambda x:Path(x).resolve(),sys.argv[1:])
with tempfile.TemporaryDirectory(prefix='Trainer Switch ') as tmp:
 root=Path(tmp)
 desk=root/'Desktop'
 desk.mkdir()
 with zipfile.ZipFile(package) as z:z.extractall(desk)
 b=root/'bin'
 b.mkdir()
 for name in ['launcher-options.json','launcher2.ps1','logo.png']:
  shutil.copyfile((stock/'bin')/name,b/name)
 for f in ('bin/larp.exe','launcher.cmd','game_scarlett_master.exe','bin/.test-install'):(root/f).touch()
 (root/'game-dir.txt').write_text(str(root),'utf-8-sig')
 (root/'options.ini').write_text('xess_fg = off\n','ascii')
 (root/'controls.ini').write_text('profile = custom\nheadlights = M\n','ascii')
 stock=snapshot(b)
 print(ps(root,desk/'vice-city/setup.ps1','-InstallRoot',str(root),'-ShortcutDirectory',str(desk)))
 assert len(list(desk.glob('*.lnk')))==1
 app=b/'launcher2.ps1'
 ps(root,app,'-Shot',str(out/'Trainer-Off.png'))
 ui=app.read_text('utf-8-sig').replace('$p = Mono (Game-Dir)', r"$p = Mono 'C:\Games\Americas'")
 ui=ui.replace('    Start-Process powershell -ArgumentList $a -WorkingDirectory $Root -WindowStyle Hidden -PassThru','    $script:argsSeen = $a').replace('    [void](Start-Launch $more $backTo)\n    $win.Close()','    [void](Start-Launch $more $backTo)')
 assert '$script:argsSeen' in ui and 'Start-Process powershell -ArgumentList $a -WorkingDirectory $Root -WindowStyle Hidden -PassThru' not in ui
 ui=ui.replace('        $root = $win.Content',r'''
        $sw=@($ui.Content.Children|Where-Object {$_.Child -and $_.Child.Children -and $_.Child.Children[1].Tag -eq 'story-mode'})[0].Child.Children[1]
        if (!$sw -or $sw.IsChecked) { throw 'toggle not available or started on' }
        Start-Game
        if (!$script:argsSeen -or $script:argsSeen -match 'StoryTrainer') {throw 'off mode'}
        foreach ($on in $true,$false,$true) {
            $sw.IsChecked=$on
            $sw.RaiseEvent([Windows.RoutedEventArgs]::new([Windows.Controls.Primitives.ButtonBase]::ClickEvent))
            Start-Game
            if (($script:argsSeen -match 'StoryTrainer') -ne $on) { throw "bad launch $script:argsSeen" }
            if (($ui.Play.Content -eq 'Play with trainer') -ne $on) { throw 'header mode' }
        }
        Start-Game @('-BenchRuns','2') 'Benchmark'
        if ($script:argsSeen -match 'StoryTrainer' -or $script:argsSeen -notmatch 'BenchRuns') { throw 'benchmark mode' }
        $win.UpdateLayout()
        $root = $win.Content''')
 probe=b/'preview.ps1'
 probe.write_text(ui,'utf-8-sig')
 ps(root,probe,'-Shot',str(out/'TrainerToggle156.png'))
 probe.unlink()
 launch=(b/'vice-launch.ps1').read_text('utf-8-sig')
 prefix,mark,_=launch.partition("$logs = Join-Path $here 'logs'")
 assert mark and 'Start-Process' not in prefix
 probe=b/'probe.ps1'
 probe.write_text(prefix+"Split-Path -Leaf $runtime\n",'utf-8-sig')
 for args in [[],['-StoryTrainer'],['-StoryTrainer','-PrepareShaders'],['-StoryTrainer','-BenchRuns','2']]:
  got=ps(root,probe,*args).splitlines()[-1]
  assert got==('larp-trainer-menu.exe' if len(args)==1 else 'larp-vice.exe'),got
  print(args,got)
 probe.unlink()
 ps(root,root/'vice-city/theme.ps1','-Restore','-ShortcutDirectory',str(desk))
 assert not list(desk.glob('*.lnk')) and snapshot(b)==stock
 print('PASS restore')
