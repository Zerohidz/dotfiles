#!/usr/bin/env python3
"""Import Zsh settings as data; dispatch user commands in their original shell."""
import os
import json
from contextlib import redirect_stdout
import re
import subprocess
import sys
import tempfile
from pathlib import Path

SHELL_SCRIPT = r'''
zmodload zsh/parameter
bridge_rc=$1 bridge_out=$2 bridge_mode=$3 bridge_name=$4
shift 4
FISH_ZSH_BRIDGE=$bridge_mode
if [[ "$bridge_rc" == "$HOME/.zshrc" && -r "$HOME/.zprofile" ]]; then
  source "$HOME/.zprofile" >&2
fi
source "$bridge_rc" >&2
if [[ "$bridge_mode" == run ]]; then
  if (( ${+aliases[$bridge_name]} )); then
    eval "${(q)bridge_name} \"\$@\""
  elif (( ${+functions[$bridge_name]} )); then
    "$bridge_name" "$@"
  else
    print -u2 -- "Zsh command no longer exists: $bridge_name"
    false
  fi
  bridge_result=$?
else
  bridge_result=0
fi
/usr/bin/env -0 > "$bridge_out/env"
printf '%s\0' "$PWD" > "$bridge_out/cwd"
for bridge_key in ${(k)aliases}; do
  printf '%s\0' "$bridge_key"
done > "$bridge_out/aliases"
for bridge_key in ${(k)functions}; do
  if [[ "${functions_source[$bridge_key]}" == "$bridge_rc" ]]; then
    printf '%s\0' "$bridge_key"
  fi
done > "$bridge_out/functions"
exit $bridge_result
'''
# Shell-managed variables and native integrations must retain Fish semantics.
EXCLUDED = {'_', 'SHLVL', 'PWD', 'OLDPWD', 'SHELL', 'JENV_SHELL', 'JENV_LOADED',
            'JAVA_HOME', 'JDK_HOME', 'JENV_FORCEJAVAHOME', 'JENV_FORCEJDKHOME'}
PROTECTED = {'cd', 'jenv', 'nvm', 'fish_prompt', 'source', 'zsh-sync', '__zsh_run'}

def quote(value):
    return "'" + value.replace('\\', '\\\\').replace("'", "\\'") + "'"

def fields(path):
    return path.read_bytes().decode(errors='surrogateescape').split('\0')[:-1]

def main():
    mode = sys.argv[1]
    startup = mode == 'startup'
    if startup:
        mode = 'sync'
    script_path = Path(sys.argv[2])
    rc = Path(os.environ.get('FISH_ZSH_RC', str(Path.home() / '.zshrc'))).expanduser().resolve()
    name = sys.argv[3] if mode == 'run' else ''
    args = sys.argv[4:] if mode == 'run' else []
    baseline = dict(os.environ) if startup else (json.loads(sys.stdin.read()) if mode == 'sync' else None)
    with tempfile.TemporaryDirectory(prefix='fish-zsh-') as directory:
        result = subprocess.run(['/bin/zsh', '-fc', SHELL_SCRIPT, 'fish-zsh', str(rc), directory, mode, name, *args], env=baseline)
        folder = Path(directory)
        with script_path.open('w') as output, redirect_stdout(output):
            if not (folder / 'env').exists():
                print('return ' + str(result.returncode or 1))
                return
            environment = dict(item.split('=', 1) for item in fields(folder / 'env'))
            imported = []
            if mode == 'run':
                for key in os.environ.keys() - environment.keys() - EXCLUDED:
                    if re.fullmatch(r'[A-Za-z_][A-Za-z0-9_]*', key):
                        print('set -e ' + key)
            for key, value in environment.items():
                if key in EXCLUDED or not re.fullmatch(r'[A-Za-z_][A-Za-z0-9_]*', key):
                    continue
                imported.append(key)
                values = value.split(':') if key.endswith('PATH') else [value]
                if key == 'PATH':
                    values = list(dict.fromkeys(values))
                print('set -gx ' + key + ' ' + ' '.join(map(quote, values)))
            # Remove exports deleted from Zsh's configuration on a later reload.
            if mode == 'sync':
                if startup:
                    print('set -g __zsh_baseline ' + quote(json.dumps(baseline)))
                print('for previous in $__zsh_imported_exports; if not contains -- \"$previous\" ' + ' '.join(map(quote, imported)) + '; set -e \"$previous\"; end; end')
                print('set -g __zsh_imported_exports ' + ' '.join(map(quote, imported)))
                names = sorted(set(fields(folder / 'aliases') + fields(folder / 'functions')) - PROTECTED)
                names = [n for n in names if re.fullmatch(r'[A-Za-z_][A-Za-z0-9_.-]*', n) and not n.startswith('_')]
                print('for previous in $__zsh_imported_commands; functions -e -- "$previous"; end')
                for command in names:
                    print('function ' + quote(command) + '; __zsh_run ' + quote(command) + ' $argv; end')
                print('set -g __zsh_imported_commands ' + ' '.join(map(quote, names)))
            else:
                cwd = fields(folder / 'cwd')[0]
                print('builtin cd -- ' + quote(cwd))
            print('return ' + str(result.returncode if result.returncode >= 0 else 1))
if __name__ == '__main__':
    main()
