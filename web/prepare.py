"""Stage a web export while keeping the native project untouched."""
import pathlib,shutil,sys,re
src,dst=map(pathlib.Path,sys.argv[1:])
def omit(path,files):
    p=pathlib.Path(path).relative_to(src)
    return [f for f in files if f in ('.godot','.git','Tests','addons') or
            (p.as_posix()=='Audio/Music' and f.lower().endswith(('.wav','.wav.import'))) or
            (p.as_posix()=='Textures' and f.lower().endswith('.ogv'))]
shutil.copytree(src,dst,ignore=omit)
p=dst/'project.godot'
s=p.read_text().replace('renderer/rendering_method="mobile"','renderer/rendering_method="gl_compatibility"\nrenderer/rendering_method.web="gl_compatibility"')
s=s.replace('window/size/mode=3','window/size/mode=0').replace('config/name="Survivors Clone"','config/name="Metal Survivors Web Preview"')
s=re.sub(r'(?m)^enabled=PackedStringArray\(.*?\)$','enabled=PackedStringArray()',s)
p.write_text(s)
# Preserve byte-loaded WebP artwork even when Godot imports regular textures.
for pattern in ('World/remaster_*.webp','Finale/cinema*.webp'):
    for image in dst.glob(pattern):
        image.rename(image.with_suffix('.rawart'))
        image.with_suffix('.webp.import').unlink(missing_ok=True)
for p in dst.glob('World/*.webp.hq'):
    p.rename(p.with_suffix('').with_suffix('.rawart.hq'))
for p in dst.rglob('*.gd'):
    s=p.read_text()
    t=re.sub(r'((?:World/remaster_|Finale/cinema)[^\n]{0,80}?)\.webp',r'\1.rawart',s)
    if s!=t:p.write_text(t)
# Skip stale editor-only LFS placeholders, with no LFS network access.
for p in dst.rglob('*'):
    if p.is_file() and p.stat().st_size<200 and p.read_bytes().startswith(b'version https://git-lfs.github.com/spec/'):
        raise SystemExit('Missing asset: '+str(p.relative_to(dst)))
for p in dst.rglob('*.import'):
    if not p.with_suffix('').exists():p.unlink()
shutil.copyfile(pathlib.Path(__file__).with_name('preset.cfg'),dst/'export_presets.cfg')
# Web only. Preserve pixel dimensions, alpha, raw floors, small icons and audio.
for f in dst.rglob('*.import'):
    image=f.with_suffix('')
    if image.suffix.lower() not in ('.png','.jpg','.jpeg','.webp') or image.stat().st_size<130000:continue
    s=f.read_text()
    if 'importer="texture"' not in s:continue
    s=re.sub(r'(?m)^compress/mode=.*$', 'compress/mode=1',s)
    s=re.sub(r'(?m)^compress/lossy_quality=.*$', 'compress/lossy_quality=0.82',s)
    f.write_text(s)
# Use the existing synchronous loader on the non-threaded web target.
p=dst/'World/loading_screen.gd'
s=p.read_text()
s=s[:s.index('func _start_level_loading()')]+'''func _start_level_loading() -> void:
    set_process(false)
    _fallback_direct_load.call_deferred()

'''+s[s.index('func _on_loading_timeout()'):]
p.write_text(s)
for file,anchor,mark in [('World/menu.gd','    if music_player:\n        music_player.play()', 'TITLE'),('Career/garage.gd','    show_page(first)','GARAGE')]:
    p=dst/file
    s=p.read_text()
    if mark=='TITLE':
        i=s.index('func _on_intro_ready():')+len('func _on_intro_ready():')
        s=s[:i]+'\n    print("WEB_CHECK TITLE")'+s[i:]
    else:s=s.replace(anchor,anchor+'\n    print("WEB_CHECK GARAGE")',1)
    p.write_text(s)
p=dst/'Player/Attack/galdr_chant.gd'
p.write_text(p.read_text().replace('if not path or not FileAccess.file_exists(path):','if not path or not ResourceLoader.exists(path):'))

# The public playtest uses the optimized release engine. Only enable the
# existing practice controls in the staged web copy, never unrelated debug keys.
for name in ('Ascension/combat','Guitars/vault','Guitars/rig','Career/pass','Career/all_access','Career/profile','Scripts/global',
             'World/menu','Scripts/debug_gold','Player/GUI/debug_menu',
             'Player/GUI/run_editor','Player/player'):
    p=dst/(name+'.gd')
    lines=p.read_text().splitlines(keepends=True)
    for i,line in enumerate(lines):
        # Only the direct editor path. Preserve Sandbox, spent and recipe checks.
        if name=='Ascension/combat' and 'career.slot!="Sandbox" or id<0 or id>=19' not in line: continue
        if name=='Guitars/rig' and 'data.slot=="Sandbox"' not in line: continue
        if name=='Player/player' and not any(key in line+''.join(lines[i+1:i+2])
                for key in ('is_instance_valid(editor_layer)','cases.opened or hp <= 0','run_editor.remember')):
            continue
        lines[i]=line.replace('OS.is_debug_build()', '(OS.is_debug_build() or OS.has_feature("web"))')
    p.write_text(''.join(lines))

def insert_mark(name,anchor,extra):
    p=dst/(name+'.gd')
    src=p.read_text()
    if src.count(anchor)!=1: raise ValueError((name,anchor))
    p.write_text(src.replace(anchor,anchor+'\n'+extra))
insert_mark('Career/pass','    until_ms=now+4000','''    if wallet.career.slot==wallet.regular_slot:print("WEB_CHECK CAREER")
    elif wallet.triple_rack and wallet.career.slot=="Sandbox":
        print("WEB_CHECK ACCESS" if wallet.career.root==Access.ROOT else "WEB_CHECK SANDBOX")''')
insert_mark('Player/GUI/editor_launcher','    add_child(button)','    print("WEB_CHECK MOUNT")')
insert_mark('Player/GUI/debug_menu','    switch(kind)\n    refresh_clock()', '    if visible:print("WEB_CHECK EDITOR")')
insert_mark('Player/GUI/debug_menu','    player.editor_button.show()\n    Input.mouse_mode = old_mouse\n    get_tree().paused = false','    print("WEB_CHECK RESUME")')

insert_mark('Guitars/rack','    opened=true\n    get_tree().paused=true','    if rig.slots==3 and rig.owned.size()==29:print("WEB_CHECK RACK")')
insert_mark('Guitars/rack','        preview=false\n        get_tree().paused=false','        if rig.equipped.size()==3:print("WEB_CHECK EQUIPPED")')

# Confirm successful grants in both combat state and the visible weapon bar.
insert_mark('Player/GUI/debug_menu','    status.text="Pick directly. No chest or passive required. Each result uses one weapon slot."', '''    print("WEB_CHECK TAB_"+kind.to_upper())''')
insert_mark('Player/GUI/debug_menu','    scroll.set_deferred("scroll_vertical",y)\n    status.text=msg','''    if id<26 and msg.begins_with("Equipped") and id in player.ascensions.active:
        for slot in player.collectedWeapons.get_children():
            if slot.tooltip_text==Editor.BOOK.title(id) and slot.texture_node.texture==player.ascensions.sprites[id]:
                print("WEB_CHECK GRANT_",id)
                break
    else:
        print("WEB_CHECK RESULT ",msg)''')
