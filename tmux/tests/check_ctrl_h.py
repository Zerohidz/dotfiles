import os
from pathlib import Path
import pty
import select
import shlex
import shutil
import subprocess
import sys
import tempfile
import time
from uuid import uuid4

SOCK = f"ctrl-h-{uuid4().hex[:12]}"
CONF = str(Path(__file__).resolve().parents[1] / "home/zerohidz/.config/tmux/tmux.conf")
yazi = shutil.which("yazi") or "/opt/homebrew/opt/yazi/bin/yazi"
if not os.access(yazi, os.X_OK):
    sys.exit("This check requires Yazi.")
YAZI = shlex.quote(yazi)

workspace = tempfile.TemporaryDirectory(prefix="yazi-ctrl-h-")
root = Path(workspace.name)
files = root / "files"
files.mkdir()
(files / ".gizli-dosya").touch()
(files / "gorunur.txt").touch()
DIR = str(files)

config = root / "yazi"
config.mkdir()
(config / "keymap.toml").write_text('''[mgr]
prepend_keymap = [{ on = "<C-h>", run = "hidden toggle" }]
''')
env = dict(os.environ, TERM="xterm-256color", YAZI_CONFIG_HOME=str(config), XDG_CACHE_HOME=str(root / "cache"), XDG_STATE_HOME=str(root / "state"))
env.pop("TMUX", None)


def tmux(*args):
    return subprocess.run(
        ["tmux", "-L", SOCK, *args], capture_output=True, text=True,
        env=env, check=True, timeout=10,
    ).stdout.strip()


def kill():
    subprocess.run(["tmux", "-L", SOCK, "kill-server"], capture_output=True, env=env, timeout=10)


def attach(session):
    pid, fd = pty.fork()
    if pid == 0:
        os.execvpe("tmux", ["tmux", "-L", SOCK, "attach", "-t", session], env)
    return pid, fd

def drain(fd, seconds):
    end = time.time() + seconds
    while time.time() < end:
        r, _, _ = select.select([fd], [], [], 0.1)
        if r:
            try:
                os.read(fd, 65536)
            except OSError:
                return

def send(fd, data, wait=1.2):
    os.write(fd, data)
    drain(fd, wait)

results = []
try:
    # --- Test B: tek pane, yazi -> C-h gizli dosyalari acmali
    kill()
    tmux("-f", CONF, "new-session", "-d", "-s", "b", "-x", "100", "-y", "30", "-c", DIR, YAZI + " .")
    time.sleep(2.0)
    before = tmux("capture-pane", "-t", "b", "-p")
    pid, fd = attach("b")
    drain(fd, 2.0)
    send(fd, b"\x08", 1.5)
    after = tmux("capture-pane", "-t", "b", "-p")
    results.append(("B tek pane: gizli dosya oncesi yok", ".gizli-dosya" not in before))
    results.append(("B tek pane: C-h sonrasi gizli dosya gorunur", ".gizli-dosya" in after))
    os.close(fd)
    os.waitpid(pid, 0)

    # --- Test A: iki pane (sol fish, sag yazi) -> C-h sol panele gecmeli
    kill()
    tmux("-f", CONF, "new-session", "-d", "-s", "a", "-x", "120", "-y", "30", "-c", DIR, "exec /bin/sh")
    tmux("split-window", "-h", "-t", "a", "-c", DIR, YAZI + " .")
    time.sleep(2.5)
    right = tmux("list-panes", "-t", "a", "-F", "#{pane_id}").splitlines()[-1].strip()
    tmux("select-pane", "-t", right)
    active_before = tmux("display-message", "-t", "a", "-p", "#{pane_index}")
    pid, fd = attach("a")
    drain(fd, 2.5)
    tmux("select-pane", "-t", right)
    send(fd, b"\x08", 1.5)
    active_after = tmux("display-message", "-t", "a", "-p", "#{pane_index}")
    results.append(("A sag pane odakta (2)", active_before == "2"))
    results.append(("A C-h sonrasi sol panele gecti (1)", active_after == "1"))
    os.close(fd)
    os.waitpid(pid, 0)

    # --- Test C: zoom acik, sag pane -> C-h uygulamaya kalmali (pane degismemeli)
    kill()
    tmux("-f", CONF, "new-session", "-d", "-s", "c", "-x", "120", "-y", "30", "-c", DIR, "exec /bin/sh")
    tmux("split-window", "-h", "-t", "c", "-c", DIR, YAZI + " .")
    time.sleep(2.5)
    right = tmux("list-panes", "-t", "c", "-F", "#{pane_id}").splitlines()[-1].strip()
    tmux("select-pane", "-t", right)
    tmux("resize-pane", "-Z", "-t", right)
    pid, fd = attach("c")
    drain(fd, 2.0)
    tmux("select-pane", "-t", right)
    send(fd, b"\x08", 1.5)
    active_after = tmux("display-message", "-t", "c", "-p", "#{pane_index}")
    zoom = tmux("display-message", "-t", "c", "-p", "#{window_zoomed_flag}")
    results.append(("C zoom acik (1)", zoom == "1"))
    results.append(("C C-h pane degistirmedi (2)", active_after == "2"))
    os.close(fd)
    os.waitpid(pid, 0)
finally:
    kill()
    workspace.cleanup()

ok = True
for name, passed in results:
    print(("PASS " if passed else "FAIL ") + name)
    ok = ok and passed
sys.exit(0 if ok else 1)
