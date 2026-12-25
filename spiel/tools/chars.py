import os as _o; ROOT=_o.path.dirname(_o.path.dirname(_o.path.abspath(__file__)))
import bpy,sys,math,json
from mathutils import Matrix,Vector,Quaternion
A=ROOT+'/.quellen/rb/Assets/'; OUT=ROOT+'/assets/chars/'
def clear(): bpy.ops.wm.read_factory_settings(use_empty=True)
def keepbone(n):
    if ' Finger' in n or 'Clavicle' in n or 'Arm' in n or 'arm' in n: return True
    return n in ['Bip01 '+x for x in ('Pelvis','Spine','Spine1','Spine2','Neck','Head','L Hand','R Hand','L Thigh','R Thigh','L Calf','R Calf','L Foot','R Foot','L Toe0','R Toe0')]
def load(name):
    clear(); bpy.ops.import_scene.fbx(filepath=A+f'Avatars/Professions/{name}/Export/{name}.fbx')
    arm=bpy.data.objects['Bip01']; me=[o for o in bpy.data.objects if o.type=='MESH']
    arm.animation_data_clear()
    for o in me:
        o.data.materials.clear if False else None
    for pb in arm.pose.bones: pb.matrix_basis=Matrix()
    for o in list(bpy.data.objects):
        if o.type=='EMPTY': bpy.data.objects.remove(o)
    # apply transforms
    bpy.context.view_layer.update()
    mw={o:o.matrix_world.copy() for o in me}; am=arm.matrix_world.copy()
    for o in me:
        o.parent=None; o.data.transform(mw[o]); o.matrix_world=Matrix()
    arm.data.transform(am); arm.matrix_world=Matrix()
    # merge face bones
    for o in me:
        vgs=o.vertex_groups; drop={}
        for vg in vgs:
            if vg.name in arm.data.bones and not keepbone(vg.name):
                b=arm.data.bones[vg.name]
                while not keepbone(b.name): b=b.parent
                drop[vg.index]=b.name
        for v in o.data.vertices:
            add={}
            for g in v.groups:
                if g.group in drop: add[drop[g.group]]=add.get(drop[g.group],0)+g.weight
            for n,w in add.items(): (vgs.get(n) or vgs.new(name=n)).add([v.index],w,'ADD')
        for n in [vgs[i].name for i in drop]: vgs.remove(vgs[n])
    bpy.context.view_layer.objects.active=arm
    bpy.ops.object.mode_set(mode='EDIT')
    for b in list(arm.data.edit_bones):
        if not keepbone(b.name): arm.data.edit_bones.remove(b)
        
    bpy.ops.object.mode_set(mode='OBJECT')
    for o in me:
        o.parent=arm
        for m in o.data.materials:
            m.node_tree.nodes.clear()
    return arm,me
def export(f,**k):
    bpy.ops.export_scene.gltf(filepath=f,export_format='GLB',export_yup=True,export_image_format='NONE',export_tangents=False,export_def_bones=False,**k)
if sys.argv[1]=='char':
    n=sys.argv[2]; arm,me=load(n); 
    print(n,[ (o.name,len(o.data.polygons),[m.name for m in o.data.materials]) for o in me], [min((o.matrix_world@v.co)[2] for v in o.data.vertices) for o in me])
    export(OUT+n+'.glb',export_animations=False)
elif sys.argv[1]=='arms':
    arm,me=load('Military_Male_04'); o=me[0]; import bmesh
    names={g.index:g.name for g in o.vertex_groups}
    ok=lambda s:any(x in s for x in ('Forearm','Hand','Finger','UpperArm'))
    bm=bmesh.new(); bm.from_mesh(o.data); dl=bm.verts.layers.deform.active
    bad=[f for f in bm.faces if any(sum(w for g,w in v[dl].items() if ok(names[g]))<.6 for v in f.verts)]
    bmesh.ops.delete(bm,geom=bad,context='FACES')
    ids={g.name:g.index for g in o.vertex_groups}
    for v in bm.verts:
        d=v[dl]; side='L' if v.co.x>0 else 'R'; ext=sum(w for g,w in d.items() if not ok(names[g]))
        for g in [g for g in d.keys() if not ok(names[g])]: del d[g]
        if ext>0: k=ids[f'Bip01 {side} UpperArm']; d[k]=d.get(k,0)+ext
    bmesh.ops.subdivide_edges(bm,edges=bm.edges,cuts=1,use_grid_fill=True,smooth=0.6)
    bm.to_mesh(o.data)
    for f in o.data.polygons:f.use_smooth=True
    print('arms',len(o.data.polygons)); export(OUT+'arms.glb',export_animations=False)
else:
    tab=[('idle','static/m_idle_neutral_01',1,120,0),('crouch','static/m_crouch_idle',1,90,0),('walk','xy/m_walk_fast_01',1,None,1),('walk_slow','xy/m_walk_neutral_01',1,None,1),('run','xy/m_run_neutral_01',1,None,1),('sprint','xy/m_run_fast_01',1,None,1)]
    data={}
    for nm,f,s,e,loop in tab:
        clear(); bpy.ops.import_scene.fbx(filepath=A+'Animations/all_animations_max_motextr_'+f+'.max.fbx')
        a=bpy.data.objects['Bip01']; sc=bpy.context.scene
        e=e or int(a.animation_data.action.frame_range[1]); fr=[]
        for i in range(s,e+1):
            sc.frame_set(i); mw=a.matrix_world
            fr.append({pb.name:(mw@pb.matrix) for pb in a.pose.bones if keepbone(pb.name)})
        data[nm]=[{k:(m.to_translation(),m.to_quaternion()) for k,m in x.items()} for x in fr]
    arm,me=load('Military_Male_04')
    for o in me: bpy.data.objects.remove(o)
    par={b.name:(b.parent.name if b.parent else None) for b in arm.data.bones}
    rest={b.name:b.matrix_local.copy() for b in arm.data.bones}
    order=[b.name for b in arm.data.bones]
    sc=bpy.context.scene; sc.render.fps=30
    arm.animation_data_create()
    for nm,fr in data.items():
        p0=fr[0]['Bip01 Pelvis'][0]; p1=fr[-1]['Bip01 Pelvis'][0]; N=len(fr)
        mv=nm in('walk','walk_slow','run','sprint')
        d=(p1-p0) if mv else Vector((0,0,0)); d.z=0
        print(nm,N,'move',tuple(p1-p0),'speed',d.length/((N-1)/30))
        act=bpy.data.actions.new(nm); arm.animation_data.action=act
        last={}
        for i,x in enumerate(fr):
            for pb in arm.pose.bones:
                n=pb.name; pb.rotation_mode='QUATERNION'
                if n not in x: continue
                q=x[n][1]; pr=par[n]
                if pr: lq=x[pr][1].inverted()@q; rl=(rest[pr].inverted()@rest[n]).to_quaternion()
                else: lq=q; rl=rest[n].to_quaternion()
                bq=rl.inverted()@lq
                if n in last and last[n].dot(bq)<0: bq=-bq
                last[n]=bq; pb.rotation_quaternion=bq; pb.keyframe_insert('rotation_quaternion',frame=i)
                if not pr:
                    t=x[n][0]-d*(i/(N-1)); t=Vector((t.x-(p0.x if mv or True else 0),t.y-p0.y,t.z))
                    r=rest[n]; pb.location=r.to_quaternion().inverted()@(t-r.to_translation()); pb.keyframe_insert('location',frame=i)
        tr=arm.animation_data.nla_tracks.new(); tr.name=nm; tr.strips.new(nm,0,act); 
    arm.animation_data.action=None
    export(OUT+'anims.glb',export_animations=True,export_animation_mode='NLA_TRACKS',export_optimize_animation_size=True)
