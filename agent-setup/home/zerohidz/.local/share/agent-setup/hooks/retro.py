#!/usr/bin/env python3
"""Local lifecycle adapter. Persist hashes only; never transcript or file contents."""
import hashlib
import json
import os
import re
from pathlib import Path
import subprocess
import sys
import tempfile

def git(cwd, *args):
    p = subprocess.run(['git', '-C', cwd, *args], capture_output=True, timeout=15)
    return p.stdout if p.returncode == 0 else b''

def snapshot(cwd):
    root = git(cwd, 'rev-parse', '--show-toplevel').decode().strip()
    if not root:
        return None
    digest = hashlib.sha256()
    for args in [('rev-parse', 'HEAD'), ('diff', '--binary', 'HEAD'), ('status', '--porcelain=v1')]:
        digest.update(git(root, *args))
    # Hash only new file bytes; git itself excludes ignored secrets/runtime output.
    for name in git(root, 'ls-files', '--others', '--exclude-standard', '-z').split(b'\0'):
        if name:
            path = Path(root) / os.fsdecode(name)
            if path.is_file() and not path.is_symlink():
                digest.update(name)
                stat = path.stat()
                if stat.st_size <= 1024 * 1024:
                    digest.update(hashlib.sha256(path.read_bytes()).digest())
                else:
                    digest.update(str((stat.st_size, stat.st_mtime_ns)).encode())
    return root, digest.hexdigest()

def main():
    data = json.load(sys.stdin)
    sid = data.get('session_id')
    if not sid:
        return {}
    namespace = data.get('harness', 'codex')
    ident = hashlib.sha256((namespace + ':' + sid).encode()).hexdigest()
    folder = Path(tempfile.gettempdir()) / ('agent-setup-' + str(os.getuid()))
    folder.mkdir(mode=0o700, exist_ok=True)
    path = folder / (ident + '.json')
    state = json.loads(path.read_text()) if path.exists() else {'repos': {}, 'changed': False, 'done': False}
    event = data.get('hook_event_name')
    if event == 'Stop':
        if state['done'] or not state['changed'] or data.get('stop_hook_active'):
            return {}
        state['done'] = True
        path.write_text(json.dumps(state))
        path.chmod(0o600)
        return {'decision': 'block', 'reason': 'Bu oturumda kod değişti. `retro` skill\'ini çalıştır: olay analizi VE sistem analizi. Kayda değer ders yoksa kısa kes. Kullanıcıya yalnız 1–3 satır sonuç ver. Bu tetikleyici oturum başına bir kez çalışır.'}
    tool = data.get('tool_input') or {}
    if isinstance(tool, str):
        tool = {'command': tool}
    if not isinstance(tool, dict):
        tool = {}
    cwd = tool.get('workdir') or tool.get('cwd') or data.get('cwd') or os.getcwd()
    candidates = [cwd]
    # Parent workspaces (e.g. dev/) contain independent repositories. Shell
    # scripts can mutate a child without carrying its cwd in the tool payload.
    if not git(cwd, 'rev-parse', '--show-toplevel'):
        parent = Path(cwd)
        if parent.is_dir():
            candidates.extend(str(p) for p in parent.iterdir() if p.is_dir() and (p/'.git').exists())
    patch = tool.get('command') or tool.get('patch') or tool.get('input') or ''
    if isinstance(patch, str):
        for name in re.findall(r'^\*\*\* (?:Update|Add|Delete) File: (.+)$', patch, re.M):
            target = Path(name)
            if not target.is_absolute():
                target = Path(cwd) / target
            parent = target.parent
            while not parent.exists() and parent != parent.parent:
                parent = parent.parent
            candidates.append(str(parent))
    for candidate in set(candidates):
        snap = snapshot(candidate)
        if not snap:
            continue
        repo, digest = snap
        if repo not in state['repos']:
            state['repos'][repo] = digest
        elif event == 'PostToolUse' and state['repos'][repo] != digest:
            state['changed'] = True
    path.write_text(json.dumps(state))
    path.chmod(0o600)
    return {}

if __name__ == '__main__':
    try:
        print(json.dumps(main(), ensure_ascii=False))
    except (OSError, ValueError, TypeError, subprocess.SubprocessError):
        print('{}')
