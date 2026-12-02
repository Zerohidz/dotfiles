#!/usr/bin/env python3
"""Import personal shell settings as data; dispatch user commands in their original shell.

The settings come from the system's default shell: Zsh (~/.zshrc) on macOS, Bash
(~/.bashrc) elsewhere. FISH_BRIDGE_SHELL=zsh|bash and FISH_BRIDGE_RC override this.
"""
import os
import json
from contextlib import redirect_stdout
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

ZSH_SCRIPT = r'''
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
# Personal functions: the rc file itself and the shared ~/.config/shell/*.sh files.
bridge_own=(${bridge_rc:A} $HOME/.config/shell/*.sh(N:A))
for bridge_key in ${(k)functions}; do
  if (( ${bridge_own[(Ie)${functions_source[$bridge_key]:A}]} )); then
    printf '%s\0' "$bridge_key"
  fi
done > "$bridge_out/functions"
exit $bridge_result
'''

# Run as `bash --norc +m -i`: .bashrc returns early in non-interactive shells, and
# +m keeps Bash from taking over the terminal's process group.
BASH_SCRIPT = r'''
bridge_rc=$1 bridge_out=$2 bridge_mode=$3 bridge_name=$4
shift 4
FISH_ZSH_BRIDGE=$bridge_mode
# Readline is not active under -c; bind/complete setup in .bashrc only warns.
source "$bridge_rc" 2> >(grep -v 'line editing not enabled' >&2)
set +o history
shopt -s expand_aliases extdebug
if [[ "$bridge_mode" == run ]]; then
  if alias -- "$bridge_name" >/dev/null 2>&1; then
    eval "$(printf '%q' "$bridge_name") \"\$@\""
  elif declare -F -- "$bridge_name" >/dev/null; then
    "$bridge_name" "$@"
  else
    printf '%s\n' "Bash command no longer exists: $bridge_name" >&2
    false
  fi
  bridge_result=$?
else
  bridge_result=0
fi
/usr/bin/env -0 > "$bridge_out/env"
printf '%s\0' "$PWD" > "$bridge_out/cwd"
compgen -a | while IFS= read -r bridge_key; do
  printf '%s\0' "$bridge_key"
done > "$bridge_out/aliases"
# name, then the file that defined it: integrations are filtered by their file.
compgen -A function | while IFS= read -r bridge_key; do
  bridge_decl=$(declare -F -- "$bridge_key")
  printf '%s\0%s\0' "$bridge_key" "${bridge_decl#* * }"
done > "$bridge_out/functions"
# The exit builtin of an interactive Bash prints "exit"; a subshell sets the status quietly.
(exit $bridge_result)
'''

# Shell-managed variables and native integrations must retain Fish semantics.
EXCLUDED = {'_', 'SHLVL', 'PWD', 'OLDPWD', 'SHELL', 'JENV_SHELL', 'JENV_LOADED',
            'JAVA_HOME', 'JDK_HOME', 'JENV_FORCEJAVAHOME', 'JENV_FORCEJDKHOME',
            'MISE_SHELL', 'STARSHIP_SHELL', 'STARSHIP_SESSION_KEY'}
EXCLUDED_PREFIXES = ('__MISE_', 'BASH_FUNC_')
PROTECTED = {'cd', 'jenv', 'nvm', 'fish_prompt', 'source', 'zsh-sync', '__zsh_run',
             'pushd', 'popd', 'command_not_found_handle'}
# Bash functions from these files are shell integrations (prompt, mise, zoxide,
# completion, key bindings), not commands: Fish has its own.
JOB_CONTROL_NOTICE = re.compile(r'bash: (cannot set terminal process group|no job control in this shell)')
BASH_INTEGRATIONS = re.compile(r'/bash-completion/|/bash_completion\.d/|/fzf/|/omarchy/default/bash/init$')


def choose_shell():
    shell = os.environ.get('FISH_BRIDGE_SHELL') or ('zsh' if sys.platform == 'darwin' else 'bash')
    if shell not in ('zsh', 'bash'):
        shell = 'bash'
    # macOS ships /bin/zsh; Linux distributions install shells under /usr/bin.
    binary = f'/bin/{shell}' if os.path.exists(f'/bin/{shell}') else shutil.which(shell)
    if binary is None:
        shell = 'bash' if shell == 'zsh' else 'zsh'
        binary = shutil.which(shell) or shell
    rc = os.environ.get('FISH_BRIDGE_RC') or os.environ.get('FISH_ZSH_RC') or str(Path.home() / f'.{shell}rc')
    return shell, binary, Path(rc).expanduser().resolve()


def quote(value):
    return "'" + value.replace('\\', '\\\\').replace("'", "\\'") + "'"


def fields(path):
    return path.read_bytes().decode(errors='surrogateescape').split('\0')[:-1]


def bridge_functions(shell, folder):
    if shell == 'zsh':
        return fields(folder / 'functions')
    pairs = fields(folder / 'functions')
    return [name for name, source in zip(pairs[::2], pairs[1::2])
            if not BASH_INTEGRATIONS.search(source) and not name.startswith('starship_')]


def main():
    mode = sys.argv[1]
    startup = mode == 'startup'
    if startup:
        mode = 'sync'
    script_path = Path(sys.argv[2])
    shell, binary, rc = choose_shell()
    name = sys.argv[3] if mode == 'run' else ''
    args = sys.argv[4:] if mode == 'run' else []
    baseline = dict(os.environ) if startup else (json.loads(sys.stdin.read()) if mode == 'sync' else None)
    with tempfile.TemporaryDirectory(prefix='fish-shell-') as directory:
        if shell == 'zsh':
            command = [binary, '-fc', ZSH_SCRIPT, 'fish-zsh']
        else:
            command = [binary, '--norc', '--noprofile', '+m', '-i', '-c', BASH_SCRIPT, 'fish-bash']
        command += [str(rc), directory, mode, name, *args]
        # Interactive Bash without a terminal on stderr announces it has no job control.
        # Interactive commands keep the terminal; elsewhere stderr is filtered.
        if mode == 'run' and (shell == 'zsh' or os.isatty(2)):
            result = subprocess.run(command, env=baseline)
        else:
            stdin = None if mode == 'run' else subprocess.DEVNULL
            # Background sync/startup must not own the terminal: an interactive Bash
            # grabs the foreground process group even with +m, and a keypress while
            # Fish is not in the foreground makes Fish exit. A new session has no tty.
            result = subprocess.run(command, env=baseline, stdin=stdin, stderr=subprocess.PIPE,
                                    start_new_session=mode != 'run')
            for line in result.stderr.decode(errors='replace').splitlines(keepends=True):
                if not JOB_CONTROL_NOTICE.match(line):
                    sys.stderr.write(line)
        folder = Path(directory)
        with script_path.open('w') as output, redirect_stdout(output):
            if not (folder / 'env').exists():
                print('return ' + str(result.returncode or 1))
                return
            environment = dict(item.split('=', 1) for item in fields(folder / 'env'))

            def skipped(key):
                return (key in EXCLUDED or key.startswith(EXCLUDED_PREFIXES)
                        or not re.fullmatch(r'[A-Za-z_][A-Za-z0-9_]*', key))
            imported = []
            if mode == 'run':
                for key in os.environ.keys() - environment.keys() - EXCLUDED:
                    if re.fullmatch(r'[A-Za-z_][A-Za-z0-9_]*', key):
                        print('set -e ' + key)
            for key, value in environment.items():
                if skipped(key):
                    continue
                imported.append(key)
                values = value.split(':') if key.endswith('PATH') else [value]
                if key == 'PATH':
                    values = list(dict.fromkeys(values))
                print('set -gx ' + key + ' ' + ' '.join(map(quote, values)))
            # Remove exports deleted from the shell's configuration on a later reload.
            if mode == 'sync':
                if startup:
                    print('set -g __zsh_baseline ' + quote(json.dumps(baseline)))
                print('for previous in $__zsh_imported_exports; if not contains -- \"$previous\" ' + ' '.join(map(quote, imported)) + '; set -e \"$previous\"; end; end')
                print('set -g __zsh_imported_exports ' + ' '.join(map(quote, imported)))
                names = sorted(set(fields(folder / 'aliases') + bridge_functions(shell, folder)) - PROTECTED)
                names = [n for n in names if re.fullmatch(r'[A-Za-z_][A-Za-z0-9_.-]*', n) and not n.startswith('_')]
                print('for previous in $__zsh_imported_commands; functions -e -- "$previous"; end')
                for command_name in names:
                    print('function ' + quote(command_name) + '; __zsh_run ' + quote(command_name) + ' $argv; end')
                print('set -g __zsh_imported_commands ' + ' '.join(map(quote, names)))
            else:
                cwd = fields(folder / 'cwd')[0]
                print('builtin cd -- ' + quote(cwd))
            print('return ' + str(result.returncode if result.returncode >= 0 else 1))


if __name__ == '__main__':
    main()
