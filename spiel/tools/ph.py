import os as _o; ROOT=_o.path.dirname(_o.path.dirname(_o.path.abspath(__file__)))
# ph.py tex|prop|hdr RES name… : lädt CC0-Material von Poly Haven
import json,sys,os,urllib.request as U,concurrent.futures as F
kind,res=sys.argv[1:3]; base=ROOT+'/.quellen/ph2/'
def get(u):
    r=U.Request(u,headers={'User-Agent':'gamebuild/1.0'}); return U.urlopen(r,timeout=60).read()
def save(u,p):
    os.makedirs(os.path.dirname(p),exist_ok=True)
    if not os.path.exists(p): open(p,'wb').write(get(u))
def one(n):
    j=json.loads(get('https://api.polyhaven.com/files/'+n)); L=[]
    if kind=='tex':
        for a,b in (('Diffuse','d'),('nor_gl','n'),('arm','arm')): L.append((j[a][res]['jpg']['url'],f'{base}tex/{n}_{b}.jpg'))
    elif kind=='hdr': L.append((j['hdri'][res]['hdr']['url'],f'{base}sky/{n}.hdr'))
    else:
        g=j['gltf'][res]['gltf']; L.append((g['url'],f'{base}props/{n}/{n}.gltf'))
        for k,v in g['include'].items(): L.append((v['url'],f'{base}props/{n}/{k}'))
    for u,p in L: save(u,p)
    return n,sum(os.path.getsize(p) for _,p in L)//1024
with F.ThreadPoolExecutor(6) as e:
    for f in [e.submit(one,n) for n in sys.argv[3:]]:
        try: print(*f.result())
        except Exception as x: print('FEHLER',x)
