# Loads the game's own scripts from ../src into a small stand-in for Roblox. Needs: pip install lupa
import os,glob,sys
HERE=os.path.dirname(os.path.abspath(__file__))+'/'
sys.path.insert(0,HERE)
FILES={os.path.basename(p).split('.')[0]:p for p in glob.glob(HERE+'../src/**/*.luau',recursive=True)}
# try a changed or a new script without touching src: PUDDLES_OVERRIDE="PuddleWind=/some/PuddleWind.luau,PuddleLooks=/some/PuddleLooks.luau"
for e in filter(None,os.environ.get('PUDDLES_OVERRIDE','').split(',')): n,p=e.split('=',1); FILES[n]=p
SKIP={'PuddleSound','PuddleWeather','PuddleRig','SpawnR6'} # replaced by simple stand-ins in the tests
MODS=[n for n in FILES if n not in SKIP]
def read(n): return open(FILES[n]).read()
def here(n): return open(HERE+n).read()
