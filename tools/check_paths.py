"""Fails when a res:// path written in the game points to a missing file. Usage: python check_paths.py <game folder>"""
import os, re, sys

game = sys.argv[1]
TEXT = (".gd", ".tscn", ".tres", ".gdshader", ".gdshaderinc", ".godot", ".import", ".cfg")
broken = {}
for root, folders, names in os.walk(game):
    folders[:] = [f for f in folders if f not in (".godot", ".git")]
    for name in names:
        path = os.path.join(root, name)
        if not name.endswith(TEXT) or os.path.getsize(path) > 8e6:
            continue
        with open(path, encoding="utf8", errors="ignore") as f:
            text = f.read()
        for target in re.findall(r'"(res://[^"%{}*]+\.\w+)"', text):
            if ".godot/" not in target and not os.path.exists(os.path.join(game, target[6:])):
                broken.setdefault(target, []).append(os.path.relpath(path, game))
for target, users in sorted(broken.items()):
    print("BROKEN", target, users[:2])
print("broken paths", len(broken))
sys.exit(1 if broken else 0)
