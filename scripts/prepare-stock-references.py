"""Stage pinned read-only public API/STV inputs, not a SageTV Core checkout."""
import hashlib
import json
import os
import subprocess
import sys
from pathlib import Path
import urllib.request

ROOT=Path(__file__).resolve().parents[1]


def main():
    pin=json.loads((ROOT/'config/stock-test-reference.json').read_text())
    reference=ROOT/'../../workspace/opensagetv-vibe-build-env/tmp/deps/stock-reference'
    # Container mount name is stable; native host location stays in .deps.
    if Path('/workspace/stock-reference').is_dir():reference=Path('/workspace/stock-reference')
    stock=ROOT.parent.parent/'workspace/sagetvopen-sagetv-server-java11-gpu/output/stock/server'
    stock_repo=ROOT.parent.parent / 'projects/sagetvopen-sagetv-server-java11-gpu'
    if Path('/workspace/container/AGENTS.md').is_file():stock_repo=Path('/workspace/container')
    for name,digest in pin['files'].items():
        path=reference/name
        for parent in (path,*path.parents):
            if parent.is_symlink() or getattr(parent,'is_junction',lambda:False)():
                raise ValueError('Reference traverses link: '+str(parent))
            if parent==reference:break
        if path.exists():
            data=path.read_bytes()
        elif name.startswith('stvs/'):
            # Use the independently byte-verified official release's STV.
            official=stock/'STVs'/Path(name).relative_to('stvs')
            if not official.is_file():
                subprocess.run([sys.executable,str(stock_repo/'scripts/stage-stock-core.py')],check=True)
            data=official.read_bytes()
        else:
            url=f"https://raw.githubusercontent.com/google/sagetv/{pin['commit']}/{name}"
            with urllib.request.urlopen(url,timeout=20) as response:data=response.read(4*1024*1024)
        if hashlib.sha256(data).hexdigest()!=digest:
            raise ValueError('Pinned stock reference mismatch; preserve and inspect: '+str(path))
        if not path.exists():
            path.parent.mkdir(parents=True,exist_ok=True)
            with path.open('xb') as target:target.write(data)
    print('PASS: pinned upstream API and official stock STV references; no Core build')


if __name__=='__main__':main()
