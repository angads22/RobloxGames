# Loads the game's own scripts from ../src into a small stand-in for Roblox. Needs: pip install lupa
import os,glob,sys
HERE=os.path.dirname(os.path.abspath(__file__))+'/'
sys.path.insert(0,HERE)
FILES={os.path.basename(p).split('.')[0]:p for p in glob.glob(HERE+'../src/**/*.luau',recursive=True)}
SKIP={'PuddleSound','PuddleWeather','PuddleRig','SpawnR6','PuddleJungle','PuddleBeasts'} # replaced by simple stand-ins in the tests
REALBODY=os.environ.get('BODY')=='real' # moves.py wants to see the body move, the others don't care
if REALBODY: SKIP.discard('PuddleRig')
MODS=[n for n in FILES if n not in SKIP]
def read(n): return open(FILES[n]).read()
def here(n): return open(HERE+n).read()
