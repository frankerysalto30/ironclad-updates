# ausschluss.py [merken] : findet geänderte Dateien, die nie beim Spieler ankommen würden.
# Das Update-Paket lässt alles weg, was schon im Grundpaket der Spieler steckt (exclude_filter der Vorlage "Start").
# grundpaket.txt hält die Prüfsummen dieser Dateien fest. "merken" schreibt sie neu und ist nur nach einem neuen Grundpaket richtig.
import fnmatch,hashlib,os,re,sys
os.chdir(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))); LISTE='tools/grundpaket.txt'
s=open('export_presets.cfg').read(); p=s[s.index('name="Start"'):]; F=[x for x in re.search(r'exclude_filter="([^"]*)"',p)[1].split(',') if x.startswith('assets/')]
ist={}
for d,_,n in os.walk('assets'):
    for x in n:
        f=os.path.join(d,x).replace(os.sep,'/')
        if not f.endswith('.import') and any(fnmatch.fnmatch(f,m) for m in F): ist[f]=hashlib.sha256(open(f,'rb').read()).hexdigest()
if sys.argv[1:]==['merken']: open(LISTE,'w').write(''.join(f'{h}  {f}\n' for f,h in sorted(ist.items()))); print(len(ist),'Dateien gemerkt'); sys.exit()
soll={l[66:].rstrip('\n'):l[:64] for l in open(LISTE)}
bad=[('geändert' if f in soll else 'neu')+': '+f for f,h in sorted(ist.items()) if soll.get(f)!=h]+['gelöscht: '+f for f in soll if f not in ist]
print('\n'.join(bad)); sys.exit(bool(bad))
