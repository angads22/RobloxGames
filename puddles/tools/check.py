"""Are the scripts in Studio the same as in git?
python3 tools/check.py             shows the check numbers of the files here
python3 tools/check.py studio.txt  compares them with what studio_checks.luau printed"""
import glob, os, re, sys

HERE = os.path.dirname(os.path.abspath(__file__))

def check(data):
    c = 0
    for b in data:
        c = (c * 31 + b) % 1000003
    return c

files = {os.path.basename(p).split('.')[0]: p for p in glob.glob(HERE + '/../src/**/*.luau', recursive=True)}
git = {name: check(open(p, 'rb').read()) for name, p in files.items()}
if len(sys.argv) < 2:
    for name in sorted(git):
        print(name, git[name])
    sys.exit()
studio = {m.group(1): int(m.group(2)) for m in re.finditer(r'(\w+) (\d+)\s*$', open(sys.argv[1]).read(), re.M)}
bad = 0
for name in sorted(set(git) | set(studio)):
    if git.get(name) != studio.get(name):
        bad += 1
        print(name + ':', 'not in git' if name not in git else 'not in Studio' if name not in studio else 'different')
print('all %d scripts are the same' % len(git) if not bad else '%d scripts differ' % bad)
sys.exit(1 if bad else 0)
