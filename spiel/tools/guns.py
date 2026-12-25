import bpy,bmesh,sys,math,random,os
from mathutils import Vector
from mathutils.bvhtree import BVHTree
src,dst=sys.argv[1:3]
rng=random.Random(1)
dirs=[]
while len(dirs)<48:
    v=Vector((rng.uniform(-1,1),rng.uniform(-1,1),rng.uniform(-1,1)))
    if .05<v.length<1: dirs.append(v.normalized())
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)
arm=next((o for o in bpy.data.objects if o.type=='ARMATURE'),None)
meshes=[o for o in bpy.data.objects if o.type=='MESH' and not o.name.startswith('Icosphere')]
name=os.path.basename(src)[:-4]
root=bpy.data.objects.new(name+"_root",None); bpy.context.scene.collection.objects.link(root)
parts={}
for o in meshes:
    me=o.data; mw=o.matrix_world.copy()
    bm=bmesh.new(); bm.from_mesh(me); bm.transform(mw)
    bmesh.ops.remove_doubles(bm,verts=bm.verts,dist=1e-6)
    dl=bm.verts.layers.deform.active; names={g.index:g.name for g in o.vertex_groups}
    # islands -> part
    fgroup={}
    for f in bm.faces:
        c={}
        for v in f.verts:
            if dl:
                for gi,w in v[dl].items(): c[gi]=c.get(gi,0)+w
        fgroup[f.index]=names[max(c,key=c.get)] if c else 'Body'
    me2=o.data
    for p in sorted(set(fgroup.values())):
        b2=bm.copy(); b2.faces.ensure_lookup_table()
        bmesh.ops.delete(b2,geom=[f for f in b2.faces if fgroup[f.index]!=p],context='FACES')
        parts[p]=(b2,[m for m in me2.materials])
    bm.free()
def bev(bm,w):
    bmesh.ops.dissolve_degenerate(bm,edges=bm.edges,dist=1e-6)
    bmesh.ops.recalc_face_normals(bm,faces=bm.faces)
    es=[e for e in bm.edges if e.is_manifold and math.degrees(e.calc_face_angle(0))>38]
    lay=bm.loops.layers.float_color.new('Col')
    for f in bm.faces:
        for l in f.loops: l[lay]=(0,1,0,1)
    r=bmesh.ops.bevel(bm,geom=es,offset=w,offset_type='OFFSET',segments=1,profile=.5,affect='EDGES',clamp_overlap=True,material=-1)
    for f in r['faces']:
        for l in f.loops: l[lay]=(1,1,0,1)
    return lay
for p,(b,_) in parts.items(): parts[p]=(b,_,bev(b,.0007))
allbm=bmesh.new()
trees=[BVHTree.FromBMesh(b) for b,_,_ in parts.values()]
def ao(co,n):
    hit=0;tot=0
    for d in dirs:
        if d.dot(n)<0.1: continue
        tot+=1
        best=1e9
        for t in trees:
            h=t.ray_cast(co+n*.0006+d*.0004,d,.05)
            if h[0] is not None: best=min(best,h[3])
        if best<.05: hit+=1-best/.05
    return 1-hit/max(tot,1)
tris=0
for p,(b,mats,lay) in parts.items():
    for v in b.verts:
        if not v.link_faces: continue
        n=Vector((0,0,0))
        for f in v.link_faces: n+=f.normal*f.calc_area()
        if n.length<1e-12: continue
        a=ao(v.co,n.normalized())
        for l in v.link_loops:
            c=l[lay]; l[lay]=(c[0],a,0,1)
    piv=Vector((0,0,0))
    if arm and p in arm.data.bones: piv=arm.matrix_world@arm.data.bones[p].head_local
    b.transform(__import__('mathutils').Matrix.Translation(-piv))
    m=bpy.data.meshes.new(p); b.to_mesh(m); 
    for mt in mats: m.materials.append(mt)
    for f in m.polygons: f.use_smooth=True
    ob=bpy.data.objects.new(p,m); bpy.context.scene.collection.objects.link(ob); ob.location=piv; ob.parent=root
    for vg in list(ob.vertex_groups): ob.vertex_groups.remove(vg)
    md=ob.modifiers.new('wn','WEIGHTED_NORMAL'); md.keep_sharp=False; md.weight=100
    m.color_attributes.active_color=m.color_attributes['Col']
    m.color_attributes.render_color_index=0
    tris+=len(m.loop_triangles) or len(m.polygons)
if arm:
    for bn in arm.data.bones:
        if bn.name.startswith('Attach') or bn.name not in parts:
            e=bpy.data.objects.new(bn.name,None); bpy.context.scene.collection.objects.link(e); e.location=arm.matrix_world@bn.head_local; e.parent=root
for o in meshes+[o for o in bpy.data.objects if o.name.startswith('Icosphere')]: bpy.data.objects.remove(o)
if arm: bpy.data.objects.remove(arm)
bpy.ops.export_scene.gltf(filepath=dst,export_format='GLB',export_apply=True,export_vertex_color='ACTIVE',export_all_vertex_colors=False,export_yup=True,export_animations=False)
print("OK",name,tris,list(parts))
