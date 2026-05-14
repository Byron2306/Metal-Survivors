import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
WORLD = ROOT / 'World'

print('Scanning', WORLD)

files = sorted(WORLD.glob('*.tscn'))
changed_files = []
for f in files:
    text = f.read_text(encoding='utf-8')
    orig = text

    # 1) Normalize ext_resource id="N" -> id=N (only numeric ids)
    text = re.sub(r'(\[ext_resource[^\]]*?id)=\"(\d+)\"', r"\1=\2", text)
    text = re.sub(r"(\[ext_resource[^\]]*?id)=\'(\d+)\'", r"\1=\2", text)

    # 2) Normalize ExtResource("N") -> ExtResource(N)
    text = re.sub(r'ExtResource\(\"(\d+)\"\)', r'ExtResource(\1)', text)
    text = re.sub(r"ExtResource\(\'(\d+)\'\)", r"ExtResource(\1)", text)

    # 3) Normalize SubResource("N") -> SubResource(N)
    text = re.sub(r'SubResource\(\"(\d+)\"\)', r'SubResource(\1)', text)
    text = re.sub(r"SubResource\(\'(\d+)\'\)", r"SubResource(\1)", text)

    # 4) Renumber sub_resource blocks of type="Resource" sequentially
    # Find headers like: [sub_resource type="Resource" id="Resource_xxx"]
    pattern = re.compile(r'(\[sub_resource\s+type="Resource"[^\]]*?id=)(\"[^\"\']+\"|\'[^\"\']+\')\]', re.M)
    subs = list(pattern.finditer(text))
    if subs:
        # We'll replace in order with numeric ids starting at 1
        new_text = ''
        last_end = 0
        counter = 1
        for m in subs:
            new_text += text[last_end:m.start()]
            prefix = m.group(1)
            # replace with id=<counter>]
            new_text += f"{prefix}{counter}]"
            last_end = m.end()
            counter += 1
        new_text += text[last_end:]
        text = new_text

    if text != orig:
        f.write_text(text, encoding='utf-8')
        changed_files.append(f.relative_to(ROOT))
        print('Updated', f)

print('\nDone. Files updated:', len(changed_files))
for p in changed_files:
    print('-', p)
