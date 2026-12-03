#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p .tools/{downloads,bin,data,config,cache,sdk/build-tools,sdk/platforms,jdk}
python3 - <<'PY'
import json,subprocess,hashlib,pathlib
for name,item in json.load(open('tools/toolchain.lock.json'))['downloads'].items():
    dest=pathlib.Path('.tools/downloads')/name
    alg='sha512' if 'sha512' in item else 'sha256'
    if not dest.exists():
        tmp=dest.with_suffix('.partial')
        subprocess.run(['curl','--fail','--location','--retry','2','--silent','--show-error',item['url'],'-o',str(tmp)],check=True)
        tmp.replace(dest)
    h=hashlib.new(alg)
    with dest.open('rb') as stream:
        for chunk in iter(lambda: stream.read(1048576), b''):
            h.update(chunk)
    if h.hexdigest()!=item[alg]:
        dest.unlink()
        raise SystemExit('Digest mismatch for '+name)
    print('Verified',name)
PY
unzip -oq .tools/downloads/editor -d .tools/bin
ln -sf Godot_v4.4.1-stable_linux.x86_64 .tools/bin/godot
target=.tools/data/godot/export_templates/4.4.1.stable
mkdir -p "$target"
unzip -joq .tools/downloads/templates templates/{android_debug.apk,android_release.apk,web_nothreads_debug.zip,web_nothreads_release.zip,version.txt} -d "$target"
tar -xf .tools/downloads/jdk -C .tools/jdk --strip-components=1
unzip -oq .tools/downloads/platform-tools_r37.0.3-linux.zip -d .tools/sdk/
unzip -oq .tools/downloads/build-tools_r34-linux.zip -d .tools/sdk/build-tools
unzip -oq .tools/downloads/platform-34-ext7_r03.zip -d .tools/sdk/platforms
ln -sfn android-14 .tools/sdk/build-tools/34.0.0
