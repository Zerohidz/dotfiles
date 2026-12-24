"""Attach small, repository-local Markdown rules to a Codex session."""
import json
from pathlib import Path
import stat
import sys

GUIDES = (
    ".codex/AGENTS.md",
    ".opencode/AGENTS.md",
    ".opencode/docs/AGENT_BEHAVIOUR.md",
)
MAX_BYTES = 8 * 1024
HEADER = (
    "Aşağıdaki dosyalar çalışma reponun proje kurallarıdır. "
    "Bunları repo AGENTS.md ile aynı kapsamda yorumla. "
    "Kullanıcının talimatlarına ve daha özel proje kurallarına uy."
)


def repository(cwd):
    return next((path for path in (cwd, *cwd.parents) if (path / ".git").exists()), cwd)


def collect(root):
    snippets = []
    seen = set()
    remaining = MAX_BYTES
    for name in GUIDES:
        file = root / name
        try:
            resolved = file.resolve(strict=True)
            if root not in resolved.parents or resolved in seen:
                continue
            info = resolved.stat()
            if not stat.S_ISREG(info.st_mode):
                continue
            if info.st_size > remaining:
                snippets.append(f"İşe başlamadan önce `{name}` dosyasını açıkça oku.")
                continue
            with resolved.open("rb") as stream:
                data = stream.read(remaining + 1)
            if len(data) > remaining:
                snippets.append(f"İşe başlamadan önce `{name}` dosyasını açıkça oku.")
                continue
            text = data.decode("utf-8").strip()
            if text:
                snippets.append(f"### {name}\n\n{text}")
                seen.add(resolved)
                remaining -= len(data)
        except (OSError, UnicodeError, RuntimeError):
            continue
    return "\n\n".join([HEADER, *snippets]) if snippets else ""


def main():
    data = json.load(sys.stdin)
    workspace = (Path.home() / "dev").resolve()
    cwd = Path(data["cwd"]).resolve(strict=True)
    if workspace not in cwd.parents:
        return {}
    root = repository(cwd)
    if workspace not in root.parents:
        return {}
    context = collect(root)
    if not context:
        return {}
    return {
        "hookSpecificOutput": {
            "hookEventName": "SessionStart",
            "additionalContext": context,
        }
    }


if __name__ == "__main__":
    try:
        print(json.dumps(main(), ensure_ascii=False))
    except (OSError, KeyError, TypeError, ValueError):
        print("{}")
