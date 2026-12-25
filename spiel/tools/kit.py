import os as _o; ROOT=_o.path.dirname(_o.path.dirname(_o.path.abspath(__file__)))
# Neue Waffen aus vorhandenen Teilen und eigenen Drehteilen. kit.py ziel...
import bpy,bmesh,sys,math
from mathutils import Vector,Matrix
G=ROOT+'/assets/guns/'
def cv(p): return Vector((p[0],-p[2],p[1]))
def start(src=None):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    if src: bpy.ops.import_scene.gltf(filepath=G+src+'.glb')
    r=[o for o in bpy.data.objects if o.name.endswith('_root')]
    if r: return r[0]
    o=bpy.data.objects.new('neu_root',None); bpy.context.scene.collection.objects.link(o); return o
def mat(n):
    k='M_PCL_Flat_'+n
    return bpy.data.materials.get(k) or bpy.data.materials.new(k)
def ob(n): return bpy.data.objects.get(n)
def node(root,n,p):
    e=ob(n)
    if not e: e=bpy.data.objects.new(n,None); bpy.context.scene.collection.objects.link(e); e.parent=root
    e.location=cv(p)
class P:
    """Sammelt Formen in Waffenkoordinaten (x rechts, y hoch, -z vorn)."""
    def __init__(s): s.bm=bmesh.new(); s.lay=s.bm.loops.layers.float_color.new('Col'); s.m=[]
    def mi(s,m):
        if m not in s.m: s.m.append(m)
        return s.m.index(m)
    def add(s,verts,faces,m,bev=0,wear=1,seg=3,ang=35,ao=.92):
        b=bmesh.new(); l=b.loops.layers.float_color.new('Col'); v=[b.verts.new(cv(q)) for q in verts]
        for f in faces:
            try: b.faces.new([v[i] for i in f])
            except ValueError: pass
        bmesh.ops.recalc_face_normals(b,faces=b.faces)
        for f in b.faces:
            for q in f.loops: q[l]=(0,ao,0,1)
        if bev:
            es=[e for e in b.edges if e.is_manifold and math.degrees(e.calc_face_angle(0))>ang]
            r=bmesh.ops.bevel(b,geom=es,offset=bev,offset_type='OFFSET',segments=seg,profile=.5,affect='EDGES',clamp_overlap=True,material=-1)
            for f in r['faces']:
                for q in f.loops: q[l]=(wear,ao,0,1)
        k=s.mi(m)
        for f in b.faces: f.material_index=k
        t=bpy.data.meshes.new('t'); b.to_mesh(t); s.bm.from_mesh(t); bpy.data.meshes.remove(t); b.free()
    def box(s,c,d,m='Black',bev=.0015,rx=0,taper=1.0):
        R=Matrix.Rotation(rx,3,'X'); V=[]
        for x in(-1,1):
            for y in(-1,1):
                for z in(-1,1):
                    k=taper if y<0 else 1; V.append(Vector(c)+R@Vector((x*d[0]/2*k,y*d[1]/2,z*d[2]/2*k)))
        s.add(V,[(0,1,3,2),(4,6,7,5),(0,4,5,1),(2,3,7,6),(0,2,6,4),(1,5,7,3)],m,bev)
    def rev(s,prof,m='Grey_Darker',at=(0,0),ax='z',n=32,cap=True,flute=0,fd=0,mid=0,bev=0):
        """prof: [(Lage,Radius)]"""
        V=[];F=[]
        for z,r in prof:
            for i in range(n):
                a=math.tau*i/n; q=r*(1-(fd*max(0,math.cos(a*flute))**3 if flute else 0)); x,y=math.cos(a)*q,math.sin(a)*q
                V.append((at[0]+x,at[1]+y,z) if ax=='z' else (z,at[0]+y,at[1]+x))
        for j in range(len(prof)-1):
            for i in range(n): F.append((j*n+i,j*n+(i+1)%n,j*n+n+(i+1)%n,j*n+n+i))
        if cap: F+= [tuple(range(n)),tuple(range((len(prof)-1)*n,len(prof)*n))]
        s.add(V,F,m,bev or .0006,1,2,40)
    def tube(s,a,b,r,m='Black',n=14):
        a,b=Vector(a),Vector(b); d=(b-a).normalized(); u=d.orthogonal().normalized(); v=d.cross(u); V=[]
        for p in(a,b):
            for i in range(n): t=math.tau*i/n; V.append(p+(u*math.cos(t)+v*math.sin(t))*r)
        s.add(V,[(i,(i+1)%n,n+(i+1)%n,n+i) for i in range(n)]+[tuple(range(n)),tuple(range(n,2*n))],m,min(r*.3,.0012))
    def sweep(s,pts,m,n=20):
        """pts: (Mitte y,z, halbe Breite x, halbe Tiefe, Neigung)"""
        V=[]
        for y,z,w,d,t in pts:
            for i in range(n):
                a=math.tau*i/n; c,q=math.cos(a),math.sin(a); e=.75
                x=math.copysign(abs(c)**e,c)*w; h=math.copysign(abs(q)**e,q)*d
                V.append((x,y+h*math.sin(t),z+h*math.cos(t)))
        k=len(pts); s.add(V,[(j*n+i,j*n+(i+1)%n,j*n+n+(i+1)%n,j*n+n+i) for j in range(k-1) for i in range(n)]+[tuple(range(n)),tuple(range((k-1)*n,k*n))],m,.0015,0,2,50)
    def done(s,root,name,at=(0,0,0)):
        s.bm.transform(Matrix.Translation(-cv(at))); me=bpy.data.meshes.new(name); s.bm.to_mesh(me)
        for m in s.m: me.materials.append(mat(m))
        for f in me.polygons: f.use_smooth=True
        o=bpy.data.objects.new(name,me); bpy.context.scene.collection.objects.link(o); o.parent=root; o.location=cv(at)
        w=o.modifiers.new('wn','WEIGHTED_NORMAL'); w.keep_sharp=False; w.weight=100
        me.color_attributes.active_color=me.color_attributes['Col']; return o
def drop(*n):
    for q in n:
        if ob(q): bpy.data.objects.remove(ob(q))
def paint(a,b,only=None):
    for o in bpy.data.objects:
        if o.type=='MESH' and (only is None or o.name in only):
            for i,m in enumerate(o.data.materials):
                if m and m.name=='M_PCL_Flat_'+a: o.data.materials[i]=mat(b)
def out(n,root):
    root.name=n+'_root'
    for m in bpy.data.meshes:
        if 'Col' in m.color_attributes: m.color_attributes.active_color=m.color_attributes['Col']; m.color_attributes.render_color_index=list(m.color_attributes).index(m.color_attributes['Col']) if 0 else 0
    bpy.ops.export_scene.gltf(filepath=G+n+'.glb',export_format='GLB',export_apply=True,export_vertex_color='ACTIVE',export_all_vertex_colors=False,export_yup=True,export_animations=False)
    print('OK',n)
def brake(p,z,y,r,m='Grey_Darker'):
    p.rev([(z+.004,r*.9),(z,r),(z-.012,r),(z-.013,r*.72),(z-.019,r*.72),(z-.020,r),(z-.028,r),(z-.029,r*.72),(z-.035,r*.72),(z-.036,r),(z-.05,r*.96)],m,(0,y))
def bipod(p,z,y,L=.17):
    p.box((0,y-.012,z),(.036,.016,.022),'Black_Lighter',.002)
    for s in(-1,1):
        a=(s*.014,y-.018,z); b=(s*.022,y-.024,z-L*.62); c=(s*.024,y-.026,z-L)
        p.tube(a,b,.0052,'Black_Lighter'); p.tube(b,c,.0038,'Grey_Dark'); p.box((s*.024,y-.027,z-L-.004),(.012,.011,.016),'Black',.003)
def lmg_w():
    r=start('Rifle_Battle_West'); y=.012; p=P()
    # Schwerer Lauf mit Kühlrippen und Hitzeschild
    pr=[(-.30,.0135)]
    for i in range(9): z=-.372-i*.011; pr+=[(z,.0125),(z-.001,.0158),(z-.006,.0158),(z-.007,.0125)]
    pr+=[(-.475,.0118),(-.545,.0108)]; p.rev(pr,'Grey_Darker',(0,y)); brake(p,-.545,y,.0145)
    p.tube((0,y-.021,-.30),(0,y-.021,-.455),.0072,'Black_Lighter'); p.box((0,y-.010,-.455),(.024,.034,.018),'Black',.002)
    for i in range(7):                                             # Hitzeschild mit Schlitzen
        z=-.378-i*.0135; p.box((0,y+.0215,z),(.030,.0045,.0085),'Black',.0012)
    for s in(-1,1): p.box((s*.0135,y+.0195,-.418),(.004,.006,.095),'Black',.0012)
    bipod(p,-.44,y-.012,.15)
    # Tragegriff
    p.tube((-.010,.045,-.215),(-.034,.098,-.215),.0045,'Black_Lighter'); p.tube((-.010,.045,-.125),(-.034,.098,-.125),.0045,'Black_Lighter'); p.tube((-.034,.099,-.222),(-.034,.099,-.118),.0095,'Black')
    # Zuführdeckel
    p.box((0,.040,-.030),(.050,.026,.135),'Black_Lighter',.004); p.box((-.034,.012,-.010),(.026,.012,.075),'Black',.003)
    p.done(r,'Schwerer Lauf')
    drop('Magazine','Front Sights'); p=P()
    p.box((-.006,-.094,-.008),(.072,.105,.138),'Black',.010); p.box((-.006,-.045,-.008),(.076,.012,.142),'Black_Lighter',.003)
    for z in(-.05,.034): p.box((-.006,-.096,z),(.0745,.096,.012),'Black_Lighter',.002)
    for i in range(6):                                             # Gurt
        a=i/5; x=-.050+.018*math.cos(a*2.2)-.004; yy=-.040+a*.056
        p.tube((x+.001,yy,-.043),(x,yy,.004),.0052,'Yellow.Brass'); p.tube((x+.001,yy,-.062),(x+.001,yy,-.043),.0030,'Brown.Bole'); p.box((x-.004,yy,-.018),(.004,.0085,.018),'Black_Lighter',.001)
    p.done(r,'Magazine',(0,-.005,-.01)); node(r,'Attach_Muzzle',(0,y,-.595)); node(r,'Attach_Rail.Bottom',(0,-.013,-.235)); out('LMG_West',r)
def lmg_e():
    r=start('Rifle_Assault_East'); y=.006; p=P()
    p.rev([(-.26,.0122),(-.285,.0122),(-.287,.0098),(-.50,.0090)],'Grey_Darker',(0,y)); brake(p,-.50,y,.0118)
    p.tube((0,y+.022,-.255),(0,y+.022,-.355),.0072,'Black_Lighter'); p.box((0,y+.010,-.352),(.021,.034,.022),'Black',.002)
    p.box((0,y+.008,-.462),(.016,.022,.018),'Black',.002); p.box((0,y+.032,-.462),(.003,.034,.004),'Black',.0007)
    for s in(-1,1): p.box((s*.008,y+.030,-.462),(.002,.032,.012),'Black',.0007)
    bipod(p,-.425,y,.16); p.done(r,'Schwerer Lauf')
    drop('Magazine'); p=P(); c=(-.118,-.030)
    p.rev([(-.026,.030),(-.030,.050),(-.029,.058),(-.024,.0615),(-.008,.0625),(-.006,.0605),(.006,.0605),(.008,.0625),(.024,.0615),(.029,.058),(.030,.050),(.026,.030)],'Black',c,'x',48)
    p.rev([(-.0325,.012),(-.0335,.018),(-.028,.022)],'Grey_Darker',c,'x',28); p.rev([(.028,.022),(.0335,.018),(.0325,.012)],'Grey_Darker',c,'x',28)
    for i in range(8):
        a=math.tau*i/8
        for s in(-1,1): p.box((s*.0298,c[0]+math.sin(a)*.040,c[1]+math.cos(a)*.040),(.003,.006,.020),'Black_Lighter',.001,rx=-a)
    p.box((0,-.046,-.018),(.024,.062,.054),'Black',.004,rx=.12); p.done(r,'Magazine',(0,-.031,.002))
    node(r,'Attach_Muzzle',(0,y,-.55)); out('LMG_East',r)
def burst():
    r=start('Rifle_Assault_West'); y=.0165; p=P()
    pr=[(-.108,.0265)]
    for i in range(11): z=-.112-i*.0155; pr+=[(z,.0275),(z-.0105,.0275-.00015*i),(z-.0115,.0252-.00015*i),(z-.0145,.0252-.00015*i)]
    pr+=[(-.288,.026),(-.292,.021)]; p.rev(pr,'Black',(0,y-.002),n=36)
    p.rev([(-.27,.0098),(-.372,.0092),(-.374,.0080),(-.415,.0078)],'Grey_Darker',(0,y)); p.rev([(-.413,.0092),(-.416,.0112),(-.448,.0112),(-.453,.0095)],'Black_Lighter',(0,y),flute=6,fd=.12,n=48)
    p.box((0,y+.010,-.338),(.018,.030,.020),'Black',.003); p.done(r,'Langer Lauf')
    drop('Front Sights'); node(r,'Attach_Muzzle',(0,y,-.452)); node(r,'Attach_Rail.SideRight',(.0265,y,-.2)); node(r,'Attach_Rail.SideLeft',(-.0265,y,-.2)); node(r,'Attach_Rail.Bottom',(0,-.0125,-.20)); out('Rifle_Burst_West',r)
def dmr():
    r=start('Rifle_Battle_West'); y=.012; p=P()
    p.rev([(-.36,.0125),(-.385,.0125),(-.387,.0100),(-.515,.0092)],'Grey_Darker',(0,y),flute=8,fd=.09,n=48); brake(p,-.515,y,.0135)
    p.box((0,.052,.295),(.030,.022,.125),'Tan',.006); p.box((0,.036,.295),(.010,.022,.05),'Black_Lighter',.002)   # Wangenauflage
    p.box((0,-.105,.33),(.026,.012,.05),'Black',.003); p.done(r,'Lauf und Auflage')
    paint('Black','Tan',['Body','Stock']); drop('Front Sights','Rear Sights'); node(r,'Attach_Muzzle',(0,y,-.565)); node(r,'Attach_Scope',(0,.052,.035)); out('Rifle_Marksman_West',r)
def sd():
    r=start('SMG_Full_East'); m=ob('Attach_Muzzle'); a=m.location; y=a.z; z=-a.y; p=P()
    L=.165; z0=z+.030
    p.rev([(z0,.0165),(z0-.004,.0205),(z0-.020,.0212),(z0-.021,.0198),(z0-.150,.0198),(z0-.151,.0212),(z0-.158,.0212),(z0-L,.0185)],'Black',(0,y),n=40)
    for i in range(5):
        q=z0-.034-i*.021; p.rev([(q,.0195),(q-.0005,.0206),(q-.010,.0206),(q-.0105,.0195)],'Black_Lighter',(0,y),n=40)
    p.rev([(z0-L+.001,.0085),(z0-L-.0012,.0082)],'Grey_Dark',(0,y),n=24); p.done(r,'Integrierter Dämpfer'); node(r,'Attach_Muzzle',(0,y,z0-L)); out('SMG_Silent_East',r)
def revolver():
    r=start(); p=P(); y=.024
    # Lauf mit Schiene, Unterlauf und Ausstoßerstange
    p.rev([(-.052,.0112),(-.215,.0106),(-.2175,.0085)],'Grey_Darker',(0,y),n=36); p.box((0,y+.0125,-.134),(.0085,.010,.160),'Grey_Darker',.0014)
    for i in range(5): p.box((0,y+.0125,-.085-i*.026),(.0092,.0042,.014),'Black',.0014)
    p.rev([(-.052,.0088),(-.200,.0085),(-.213,.0045)],'Grey_Darker',(0,y-.0165),n=28); p.box((0,y-.008,-.132),(.012,.018,.156),'Grey_Darker',.003)
    p.rev([(-.2172,.0062),(-.2178,.0058)],'Black',(0,y),n=24); p.box((0,y+.024,-.203),(.0032,.0145,.020),'Black',.0012)
    # Rahmen
    p.box((0,y-.002,-.048),(.021,.052,.014),'Grey_Darker',.003); p.box((0,y-.002,.014),(.023,.056,.026),'Grey_Darker',.005); p.box((0,y-.0265,-.018),(.021,.010,.062),'Grey_Darker',.003)
    p.box((0,y-.018,.034),(.021,.030,.026),'Grey_Darker',.006,rx=-.45)
    # Griff aus Nussholz
    p.sweep([(.008,.036,.0125,.016,.35),(-.012,.042,.0145,.019,.35),(-.034,.052,.0155,.0195,.32),(-.058,.063,.0150,.020,.28),(-.080,.073,.0165,.0225,.22),(-.092,.078,.0165,.0225,.18),(-.097,.079,.013,.018,.16)],'Brown.Chestnut')
    # Abzugbügel
    N=18; prev=None
    for i in range(N+1):
        a=math.pi*(1.02*i/N); q=(0,y-.029-math.sin(a)*.030,-.012-math.cos(a)*.029)
        if prev: p.tube(prev,q,.0032,'Grey_Darker',10)
        prev=q
    p.done(r,'Body')
    p=P(); p.box((0,y+.0275,-.014),(.0105,.0075,.090),'Grey_Darker',.0016); p.box((-.0042,y+.034,.024),(.0032,.0085,.008),'Black',.0008); p.box((.0042,y+.034,.024),(.0032,.0085,.008),'Black',.0008); p.done(r,'Topstrap')
    p=P(); p.rev([(-.040,.0165),(-.0385,.0192),(-.028,.0196),(-.001,.0196),(.000,.0185)],'Grey_Dark',(0,y-.004),n=72,flute=6,fd=.10)
    for i in range(6): a=math.tau*(i+.5)/6; p.rev([(-.0400,.0056),(-.0406,.0053)],'Black',(math.cos(a)*.0118,y-.004+math.sin(a)*.0118),n=16)
    p.done(r,'Cylinder',(0,y-.004,-.02))
    p=P(); p.box((0,y+.012,.034),(.0062,.030,.011),'Grey_Dark',.002,rx=.5); p.box((0,y+.0225,.043),(.0085,.0060,.015),'Black',.0018,rx=.35); p.done(r,'Hammer',(0,y,.03))
    t=(0,-.009,-.006); p=P(); p.sweep([(t[1]+.003,t[2]+.002,.0028,.0042,0),(t[1]-.009,t[2]-.0005,.0028,.0036,0),(t[1]-.020,t[2]-.0045,.0026,.0030,0),(t[1]-.025,t[2]-.0075,.0022,.0022,0)],'Grey_Dark',12); p.done(r,'Trigger',t)
    node(r,'Attach_Muzzle',(0,y,-.218)); node(r,'Attach_Scope',(0,y+.0312,-.02)); node(r,'Attach_Rail.Bottom',(0,y-.0255,-.13)); out('Pistol_Revolver_West',r)
def gl():
    r=start(); p=P(); y=.022
    p.rev([(-.02,.0275),(-.022,.0295),(-.052,.0295),(-.054,.0262),(-.290,.0262),(-.292,.0290),(-.318,.0290),(-.322,.0265)],'Black_Lighter',(0,y),n=48)
    p.rev([(-.3215,.0215),(-.3226,.0210)],'Black',(0,y),n=40)
    for i in range(9): p.rev([(-.120-i*.014,.0268),(-.121-i*.014,.0300),(-.129-i*.014,.0300),(-.130-i*.014,.0268)],'Black',(0,y),n=40)
    p.box((0,y+.030,-.165),(.021,.008,.20),'Black',.0015)
    for i in range(15): p.box((0,y+.0352,-.075-i*.0125),(.021,.004,.0062),'Black',.001)
    p.box((0,.012,.036),(.046,.074,.125),'Black',.009); p.box((0,.004,.036),(.050,.034,.090),'Black_Lighter',.004); p.box((0,y+.030,.030),(.021,.012,.10),'Black',.002); p.tube((-.026,-.012,-.012),(.026,-.012,-.012),.0075,'Grey_Dark')
    p.sweep([(-.020,.086,.0140,.020,.35),(-.045,.093,.0155,.0205,.33),(-.072,.103,.0155,.021,.30),(-.098,.114,.0165,.0225,.25),(-.112,.118,.0145,.020,.2)],'Black')
    N=16; prev=None
    for i in range(N+1):
        a=math.pi*i/N; q=(0,-.028-math.sin(a)*.026,.052-math.cos(a)*.028)
        if prev: p.tube(prev,q,.0036,'Black',10)
        prev=q
    p.tube((0,.022,.09),(0,.022,.225),.0125,'Black_Lighter',22); p.box((0,-.020,.265),(.036,.125,.030),'Black',.008); p.box((0,.016,.215),(.032,.044,.085),'Black',.008); p.box((0,-.020,.283),(.034,.120,.012),'Asphalt',.004)
    p.done(r,'Body')
    t=(0,-.024,.062); p=P(); p.sweep([(t[1]+.003,t[2]+.002,.003,.0045,0),(t[1]-.009,t[2]-.0005,.003,.0038,0),(t[1]-.021,t[2]-.005,.0026,.003,0)],'Grey_Dark',12); p.done(r,'Trigger',t)
    node(r,'Attach_Muzzle',(0,y,-.324)); node(r,'Attach_Rail.Bottom',(0,y-.030,-.185)); node(r,'Attach_Rail.SideRight',(.030,y,-.20)); node(r,'Attach_Scope',(0,y+.0372,.0)); out('Launcher_West',r)
for f in sys.argv[1:]: globals()[f]()
