import os as _o; ROOT=_o.path.dirname(_o.path.dirname(_o.path.abspath(__file__)))
from PIL import Image,ImageDraw,ImageFilter; import numpy as np,glob,os,sys
from concurrent.futures import ProcessPoolExecutor
A=ROOT+'/.quellen/rb/Assets/Avatars/Professions/'; O=ROOT+'/assets/chars/tex/'; os.makedirs(O,exist_ok=True)
def do(f):
    b=os.path.basename(f)[:-4].replace('_acu',''); im=Image.open(f).convert('RGB'); pre,part,k=b.split('_')[0],'_'.join(b.split('_')[1:-1]),b.split('_')[-1]
    if 'opacity' in b or 'knife' in b: return
    s=2048 if (pre=='sm005' and part=='body') else 1024
    if k=='color':
        if b=='m158_body_color':
            w,h=im.size; px=im.load()
            for (x0,y0,x1,y1) in ((.42,.25,.57,.32),(.385,.42,.50,.48)):
                box=(int(x0*w),int(y0*h),int(x1*w),int(y1*h)); src=im.crop(box); a=np.asarray(src).astype(int)
                m=(a[...,0]-a[...,2]>22); m=np.asarray(Image.fromarray((m*255).astype('u1')).filter(ImageFilter.MaxFilter(15)).filter(ImageFilter.GaussianBlur(3)))
                im.paste(Image.new('RGB',src.size,(38,38,38)),box[:2],Image.fromarray(m))
        im=im.resize((s,s),3); a=np.asarray(im).astype('f4')/255
        if pre=='m158' : 
            g=a.mean(-1,keepdims=True); dark=np.clip(1-(g-.25)*5,0,1); skin=np.clip((a[...,:1]-a[...,2:]-.08)*12,0,1); t=dark*(1-skin); a=a*(1-t)+t*(a**.8*np.array([1.25,1.22,1.12]))
        elif pre=='m173':
            skin=np.clip((a[...,:1]-a[...,2:]-.08)*12,0,1); a=a*skin+(1-skin)*(a**.82*np.array([1.25,1.2,1.1]))
        elif part!='head':  # ACU -> warm multicam-ish tan
            skin=np.clip((a[...,:1]-a[...,2:]-.18)*8,0,1); a=a*skin+(1-skin)*(a*np.array([1.0,.9,.72]))
        Image.fromarray((np.clip(a,0,1)*255).astype('u1')).save(O+b+'.jpg',quality=90)
    elif k=='normal': im.resize((s,s),3).save(O+b+'.jpg',quality=93)
    else:
        g=np.asarray(im.convert('L').resize((s,s),3)).astype('f4')/255; r=np.clip(.95-g*.9,.3,1); Image.fromarray((r*255).astype('u1')).save(O+b.replace('specular','rough')+'.jpg',quality=88)
if __name__=='__main__':
    fs=[f for c in ('Military_Male_01','Military_Male_03','Military_Male_04','Police_Male_02','Police_Male_04') for f in glob.glob(A+c+'/Textures/*.tga')]
    with ProcessPoolExecutor(4) as p: list(p.map(do,fs))
