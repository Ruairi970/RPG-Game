#!/usr/bin/env python3
"""Vendor sponticelli/gamedev-claude-plugins (MIT) into .claude/ at a pinned commit.

Cloud project threads do not load third-party plugin marketplaces, but they do load a repo's
.claude/agents and .claude/commands. This copies the plugins we use there, prefixing every name
with its plugin (agent "game-design-mechanics-architect", command "/game-design-loop-check") so
nothing collides. Re-run after changing PIN or PLUGINS; review the diff before committing.

Usage: python3 -I scripts/sync_gamedev_plugins.py
"""
import json
import os
import re
import shutil
import urllib.request

PIN = "fa5e0422ce4f5482863cce1268ceccf69d81f8e8"
PLUGINS = [
    "thinking", "game-design", "engineering", "devops", "ui-ux", "art", "audio", "scope-guardian",
    "juice", "accessibility", "narrative", "level-design", "technical-art", "ai-systems",
    "procedural", "user-research",
]
BASE = f"https://raw.githubusercontent.com/sponticelli/gamedev-claude-plugins/{PIN}"
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".claude")
HEADER = "<!-- Vendored from sponticelli/gamedev-claude-plugins@{pin} plugins/{plugin}/{rel} (MIT). Do not edit; re-run scripts/sync_gamedev_plugins.py. -->\n"


def get(url: str) -> str:
    with urllib.request.urlopen(url, timeout=30) as response:
        return response.read().decode("utf-8")


def rename(text: str, new_name: str) -> str:
    out, count = re.subn(r"^name:\s*.*$", f"name: {new_name}", text, count=1, flags=re.M)
    if count != 1:
        raise SystemExit(f"no name field for {new_name}")
    return out


def main() -> None:
    for kind in ("agents", "commands"):
        folder = os.path.join(ROOT, kind)
        if os.path.isdir(folder):
            for name in os.listdir(folder):
                path = os.path.join(folder, name)
                with open(path, encoding="utf-8") as handle:
                    if "Vendored from sponticelli/gamedev-claude-plugins" in handle.read():
                        os.remove(path)
        os.makedirs(folder, exist_ok=True)
    seen = set()
    for plugin in PLUGINS:
        meta = json.loads(get(f"{BASE}/plugins/{plugin}/.claude-plugin/plugin.json"))
        for kind in ("agents", "commands"):
            for rel in meta.get(kind, []):
                rel = rel.removeprefix("./")
                stem = os.path.splitext(os.path.basename(rel))[0]
                new_name = f"{plugin}-{stem}"
                if new_name in seen:
                    raise SystemExit(f"duplicate {new_name}")
                seen.add(new_name)
                text = rename(get(f"{BASE}/plugins/{plugin}/{rel}"), new_name)
                # Keep the frontmatter first: put the provenance note right after it.
                end = text.find("\n---", 3)
                head, body = text[: end + 4], text[end + 4 :]
                note = HEADER.format(pin=PIN[:7], plugin=plugin, rel=rel)
                with open(os.path.join(ROOT, kind, new_name + ".md"), "w", encoding="utf-8") as handle:
                    handle.write(head + "\n" + note + body)
    licence = get(f"{BASE}/LICENSE")
    with open(os.path.join(ROOT, "GAMEDEV_PLUGINS_LICENSE"), "w", encoding="utf-8") as handle:
        handle.write(f"Applies to every file under .claude/agents and .claude/commands that says it is vendored from\nsponticelli/gamedev-claude-plugins@{PIN}.\n\n" + licence)
    print(f"vendored {len(seen)} files at {PIN[:7]}")


if __name__ == "__main__":
    main()
