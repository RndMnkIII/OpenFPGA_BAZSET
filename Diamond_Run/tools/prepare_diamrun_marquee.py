from PIL import Image,ImageOps
from pathlib import Path
import numpy as np,struct,hashlib
r=Path(__file__).resolve().parents[1]/'release_staging'
im=Image.open(r/'diamond_original_marquee.jpg').convert('RGB')
# Isolate the existing bright title lettering; preserve its proportions and glyph outlines.
a=np.asarray(im.crop((685,245,3160,1050)),dtype=np.int16)
mx=a.max(axis=2)
mask=(a[:,:,0]>155)&(a[:,:,1]>65)&(a[:,:,2]<145)&(a[:,:,0]>a[:,:,2]+45)
lum=np.asarray(Image.fromarray(a.astype('uint8')).convert('L'),dtype=np.float32)
g=np.where(mask,np.clip(lum*1.25,0,255),0).astype('uint8')
logo=Image.fromarray(g,'L'); logo=logo.crop(logo.getbbox()); logo.thumbnail((490,148),Image.Resampling.LANCZOS)
out=Image.new('L',(521,165),0); out.paste(logo,((521-logo.width)//2,(165-logo.height)//2))
out.save(r/'diamrun.png')
rot=out.transpose(Image.Transpose.ROTATE_90)
b=struct.pack('<'+'h'*len(rot.tobytes()),*(255-x for x in rot.tobytes()))
(r/'diamrun.bin').write_bytes(b)
back=Image.frombytes('L',rot.size,bytes(255-x for x in struct.unpack('<'+'h'*(len(b)//2),b))).transpose(Image.Transpose.ROTATE_270)
assert len(b)==171930 and back.tobytes()==out.tobytes()
print(out.size,hashlib.sha256(b).hexdigest())
