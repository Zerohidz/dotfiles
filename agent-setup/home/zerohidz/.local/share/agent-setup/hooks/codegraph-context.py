#!/usr/bin/env python3
import json, sys, subprocess
from pathlib import Path
try:
    data=json.load(sys.stdin)
    cwd=Path(data.get('cwd','.') ).resolve()
    indexed=next((p for p in [cwd,*cwd.parents] if (p/'.codegraph').is_dir()),None)
    if indexed is None: print('{}');sys.exit(0)
    p=subprocess.run([str(Path.home()/'.local/share/agent-setup/bin/codegraph'),'prompt-hook'],input=json.dumps(data),capture_output=True,text=True,cwd=indexed,timeout=10)
    if p.returncode==0 and p.stdout.strip():
        print(json.dumps({'hookSpecificOutput':{'hookEventName':'UserPromptSubmit','additionalContext':p.stdout}},ensure_ascii=False))
    else: print('{}')
except (OSError, ValueError, subprocess.SubprocessError):print('{}')
