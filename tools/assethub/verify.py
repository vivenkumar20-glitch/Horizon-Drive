"""Verify every distributed third-party source asset against its reviewed record."""
from pathlib import Path
import hashlib
import json

root = Path(__file__).resolve().parents[2]
catalog = root / 'assets/manifests'
licenses = json.loads((catalog / 'licenses.json').read_text())
approved = json.loads((catalog / 'approved.json').read_text())
seen = set()
for asset in approved:
    if asset['license'] not in licenses or not asset['author'] or not asset['source'].startswith('https://'):
        raise ValueError(f"Incomplete provenance for {asset['id']}")
    for file in asset['files']:
        path = (root / file['path']).resolve()
        path.relative_to(root / 'game/assets')
        if path in seen or hashlib.sha256(path.read_bytes()).hexdigest() != file['sha256']:
            raise ValueError(f"Duplicate or modified asset {path.name}")
        seen.add(path)
bundled = {p for p in (root / 'game/assets').rglob('*') if p.is_file() and p.name != '.gitkeep' and p.suffix != '.import'}
if seen != bundled:
    raise ValueError(f'Asset coverage differs by {seen ^ bundled}')
print(f'Checked {len(approved)} assets, {len(seen)} source files')
