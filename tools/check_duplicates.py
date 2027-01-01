"""Fails when the game holds identical functions (6 lines or more) or identical files. Usage: python check_duplicates.py <game folder>"""
import collections, hashlib, os, re, sys

game = sys.argv[1]
functions, files = collections.defaultdict(list), collections.defaultdict(list)
for root, folders, names in os.walk(game):
    folders[:] = [f for f in folders if f not in (".godot", ".git")]
    for name in names:
        path = os.path.join(root, name)
        short = os.path.relpath(path, game).replace("\\", "/")
        if name.endswith((".uid", ".import")) or not os.path.getsize(path):
            continue
        with open(path, "rb") as f:
            data = f.read()
        files[hashlib.sha256(data).hexdigest()].append(short)
        if not name.endswith(".gd"):
            continue
        lines = data.decode("utf8").replace("\r\n", "\n").split("\n")
        i = 0
        while i < len(lines):
            m = re.match(r"(?:static )?func (\w+)", lines[i])
            if not m:
                i += 1
                continue
            j = i + 1
            while j < len(lines) and (not lines[j].strip() or lines[j][0] in "\t )"):
                j += 1
            body = [l.split("#")[0].strip() for l in lines[i:j]]
            body = [l for l in body if l]
            if len(body) >= 6:
                functions["\n".join(body)].append(f"{short}:{i + 1} {m[1]}")
            i = j
repeated = [v for d in (functions, files) for v in d.values() if len(v) > 1]
for v in repeated:
    print("REPEATED", " = ".join(v))
print("repeated", len(repeated))
sys.exit(1 if repeated else 0)
