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
