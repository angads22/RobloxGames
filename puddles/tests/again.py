# a player who got the boat, left before the end of the tutorial and comes back: the boat has to come again
import uitest
from uitest import *
old=uitest.client
def client():
    L=old(); L.execute('STORE.data = {User_1 = {coins = 0, umbrella = "Old", umbrellas = {Old = true}, boats = {Driftwood = true}, isles = {}, bag = {}, done = {gift = true}}}'); return L
uitest.client=client
from bot import *
for k in range(16):
    if not x('STEP(3)') or not L.eval('Guide.active'): break
show('tutorial done')
if L.eval('Guide.active') or not L.eval('Boat.riding'): print('WRONG 1: stuck, the boat never came')
