#!/usr/bin/env python3
"""Fetches scripts out of Studio into src/, the other direction of pack.py.

In Studio (edit mode, with tools/studio_jungle.luau loaded): _G.Dump("PuddleGraphics", "PlayerSaves")
Then here: python3 tools/pull.py PuddleGraphics PlayerSaves
The text travels through Studio's own log file. Nothing is written unless the check number fits."""
import base64, glob, os, re, sys
here = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
NEW = {'PuddleGraphics': 'src/client/PuddleGraphics.luau', 'studio_jungle': 'tools/studio_jungle.luau'}

def check(b):
    c = 0
    for x in b: c = (c * 31 + x) % 1000003
    return c

def home(name):
    for p in glob.glob(os.path.join(here, 'src/**/*.luau'), recursive=True) + glob.glob(os.path.join(here, 'tools/*.luau')):
        if re.sub(r'(\.client|\.server)?\.luau$', '', os.path.basename(p)) == name: return p
    return os.path.join(here, NEW[name])

logs = sorted(glob.glob(os.path.expanduser('~/Library/Logs/Roblox/*_Studio_*_last.log')), key=os.path.getmtime)
text = open(logs[-1], encoding='utf-8', errors='replace').read()
for name in sys.argv[1:]:
    parts = {}
    for m in re.finditer(r'@@DUMP %s (\d+) (\d+) (\d+) (\S+) @@END' % re.escape(name), text):
        number, i, n, chunk = m.groups()
        if i == '1': parts = {'number': int(number), 'n': int(n)}
        parts[int(i)] = chunk
    if not parts or any(i not in parts for i in range(1, parts['n'] + 1)): print(name, 'not in the log'); continue
    src = base64.b64decode(''.join(parts[i] for i in range(1, parts['n'] + 1)))
    if check(src) != parts['number']: print(name, 'arrived damaged'); continue
    p = home(name)
    old = open(p, 'rb').read() if os.path.exists(p) else b''
    if old != src: open(p, 'wb').write(src)
    print(name, parts['number'], 'same as before' if old == src else 'written', os.path.relpath(p, here))
