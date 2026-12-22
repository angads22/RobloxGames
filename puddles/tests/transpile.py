# Luau -> Lua 5.4, just enough for my own build scripts
import re,sys
KEY={'and','break','do','else','elseif','end','false','for','function','if','in','local','nil','not','or','repeat','return','then','true','until','while','continue'}
def lex(s):
    i,n=0,len(s); out=[]
    while i<n:
        c=s[i]
        if c in ' \t\r\n': i+=1; continue
        if s.startswith('--',i):
            m=re.match(r'--\[(=*)\[',s[i:])
            if m: i=s.find(']'+m.group(1)+']',i)+len(m.group(1))+2; continue
            e=s.find('\n',i); i=n if e<0 else e; continue
        m=re.match(r'\[(=*)\[',s[i:])
        if m:
            e=s.find(']'+m.group(1)+']',i)+len(m.group(1))+2; out.append(('str',s[i:e],i,e)); i=e; continue
        if c in '"\'':
            j=i+1
            while s[j]!=c: j+=2 if s[j]=='\\' else 1
            out.append(('str',s[i:j+1],i,j+1)); i=j+1; continue
        m=re.match(r'0[xX][0-9a-fA-F]+|\d+\.?\d*(?:[eE][+-]?\d+)?|\.\d+(?:[eE][+-]?\d+)?',s[i:])
        if m: out.append(('num',m.group(0),i,i+len(m.group(0)))); i+=len(m.group(0)); continue
        m=re.match(r'[A-Za-z_]\w*',s[i:])
        if m: w=m.group(0); out.append(('key' if w in KEY else 'id',w,i,i+len(w))); i+=len(w); continue
        m=re.match(r'\.\.\.|\.\.=|\.\.|==|~=|<=|>=|//=|//|::|[+\-*/%^]=|[-+*/%^#<>=(){}\[\];:,.]',s[i:])
        if not m: raise Exception('odd char %r at %d'%(c,i))
        out.append(('op',m.group(0),i,i+len(m.group(0)))); i+=len(m.group(0))
    return out
BIN={'+','-','*','/','//','%','^','..','==','~=','<','>','<=','>='}
class P:
    def __init__(s,t): s.t=t
    def v(s,k): return s.t[k][1] if k<len(s.t) else ''
    def ty(s,k): return s.t[k][0] if k<len(s.t) else ''
    def match(s,k):
        o=s.v(k); c={'(':')','[':']','{':'}'}[o]; d=0
        while True:
            if s.v(k)==o and s.ty(k)=='op': d+=1
            elif s.v(k)==c and s.ty(k)=='op':
                d-=1
                if d==0: return k+1
            k+=1
    def func(s,k): # k at 'function' -> after its end
        d=0
        while True:
            v,ty=s.v(k),s.ty(k)
            if ty=='key':
                if v in('function','if','do'): d+=1
                elif v=='repeat': d+=1
                elif v in('end','until'):
                    d-=1
                    if d==0: return k+1
            k+=1
    def primary(s,k):
        v,ty=s.v(k),s.ty(k)
        if v in('-','not','#'): return s.primary(k+1)
        if v=='function': return s.func(k)
        if v=='{': return s.match(k)
        if ty in('num','str') or v in('nil','true','false','...'): return k+1
        if v=='(' : k=s.match(k)
        else: k+=1
        while True:
            v=s.v(k)
            if v=='.' or v==':': k+=2
            elif v in('(','[') and s.ty(k)=='op':
                k=s.match(k)
            elif v=='{' or s.ty(k)=='str': k=s.match(k) if v=='{' else k+1
            else: return k
    def expr(s,k):
        k=s.primary(k)
        while (s.ty(k)=='op' and s.v(k) in BIN) or s.v(k) in('and','or'): k=s.primary(k+1)
        return k
    def lstart(s,k): # k = last token of an lvalue -> first token
        while True:
            v=s.v(k)
            if v==']' or v==')':
                o={']':'[',')':'('}[v]; d=0
                while True:
                    if s.v(k)==v: d+=1
                    elif s.v(k)==o:
                        d-=1
                        if d==0: break
                    k-=1
                k-=1
                continue
            if s.v(k-1) in('.',':'): k-=2; continue
            return k
def convert(src):
    t=lex(src); p=P(t); ed=[] # (pos_start,pos_end,text)
    stack=[]; loops=[]; cid=0
    for k,(ty,v,a,b) in enumerate(t):
        if ty=='op' and v in('+=','-=','*=','/=','%=','^=','//=','..='):
            ls=p.lstart(k-1); left=src[t[ls][2]:t[k-1][3]]
            e=p.expr(k+1)
            ed.append((a,b,'= '+left+' '+v[:-1]+' ('))
            ed.append((t[e-1][3],t[e-1][3],')'))
        elif ty=='key' and v=='in':
            j=k+1;d=0
            while not (p.v(j)=='do' and d==0):
                if p.v(j) in('(','{','[') and p.ty(j)=='op': d+=1
                elif p.v(j) in(')','}',']') and p.ty(j)=='op': d-=1
                elif p.v(j) in('function',): j=p.func(j)-1
                j+=1
            ed.append((t[k+1][2],t[k+1][2],'__iter('))
            ed.append((t[j-1][3],t[j-1][3],')'))
        if ty=='key':
            if v in('function','if'): stack.append([v,None])
            elif v in('for','while'): stack.append(['loop?',None])
            elif v=='do':
                if stack and stack[-1][0]=='loop?': stack[-1][0]='loop'
                else: stack.append(['do',None])
            elif v=='repeat': stack.append(['loop',None])
            elif v=='continue':
                for q in reversed(stack):
                    if q[0]=='loop':
                        if not q[1]: cid+=1; q[1]='__c%d'%cid
                        ed.append((a,b,'goto '+q[1])); break
            elif v in('end','until'):
                q=stack.pop()
                if q[1]: ed.append((a,a,'::%s:: '%q[1]))
    ed.sort(key=lambda e:(e[0],e[1]))
    out=[];pos=0
    # inserts at the same position keep their order
    for a,b,x in ed:
        out.append(src[pos:a]); out.append(x); pos=max(pos,b)
    out.append(src[pos:])
    return ''.join(out)
if __name__=='__main__':
    from lupa import lua54
    L=lua54.LuaRuntime()
    for f in sys.argv[1:]:
        c=convert(open(f).read())
        r=L.eval('function(s) local f,e=load(s) return e end')(c)
        print(f.split('/')[-1],'ok' if r is None else r)
