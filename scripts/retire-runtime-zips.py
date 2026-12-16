#!/usr/bin/env python3
"""Retire superseded generated MIM ZIPs; never delete or sweep by age.

Run on the host after the unified packaging gate succeeds. The host sees the
real workspace deleteme path; the reusable DEV container intentionally does not.
"""
from __future__ import annotations

import argparse
import datetime as dt
import hashlib
import json
import os
from pathlib import Path
import re
import stat
import subprocess
import uuid
import zipfile

PROJECT = 'opensagetv-vibe-ffmpeg-mim'
PATTERN = re.compile(r'OpenSageTVVibeMIMRuntime(Linux|Windowsx64)-(\d+\.\d+\.\d+)\.zip')


def guarded(root: Path, path: Path) -> Path:
    """Validate the lexical path before resolve, including Windows junctions."""
    root = Path(os.path.abspath(root))
    path = Path(os.path.abspath(path))
    path.relative_to(root)
    for entry in (path, *path.parents):
        if entry.exists() or entry.is_symlink():
            info = entry.lstat()
            if stat.S_ISLNK(info.st_mode) or getattr(info, 'st_file_attributes', 0) & 0x400:
                raise ValueError(f'Reparse/symlink traversal refused: {entry}')
        if entry == root:
            break
    path.resolve().relative_to(root.resolve())
    return path


def sha(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open('rb') as stream:
        for chunk in iter(lambda: stream.read(1024 * 1024), b''):
            digest.update(chunk)
    return digest.hexdigest()


def version(value: str) -> tuple[int, ...]:
    if not re.fullmatch(r'\d+\.\d+\.\d+', value):
        raise ValueError(f'Unrecognized version; preserve packages: {value}')
    return tuple(map(int, value.split('.')))


def retire(workspace: Path, policy_path: Path, execute: bool = False) -> dict:
    workspace = guarded(workspace, workspace)
    if not (workspace / 'AGENTS.md').is_file() or not (workspace / 'projects').is_dir():
        raise ValueError('Expected managed workspace with AGENTS.md and projects/')
    repo = guarded(workspace, workspace / 'projects' / PROJECT)
    output = guarded(workspace, workspace / 'workspace' / PROJECT / 'output/plugin')
    policy_path = guarded(workspace, policy_path)
    policy = json.loads(policy_path.read_text(encoding='utf-8-sig'))
    if policy.get('schema') != 1 or policy.get('project') != PROJECT:
        raise ValueError('Explicit project retention policy required')
    pins = policy.get('pinnedVersions')
    if not isinstance(pins, dict) or any(not reason.strip() for reason in pins.values()):
        raise ValueError('Every active/rollback pin needs a reason')
    for item in pins:
        version(item)
    properties = guarded(workspace, repo / 'release.properties').read_text(encoding='utf-8-sig')
    found = re.findall(r'^VERSION=(.+)$', properties, re.M)
    if len(found) != 1:
        raise ValueError('One authoritative current VERSION required')
    current = found[0].strip()
    current_key = version(current)
    # Validate BOTH current packages before planning ANY retirement. No cleanup
    # follows a partial build, absent package or corrupt current artifact.
    for platform in ('Linux', 'Windowsx64'):
        package = guarded(workspace, output / f'OpenSageTVVibeMIMRuntime{platform}-{current}.zip')
        with zipfile.ZipFile(package) as archive:
            if not archive.namelist() or archive.testzip() is not None:
                raise ValueError(f'Current package failed CRC: {package}')
    tracked = subprocess.run(
        ['git', '-c', f'safe.directory={repo.as_posix()}', '-C', str(repo),
         'ls-files', '-z', '--', 'output/plugin'], check=True, capture_output=True).stdout
    tracked_paths = set(tracked.decode().split('\0'))
    packages = []
    for entry in output.iterdir():
        match = PATTERN.fullmatch(entry.name)
        if not match:
            continue  # Unknown names, sidecars and fixtures are never candidates.
        entry = guarded(workspace, entry)
        if not entry.is_file():
            raise ValueError(f'Package is not a regular file: {entry}')
        packages.append((entry, match[1], match[2]))
    older = {v for _, _, v in packages if version(v) < current_key}
    previous = max(older, key=version) if older else None
    keep = set(pins) | {current, previous}
    plan = []
    retained = []
    for source, platform, item_version in sorted(packages):
        relative = source.relative_to(workspace)
        if item_version in keep or version(item_version) >= current_key:
            retained.append(relative.as_posix())
            continue
        if source.is_relative_to(repo) and source.relative_to(repo).as_posix() in tracked_paths:
            raise ValueError(f'Tracked source must not be retired: {source}')
        target = guarded(workspace, workspace / 'workspace/_deleteme' / PROJECT / source.relative_to(output.parent.parent))
        if target.exists():
            raise FileExistsError(f'Preserve existing retired copy; inspect: {target}')
        plan.append({'source': relative.as_posix(),
                     'destination': target.relative_to(workspace).as_posix(),
                     'bytes': source.stat().st_size, 'sha256': sha(source)})
    result = {'schema': 1, 'task': 'ARTIFACT-RETIRE-001', 'executed': execute,
              'current': current, 'previous': previous, 'pins': pins,
              'retained': retained, 'moves': plan}
    if not execute or not plan:
        return result
    reports = guarded(workspace, workspace / 'workspace/shared/output/results/ARTIFACT-RETIRE-001')
    reports.mkdir(parents=True, exist_ok=True)
    cleanup = guarded(workspace, workspace / 'workspace/shared/output/CLEANUP_REPORT.md')
    lock = guarded(workspace, workspace / 'workspace/shared/output/runtime-zip-retirement.lock')
    # Exclusive lock and durable per-file journal: interrupted cleanup is not
    # silently replayed. Existing destinations are preserved for reconciliation.
    with lock.open('x', encoding='utf-8') as handle:
        handle.write(str(os.getpid()))
    try:
        stamp = dt.datetime.now(dt.timezone.utc).strftime('%Y%m%dT%H%M%SZ')
        journal = reports / f'{stamp}-{uuid.uuid4().hex}.jsonl'
        with journal.open('x', encoding='utf-8') as receipt:
            receipt.write(json.dumps({'event': 'plan', **result}) + '\n')
            receipt.flush()
            os.fsync(receipt.fileno())
            for item in plan:
                source = guarded(workspace, workspace / item['source'])
                target = guarded(workspace, workspace / item['destination'])
                target.parent.mkdir(parents=True, exist_ok=True)
                guarded(workspace, target)
                if sha(source) != item['sha256']:
                    raise ValueError(f'Package changed since preflight: {source}')
                # Exclusive same-volume hardlink + unlink is a recoverable move
                # that cannot overwrite a destination (unlike POSIX rename).
                os.link(source, target)
                if sha(target) != item['sha256']:
                    raise ValueError(f'Post-move hash mismatch; preserve both: {source}, {target}')
                source.unlink()
                receipt.write(json.dumps({'event': 'moved', **item}) + '\n')
                receipt.flush()
                os.fsync(receipt.fileno())
                with cleanup.open('a', encoding='utf-8') as log:
                    log.write(f"\n- {stamp} ARTIFACT-RETIRE-001: `{item['source']}` -> "
                              f"`{item['destination']}` ({item['bytes']} bytes; SHA256 "
                              f"`{item['sha256']}`). Recoverable; never permanently deleted.\n")
        result['receipt'] = journal.relative_to(workspace).as_posix()
        return result
    finally:
        lock.unlink()


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--workspace', type=Path, required=True)
    parser.add_argument('--policy', type=Path, default=Path(__file__).resolve().parents[1] / 'config/runtime-zip-retention.json')
    parser.add_argument('--execute', action='store_true', help='default is a read-only plan')
    args = parser.parse_args()
    print(json.dumps(retire(args.workspace, args.policy, args.execute), indent=2))


if __name__ == '__main__':
    main()
