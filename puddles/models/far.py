# Photographs the big trees for the flat ones far away → p_far_color, p_far_normal and far.json
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *
start(int(os.environ.get('SAMPLES', 16)))
import trees
trees.snap_far()
