#!/usr/bin/env python3
"""Codex tam konuşmasını (rollout) Markdown olarak dışa aktarır.
- --pid: o codex sürecinin thread'ini bul (lsof > açılış zamanı eşleşmesi)
- --thread-id: thread'i doğrudan kullan
- --pane: tmux pane'indeki öndeki codex sürecini ctrl-n.sh identity ile bul
- --shell-pid: codex'i bu kabuğun çocuğu olarak ara (kitty, tmux'suz)
Çıktı: --out dosyasına yazar. Exit: 0 ok, 1 thread bulunamadı, 2 render hatası.
"""
import argparse
import datetime as dt
import json
import os
import re
import subprocess
import sys

UUID_RE = re.compile(r"[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}")
MAX_USER = 6000
MAX_AGENT = 8000
MAX_ONELINE = 220

NOISE_PREFIXES = (
    "<permissions instructions>",
    "<environment_context>",
    "<skills_instructions>",
    "<INSTRUCTIONS>",
    "<system-reminder>",
    "<local-command-caveat>",
    "<hook_prompt",
    "<turn_aborted",
    "<user_instructions>",
    "<api_instructions>",
    "<agent_history",
)
DROP_RE = re.compile(
    r"<environment_context>.*?</environment_context>|"
    r"<permissions instructions>.*?</permissions instructions>|"
    r"<skills_instructions>.*?</skills_instructions>",
    re.S,
)
SUBCOMMANDS = {
    "exec", "e", "review", "login", "logout", "mcp", "plugin", "app-server",
    "remote-control", "app", "completion", "update", "doctor", "sandbox",
    "debug", "apply", "cloud", "resume", "queue", "archive", "delete",
    "unarchive", "fork", "features", "agents", "migrate-rollouts",
    "migrate-nfs-db", "exec-server",
}
VALUE_OPTS = {
    "--config", "-c", "--profile", "--model", "-m", "--sandbox", "-s",
    "--ask-for-approval", "-a", "--cd", "-C", "--image", "-i", "--add-dir",
    "--enable", "--disable", "--remote", "--remote-auth-token-env",
    "--local-provider",
}


def die(msg, code=1):
    sys.stderr.write(msg.rstrip() + "\n")
    sys.exit(code)


def clean_text(text):
    if not text:
        return ""
    text = DROP_RE.sub("", text)
    stripped = text.strip()
    if not stripped:
        return ""
    first = stripped[:400]
    if any(first.startswith(p) for p in NOISE_PREFIXES):
        return ""
    return text.strip()


def one_line(s, limit=MAX_ONELINE):
    s = " ".join(str(s).split())
    return s if len(s) <= limit else s[: limit - 1] + "…"


def fmt_time(ts):
    try:
        return dt.datetime.fromtimestamp(float(ts)).strftime("%Y-%m-%d %H:%M")
    except Exception:
        return "?"


def iso_time(ts):
    try:
        return dt.datetime.fromisoformat(str(ts).replace("Z", "+00:00")).astimezone().strftime("%Y-%m-%d %H:%M")
    except Exception:
        return str(ts)


def content_text(content):
    parts = []
    for c in content or []:
        if isinstance(c, dict):
            t = c.get("text")
            if t:
                parts.append(t)
        elif isinstance(c, str):
            parts.append(c)
    return "\n".join(parts)


def rollout_candidates():
    base = os.path.join(os.path.expanduser("~"), ".codex", "sessions")
    out = []
    for root, _dirs, files in os.walk(base):
        for name in files:
            if name.endswith(".jsonl"):
                out.append(os.path.join(root, name))
    return out


def meta_of(path):
    try:
        with open(path, encoding="utf-8", errors="replace") as fh:
            line = fh.readline()
        o = json.loads(line)
        m = o.get("payload") or {}
        if o.get("type") != "session_meta":
            return None
        return {"session_id": m.get("session_id") or m.get("id"), "timestamp": m.get("timestamp"), "cwd": m.get("cwd")}
    except Exception:
        return None


def thread_from_lsof(pid):
    try:
        p = subprocess.run(["lsof", "-p", str(pid), "-F", "n"], capture_output=True, text=True, timeout=10)
    except Exception:
        return None
    paths = []
    for line in p.stdout.splitlines():
        if line.startswith("n"):
            v = line[1:]
            if v.endswith(".jsonl") and "/sessions/" in v and os.path.isfile(v):
                paths.append(v)
    if not paths:
        return None
    paths.sort(key=lambda p: os.path.getmtime(p), reverse=True)
    return paths[0]


def lstart_epoch(pid):
    try:
        p = subprocess.run(["ps", "-p", str(pid), "-o", "lstart="], capture_output=True, text=True, timeout=5)
        s = p.stdout.strip()
    except Exception:
        return None
    try:
        return dt.datetime.strptime(s, "%a %b %d %H:%M:%S %Y").timestamp()
    except Exception:
        return None


def thread_from_start(pid):
    start = lstart_epoch(pid)
    if not start:
        return None
    best = None
    for path in rollout_candidates():
        try:
            if os.path.getmtime(path) < start - 60:
                continue
        except OSError:
            continue
        m = meta_of(path)
        if not m or not m.get("timestamp"):
            continue
        try:
            created = dt.datetime.fromisoformat(str(m["timestamp"]).replace("Z", "+00:00")).timestamp()
        except Exception:
            continue
        if -2 <= created - start <= 30:
            delta = abs(created - start)
            if best is None or delta < best[0]:
                best = (delta, path)
    return best[1] if best else None


def resolve_from_pid(pid):
    path = thread_from_lsof(pid)
    if path:
        return path
    path = thread_from_start(pid)
    if path:
        return path
    die(f"codex pid {pid} icin rollout bulunamadi", 1)


def resolve_from_thread(thread_id):
    if not UUID_RE.fullmatch(thread_id):
        die("gecersiz thread-id", 1)
    for path in rollout_candidates():
        if thread_id in os.path.basename(path):
            return path
    die(f"thread {thread_id} icin rollout bulunamadi", 1)


def run(cmd, timeout=10):
    try:
        p = subprocess.run(cmd, capture_output=True, text=True, timeout=timeout)
        return p.stdout
    except Exception:
        return ""


def codex_pid_from_ps_rows(rows):
    """ps satırlarından etkileşimli codex TUI pid'ini döndürür.
    Satır biçimleri: "state pgid pid comm args..." (comm=args dahil tam satır
    ya da args ayrı alan olabilir; argv[0] her halükarda atlanır)."""
    for line in rows.splitlines():
        parts = line.split(None, 5)
        if len(parts) < 4:
            continue
        state, pid = parts[0], parts[2]
        # 6 parça: comm + args ayrı alanlar; 5 parça: tek tam cmdline alanı.
        cmdline = " ".join(parts[3:])
        comm = cmdline.split(" ", 1)[0] if cmdline else ""
        if any(c in state for c in "TXZ"):
            continue
        toks = cmdline.split()[1:]
        if os.path.basename(comm) != "codex":
            # ctrl-n.sh ile parite: node/bun sarmalayicida ilk script argumani
            if os.path.basename(comm) not in ("node", "nodejs", "bun"):
                continue
            k = 0
            while k < len(toks) and toks[k].startswith("-"):
                if toks[k] in ("--require", "-r", "--import", "--loader", "--experimental-loader"):
                    k += 2
                    continue
                k += 1
            if k >= len(toks) or os.path.basename(toks[k]).removesuffix(".js") != "codex":
                continue
            toks = toks[k + 1:]
        interactive = True
        i = 0
        while i < len(toks):
            t = toks[i]
            if t == "--":
                break
            if t in ("-h", "--help", "-V", "--version") or t in SUBCOMMANDS:
                interactive = False
                break
            if t in VALUE_OPTS:
                i += 2
                continue
            if t.startswith("-"):
                i += 1
                continue
            break
        if interactive:
            return int(pid)
    return None


def pid_from_pane(pane_id):
    tty = run(["tmux", "display-message", "-p", "-t", pane_id, "#{pane_tty}"]).strip()
    if not tty:
        die("pane bulunamadi", 1)
    rows = run(["ps", "-o", "state=,pgid=,pid=,comm=,args=", "-t", tty])
    return codex_pid_from_ps_rows(rows)


def pid_from_shell(shell_pid):
    """Kabuk ya da OndeKİ grup lideri pid'den etkileşimli codex bulur.
    Leader kendisi codex ise onu, kabuk/komut ise doğrudan codex çocuğunu döndürür."""
    rows_self = run(["ps", "-p", str(shell_pid), "-o", "state=,pgid=,pid=,args="])
    pid = codex_pid_from_ps_rows(rows_self)
    if pid:
        return pid
    rows = run(["ps", "-axo", "state=,pid=,ppid=,args="])
    children = []
    for line in rows.splitlines():
        parts = line.split(None, 3)
        if len(parts) == 4 and parts[2] == str(shell_pid):
            # codex_pid_from_ps_rows formati: state pgid pid <tam cmdline>
            children.append(f"{parts[0]} {parts[1]} {parts[1]} {parts[3]}")
    return codex_pid_from_ps_rows("\n".join(children))


def build_header(path, meta):
    now = dt.datetime.now().strftime("%Y-%m-%d %H:%M")
    tid = (meta or {}).get("session_id") or ""
    created = iso_time((meta or {}).get("timestamp")) if meta else "?"
    cwd = (meta or {}).get("cwd") or "?"
    ver = (meta or {}).get("cli_version") or "?"
    return (
        "# Codex Konusmasi\n"
        f"> thread `{tid}`\n"
        f"> baslangic {created} · cwd `{cwd}` · codex {ver}\n"
        f"> kaynak `{path}` · uretim {now}\n"
        "> `/` ile ara; `gg` basa; `q` cikar. Arac satirlari tek satira kisaltilmistir.\n"
    )


def footer(path, counts):
    try:
        size = os.path.getsize(path)
    except OSError:
        size = 0
    return (
        "\n---\n"
        f"<!-- kaynak: {path} ({size // 1024} KB) · {counts['user']} kullanici · {counts['agent']} ajan yaniti -->\n"
    )


def render_item(it, out, counts):
    kind = it.get("type")
    if kind == "UserMessage":
        text = clean_text(content_text(it.get("content")))
        if not text:
            return
        counts["user"] += 1
        if len(text) > MAX_USER:
            text = text[:MAX_USER] + "\n…(kesildi)"
        out.append("\n**Kullanıcı**\n\n" + text + "\n")
    elif kind == "AgentMessage":
        text = (content_text(it.get("content")) or "").strip()
        if not text:
            return
        counts["agent"] += 1
        phase = it.get("phase")
        label = "**Ajan (plan)**" if phase == "plan" else "**Ajan**"
        if len(text) > MAX_AGENT:
            text = text[:MAX_AGENT] + "\n…(kesildi)"
        out.append(f"\n{label}\n\n" + text + "\n")
    elif kind == "CommandExecution":
        cmd = it.get("command")
        if isinstance(cmd, list):
            cmd = " ".join(str(x) for x in cmd)
        status = it.get("status") or ""
        cwd = str(it.get("cwd") or "").removeprefix("file://")
        out.append(f"\n    $ {one_line(cmd)}   [{status}] ({cwd})\n")
    elif kind == "FileChange":
        changes = it.get("changes") or {}
        names = ", ".join(f"{v.get('type', '?')} {k}" for k, v in changes.items())
        out.append(f"\n    ✎ {one_line(names)}\n")
    elif kind == "McpToolCall":
        out.append(f"\n    ▸ {it.get('server', '?')}/{it.get('tool', '?')} [{it.get('status', '?')}]\n")
    elif kind == "CollabAgentToolCall":
        agent = it.get("receiver_agents") or it.get("receiver_thread_ids") or []
        names = ",".join(str(one_line(a, 60)) for a in agent)
        out.append(f"\n    ⇄ {it.get('tool', '?')} {names} [{it.get('status', '?')}]\n")
    elif kind == "SubAgentActivity":
        if it.get("kind") == "started":
            out.append(f"\n    ↳ alt ajan {it.get('agent_path', '?')} başladı\n")
    elif kind == "Extension":
        kindx = it.get("kind") or ""
        if kindx.startswith("web"):
            q = it.get("query")
            if not q:
                qs = (it.get("action") or {}).get("queries") or []
                q = " | ".join(qs[:2])
            out.append(f"\n    ⌕ arama: {one_line(q)}\n")
    elif kind == "ContextCompaction":
        out.append("\n    ≈ context sıkıştırıldı\n")


def render(path, out_path):
    meta = None
    lines_out = []
    counts = {"user": 0, "agent": 0}
    with open(path, encoding="utf-8", errors="replace") as fh:
        for raw in fh:
            raw = raw.strip()
            if not raw:
                continue
            try:
                o = json.loads(raw)
            except Exception:
                continue
            p = o.get("payload") or {}
            t = o.get("type")
            pt = p.get("type")
            if t == "session_meta":
                meta = p
            elif t == "event_msg" and pt == "task_started":
                lines_out.append("\n---\n")
            elif t == "event_msg" and pt == "item_completed":
                render_item(p.get("item") or {}, lines_out, counts)
            elif t == "event_msg" and pt == "task_complete":
                ts = p.get("completed_at") or p.get("started_at")
                dur = p.get("duration_ms")
                tail = fmt_time(ts) if ts else ""
                if dur:
                    tail += f" · {dur / 1000:.0f}sn" if dur < 3600000 else f" · {dur / 3600000:.1f}sa"
                lines_out.append(f"\n> — turn bitti ({tail})\n")
    if not lines_out:
        die("bos rollout", 2)
    out = build_header(path, meta) + "\n".join(lines_out) + footer(path, counts)
    os.makedirs(os.path.dirname(out_path) or ".", exist_ok=True)
    tmp = out_path + ".tmp"
    with open(tmp, "w", encoding="utf-8") as fh:
        fh.write(out)
    os.replace(tmp, out_path)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--out", required=True)
    ap.add_argument("--pid", type=int)
    ap.add_argument("--thread-id")
    ap.add_argument("--pane")
    ap.add_argument("--shell-pid", type=int)
    a = ap.parse_args()

    if a.thread_id:
        path = resolve_from_thread(a.thread_id)
    elif a.pane:
        script = os.path.join(os.path.dirname(os.path.abspath(__file__)), "ctrl-n.sh")
        ident = run([script, a.pane, "unused", "identity"])
        pid = ident.strip().split(":", 1)[0]
        if not pid.isdigit():
            die("pane'de codex bulunamadi", 1)
        path = resolve_from_pid(int(pid))
    elif a.shell_pid:
        pid = pid_from_shell(a.shell_pid)
        if not pid:
            die("kabuk altinda codex bulunamadi", 1)
        path = resolve_from_pid(pid)
    elif a.pid:
        path = resolve_from_pid(a.pid)
    else:
        die("bir kaynak gerekli (--pid/--thread-id/--pane/--shell-pid)", 1)

    render(path, a.out)
    print(a.out)


if __name__ == "__main__":
    main()
