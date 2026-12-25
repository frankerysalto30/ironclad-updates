import os as _o; ROOT=_o.path.dirname(_o.path.dirname(_o.path.abspath(__file__)))
import glob,os
for f in glob.glob(ROOT+'/assets/**/*.*',recursive=True):
    if f.endswith(('_n.jpg','_normal.jpg')) or ('nor_gl' in f and f.endswith('.jpg')):
        open(f+'.import','w').write('[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[deps]\n\n[params]\n\ncompress/mode=2\ncompress/normal_map=1\nmipmaps/generate=true\ndetect_3d/compress_to=0\n')
