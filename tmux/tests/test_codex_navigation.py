"""Run: python3 -m unittest discover -s tmux/tests -v"""
import os
from pathlib import Path
import pty
import select
import shutil
import subprocess
import tempfile
import time
import unittest
import uuid

ROOT = Path(__file__).resolve().parents[1]
CONFIG = ROOT / 'home/zerohidz/.config/tmux/tmux.conf'
SCRIPT = CONFIG.with_name('ctrl-n.sh')


class ProcessDetection(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.root = Path(self.temp.name)
        self.bin = self.root / 'bin'
        self.bin.mkdir()
        self.log = self.root / 'calls'
        self.env = {**os.environ, 'HOME': str(self.root),
                    'PATH': str(self.bin) + ':' + os.environ['PATH'],
                    'CALLS': str(self.log)}
        self.write('tmux', '''#!/bin/bash
printf '%s\\n' "$*" >> "$CALLS"
if [[ $1 == display-message ]]; then echo /dev/ttys999; fi
''')
        pager = self.root / '.config/tmux/dump-scrollback.sh'
        pager.parent.mkdir(parents=True)
        pager.write_text('#!/bin/bash\nprintf "pager %s\\n" "$*" >> "$CALLS"\n')
        pager.chmod(0o755)

    def tearDown(self):
        self.temp.cleanup()

    def write(self, name, text):
        path = self.bin / name
        path.write_text(text)
        path.chmod(0o755)

    def check(self, rows, last):
        self.write('ps', '#!/bin/bash\nif [[ $1 == -p ]]; then echo start-A; exit; fi\ncat <<\'ROWS\'\n' + rows + '\nROWS\n')
        self.log.unlink(missing_ok=True)
        subprocess.run(['bash', str(SCRIPT), '%42', '/dev/client-target'],
                       env=self.env, check=True)
        self.assertEqual(self.log.read_text().splitlines()[-1], last)

    def test_native_and_node_codex(self):
        for rows in ['S+ 20 20 200 /opt/bin/codex codex',
                     'S+ 20 20 200 node node /opt/codex/bin/codex.js',
                     'S+ 20 20 200 node node --require preload.js /opt/bin/codex.js --model gpt',
                     'S 20 0 200 codex codex resume --last']:
            with self.subTest(rows=rows):
                self.check(rows, 'switch-client -c /dev/client-target -T codex-nav')

    def test_false_positives(self):
        for rows in ['S+ 20 20 200 bash bash -c echo codex',
                     'S+ 20 20 200 node node other.js codex',
                     'S+ 20 20 200 node node -e codex',
                     'S+ 20 20 200 codex codex exec hello',
                     'S+ 20 20 200 codex codex -m gpt app-server',
                     'S+ 20 20 200 codex codex review --uncommitted',
                     'S+ 20 20 200 codex codex cloud',
                     'S+ 20 20 200 codex codex --help',
                     'S+ 20 20 200 codex codex --version',
                     'T 20 20 200 codex codex', 'Z 20 20 200 codex codex',
                     'S 20 99 200 codex codex', '']:
            with self.subTest(rows=rows):
                self.check(rows, 'pager %42')

    def test_all_noninteractive_subcommands_and_value_options(self):
        commands = ('exec e review app-server app-server-bridge exec-server mcp '
                    'mcp-server login logout completion debug apply a sandbox '
                    'features help cloud update doctor archive delete unarchive '
                    'agents plugin app queue migrate-rollouts remote-control').split()
        for command in commands:
            with self.subTest(command=command):
                self.check('S+ 20 20 200 codex codex --remote host --local-provider ollama ' + command,
                           'pager %42')
        self.check('S+ 20 20 200 codex codex -- exec',
                   'switch-client -c /dev/client-target -T codex-nav')

    def test_opencode(self):
        for rows in ['S+ 20 20 200 opencode opencode',
                     'S+ 20 20 200 /opt/homebrew/bin/opencode opencode -c ~/dev/x',
                     'S+ 20 20 200 opencode opencode --session abc --prompt run',
                     'S+ 20 20 200 node node /usr/lib/node_modules/opencode-ai/bin/opencode']:
            with self.subTest(rows=rows):
                self.check(rows, 'switch-client -c /dev/client-target -T opencode-nav')
        for rows in ['S+ 20 20 200 opencode opencode run hi',
                     'S+ 20 20 200 opencode opencode serve',
                     'S+ 20 20 200 opencode opencode mini',
                     'S+ 20 20 200 opencode opencode --help',
                     'S+ 20 20 200 bash bash -c opencode',
                     'T 20 20 200 opencode opencode']:
            with self.subTest(rows=rows):
                self.check(rows, 'pager %42')
        # Codex and Claude keep priority over a stray opencode on the same TTY.
        self.check('S+ 20 20 200 opencode opencode\nS+ 20 20 200 codex codex',
                   'switch-client -c /dev/client-target -T codex-nav')

    def test_editor_priority_claude_shell(self):
        self.check('S+ 20 20 200 codex codex\nS+ 20 20 200 /usr/bin/nvim nvim',
                   'send-keys -t %42 C-n')
        self.check('S+ 20 20 200 claude claude',
                   'switch-client -c /dev/client-target -T claude-nav')
        self.check('S+ 20 20 200 zsh zsh', 'pager %42')

    def test_page_key_stale_pane_or_process_sends_nothing(self):
        page_script = CONFIG.with_name('codex-page.sh')
        for active_pane, rows in [('%99', 'S+ 20 20 200 codex codex'),
                                  ('%42', '')]:
            with self.subTest(active_pane=active_pane, rows=rows):
                self.write('tmux', f'''#!/bin/bash
printf '%s\\n' "$*" >> "$CALLS"
case "$*" in
  *'#{{pane_tty}}'*) echo /dev/ttys999 ;;
  *'#{{pane_id}}'*) echo {active_pane} ;;
esac
''')
                self.write('ps', '#!/bin/bash\nif [[ $1 == -p ]]; then echo start-A; exit; fi\n'
                           + ('echo "' + rows + '"\n' if rows else ''))
                self.log.unlink(missing_ok=True)
                subprocess.run(['bash', str(page_script), '%42', '/dev/client-target', 'up'],
                               env=self.env, check=True)
                calls = self.log.read_text().splitlines()
                self.assertEqual(calls[-1], 'switch-client -c /dev/client-target -T root')
                self.assertFalse(any(call.startswith('send-keys') for call in calls))


@unittest.skipUnless(shutil.which('tmux'), 'tmux required')
class TmuxPTY(unittest.TestCase):
    def test_real_client_table_and_native_bytes(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            # ps fixture makes the adapter select Codex; the server/client and
            # send-keys terminal byte handling are real and isolated.
            ps = root / 'ps'
            ps.write_text('#!/bin/sh\nif [ \"$1\" = -p ]; then echo start-A; exit; fi\necho "S+ 20 20 200 codex codex"\n')
            ps.chmod(0o755)
            captured = root / 'bytes'
            recorder = root / 'recorder.py'
            recorder.write_text('import os,sys,tty\ntty.setraw(0)\nos.write(1,b"\\x1b[?2004h")\n'
                                'f=open(sys.argv[1],"ab",buffering=0)\n'
                                'while True: f.write(os.read(0,1024))\n')
            test_config = root / 'tmux.conf'
            test_config.write_text(CONFIG.read_text().replace(
                '~/.config/tmux/codex-search.sh', str(CONFIG.with_name('codex-search.sh'))).replace(
                '~/.config/tmux/codex-page.sh', str(CONFIG.with_name('codex-page.sh'))))
            socket = 'codex-test-' + uuid.uuid4().hex
            tmux = shutil.which('tmux')
            env = {**os.environ, 'TERM': 'xterm-256color',
                   'PATH': str(root) + ':' + os.environ['PATH']}
            def run(*args):
                return subprocess.check_output([tmux, '-L', socket, *args], env=env).decode().strip()
            client = None
            master, slave = pty.openpty()
            try:
                run('-f', str(test_config), 'new-session', '-d', '-s', 'qa',
                    f'python3 {recorder} {captured}')
                run('bind-key', '-n', 'C-n', 'run-shell', '-b',
                    f'{SCRIPT} "#{{pane_id}}" "#{{client_name}}"')
                client = subprocess.Popen([tmux, '-L', socket, 'attach', '-t', 'qa'],
                                          stdin=slave, stdout=slave, stderr=slave, env=env)
                def wait_for(predicate):
                    deadline = time.monotonic() + 5
                    while time.monotonic() < deadline:
                        if select.select([master], [], [], 0.02)[0]:
                            os.read(master, 65536)
                        if predicate(): return
                    self.fail('tmux condition timed out; messages=' + run('show-messages'))
                wait_for(lambda: bool(run('list-clients', '-F', '#{client_name}')))
                target = run('list-clients', '-F', '#{client_name}')
                table = lambda: run('display-message', '-p', '-c', target, '#{client_key_table}')
                wait_for(lambda: captured.exists())
                os.write(master, b'\x0e')
                wait_for(lambda: table() == 'codex-nav')
                status = run('display-message', '-p', '-c', target, '#{E:status-right}')
                self.assertIn('NAV ', status)
                pane = run('list-panes', '-t', 'qa', '-F', '#{pane_id}')
                for key, expected in [(b'j', b'\x1b[6~'), (b'k', b'\x1b[5~'),
                                      (b'gg', b'\x1b[1;5H'), (b'G', b'\x1b[1;5F')]:
                    offset = captured.stat().st_size
                    os.write(master, key)
                    wait_for(lambda: captured.stat().st_size > offset)
                    self.assertEqual(captured.read_bytes()[offset:], expected)
                    self.assertEqual(table(), 'codex-nav')
                for height in (18, 42):
                    run('set-option', '-w', '-t', 'qa', 'window-size', 'manual')
                    run('resize-window', '-t', 'qa', '-y', str(height))
                    width = int(run('display-message', '-p', '-t', pane, '#{pane_width}'))
                    for key, button in [(b'\x15', 64), (b'\x04', 65)]:
                        expected = f'\x1b[<{button};{width // 2};{height // 3}M'.encode() * (height // 6)
                        offset = captured.stat().st_size
                        os.write(master, key)
                        wait_for(lambda: captured.stat().st_size >= offset + len(expected))
                        self.assertEqual(captured.read_bytes()[offset:], expected)
                        self.assertEqual(table(), 'codex-nav')
                def press(key, expected, expected_table):
                    offset = captured.stat().st_size
                    os.write(master, key)
                    wait_for(lambda: table() == expected_table)
                    if expected:
                        wait_for(lambda: captured.stat().st_size >= offset + len(expected))
                    self.assertEqual(captured.read_bytes()[offset:], expected)
                for key in [b'.', b'/']:
                    press(key, b'\x1bOR', 'codex-search-input')
                    # n/N are literal query letters, alongside quote/backslash.
                    press(b'nN query "\\', b'nN query "\\', 'codex-search-input')
                    paste = b'\x1b[200~nN\nquery\x1b[201~'
                    press(paste, paste, 'codex-search-input')
                    press(b'\r', b'', 'codex-search-nav')
                    status = run('display-message', '-p', '-c', target, '#{E:status-right}')
                    self.assertIn('NAV ', status)
                    press(b'n', b'\x0e', 'codex-search-nav')
                    press(b'N', b'\x10', 'codex-search-nav')
                    press(b'i', b'', 'codex-search-input')
                    press(b'nN', b'nN', 'codex-search-input')
                    press(b'\x0e', b'', 'codex-search-nav')
                    press(b'a', b'', 'codex-search-input')
                    press(b'\x1b', b'\x1b', 'root')
                    press(b'nN', b'nN', 'root')
                    os.write(master, b'\x0e')
                    wait_for(lambda: table() == 'codex-nav')
                    press(key, b'\x1bOR', 'codex-search-input')
                    press(b'\r', b'', 'codex-search-nav')
                    press(b'q', b'\x1b', 'root')
                    os.write(master, b'\x0e')
                    wait_for(lambda: table() == 'codex-nav')
                # A client key table survives pane changes. Verify navigation
                # stays scoped to the original pane and process.
                press(b'.', b'\x1bOR', 'codex-search-input')
                press(b'\r', b'', 'codex-search-nav')
                original = run('display-message', '-p', '-c', target, '#{pane_id}')
                other = run('split-window', '-d', '-P', '-F', '#{pane_id}',
                            f'python3 {recorder} {root / "other-bytes"}')
                wait_for(lambda: (root / 'other-bytes').exists())
                run('select-pane', '-t', other)
                press(b'n', b'', 'root')
                self.assertEqual((root / 'other-bytes').read_bytes(), b'')
                run('select-pane', '-t', original)
                run('kill-pane', '-t', other)
                os.write(master, b'\x0e')
                wait_for(lambda: table() == 'codex-nav')
                for stale in ['restart', 'exit']:
                    press(b'.', b'\x1bOR', 'codex-search-input')
                    press(b'\r', b'', 'codex-search-nav')
                    original_ps = ps.read_text()
                    ps.write_text(original_ps.replace('start-A', 'start-B') if stale == 'restart'
                                  else '#!/bin/sh\nexit 0\n')
                    press(b'n', b'', 'root')
                    ps.write_text(original_ps)
                    os.write(master, b'\x0e')
                    wait_for(lambda: table() == 'codex-nav')
                # Input cancellation and literal q/C-c handling.
                press(b'.', b'\x1bOR', 'codex-search-input')
                press(b'q', b'q', 'codex-search-input')
                press(b'\x03', b'\x1b', 'root')
                os.write(master, b'\x0e')
                wait_for(lambda: table() == 'codex-nav')
                for key in [b'i', b'a', b'q', b'\x1b']:
                    os.write(master, key)
                    wait_for(lambda: table() == 'root')
                    os.write(master, b'\x0e')
                    wait_for(lambda: table() == 'codex-nav')
            finally:
                subprocess.run([tmux, '-L', socket, 'kill-server'], env=env,
                               stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
                if client is not None: client.wait(timeout=5)
                os.close(master)
                os.close(slave)

    def test_opencode_table_native_bytes(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            ps = root / 'ps'
            ps.write_text('#!/bin/sh\necho "S+ 20 20 200 opencode opencode"\n')
            ps.chmod(0o755)
            captured = root / 'bytes'
            recorder = root / 'recorder.py'
            recorder.write_text('import os,sys,tty\ntty.setraw(0)\n'
                                'f=open(sys.argv[1],"ab",buffering=0)\n'
                                'while True: f.write(os.read(0,1024))\n')
            socket = 'opencode-test-' + uuid.uuid4().hex
            tmux = shutil.which('tmux')
            env = {**os.environ, 'TERM': 'xterm-256color',
                   'PATH': str(root) + ':' + os.environ['PATH']}
            def run(*args):
                return subprocess.check_output([tmux, '-L', socket, *args], env=env).decode().strip()
            client = None
            master, slave = pty.openpty()
            try:
                run('-f', str(CONFIG), 'new-session', '-d', '-s', 'qa',
                    f'python3 {recorder} {captured}')
                run('bind-key', '-n', 'C-n', 'run-shell', '-b',
                    f'{SCRIPT} "#{{pane_id}}" "#{{client_name}}"')
                client = subprocess.Popen([tmux, '-L', socket, 'attach', '-t', 'qa'],
                                          stdin=slave, stdout=slave, stderr=slave, env=env)
                def wait_for(predicate):
                    deadline = time.monotonic() + 5
                    while time.monotonic() < deadline:
                        if select.select([master], [], [], 0.02)[0]:
                            os.read(master, 65536)
                        if predicate(): return
                    self.fail('tmux condition timed out; messages=' + run('show-messages'))
                wait_for(lambda: bool(run('list-clients', '-F', '#{client_name}')))
                target = run('list-clients', '-F', '#{client_name}')
                table = lambda: run('display-message', '-p', '-c', target, '#{client_key_table}')
                wait_for(lambda: captured.exists())
                os.write(master, b'\x0e')
                wait_for(lambda: table() == 'opencode-nav')
                self.assertIn('NAV ', run('display-message', '-p', '-c', target, '#{E:status-right}'))
                for key, expected in [(b'\x15', b'\x1b\x15'), (b'\x04', b'\x1b\x04'),
                                      (b'j', b'\x1b[6~'), (b'k', b'\x1b[5~'),
                                      (b'gg', b'\x1b[1;3H'), (b'G', b'\x1b\x07')]:
                    offset = captured.stat().st_size
                    os.write(master, key)
                    wait_for(lambda: captured.stat().st_size >= offset + len(expected))
                    self.assertEqual(captured.read_bytes()[offset:], expected)
                    self.assertEqual(table(), 'opencode-nav')
                # Search keys never leak to opencode; Esc leaves without interrupting it.
                for key in [b'.', b'/', b'\x1b']:
                    offset = captured.stat().st_size
                    os.write(master, key)
                    time.sleep(0.2)
                    self.assertEqual(captured.read_bytes()[offset:], b'')
                wait_for(lambda: table() == 'root')
                for key in [b'i', b'a', b'q']:
                    os.write(master, b'\x0e')
                    wait_for(lambda: table() == 'opencode-nav')
                    os.write(master, key)
                    wait_for(lambda: table() == 'root')
            finally:
                subprocess.run([tmux, '-L', socket, 'kill-server'], env=env,
                               stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
                if client is not None: client.wait(timeout=5)
                os.close(master)
                os.close(slave)
