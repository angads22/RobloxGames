from uitest import *
import time
L=client()
t=time.time()
L.execute(run.here('world.lua'))
print(L.eval('LOG')); print('built in',round(time.time()-t,1),'s')
def x(c,quiet=False):
    r=L.execute('local a, b = xpcall(function() '+c+' end, debug.traceback) if not a then return b end')
    if r: print('FAIL',r[:2500])
    n=L.eval('#ERRORS')
    if n:
        seen={}
        for i in range(1,n+1):
            e=L.eval('ERRORS[%d]'%i)[:1400]; k=e.split('\n')[0]
            seen[k]=seen.get(k,0)+1
            if seen[k]==1: print('ERROR',e)
        print('error counts',seen)
        L.execute('ERRORS = {}')
    return not r and not n
