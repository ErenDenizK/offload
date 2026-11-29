import sys, base64, io, json
from PIL import Image
R='/home/user/offload/sketches/'
S=sys.argv[1]
# name: (file, x0, y0, w) as fractions of the source; height follows aspect
C={
 'iskelet': (R+'iskelet/.shots/core_pass6b.jpg', .0036, .012, .395, 480, 1.0),
 'week': (R+'iskelet/.shots/core_pass6b.jpg', .203, .394, .196, 320, .37),
 'pops': (R+'pops/sheet.jpg', .005, .27, .492, 320, .75),
 'pop_a': (R+'pops/sheet.jpg', .005, .27, .243, 200, 1.5),
 'pop_b': (R+'pops/sheet.jpg', .254, .27, .243, 200, 1.5),
 'hub': (R+'review/sheet.jpg', .008, .012, .19, 320, .75),
 'iskelet_early': (R+'iskelet/.shots/core_pass1.jpg', 0.0, 0.0, 0.5, 320, .75),
 'bot': (R+'bot/sheet.jpg', .014, .535, .488, 320, .75),
 'light2': (R+'light2/sheet.jpg', .005, .089, .332, 320, .75),
 'material3': (R+'material3/sheet.jpg', .015, .061, .63, 320, .75),
 'work_group2': (R+'objects/work_group2/sheet.jpg', .253, .005, .369, 320, .75),
 'deadlines2': (R+'objects/deadlines2/sheet.jpg', .006, .697, .247, 320, .75),
 'light': (R+'light/sheet.jpg', .667, .137, .328, 320, .75),
 'material2': (R+'material2/sheet.jpg', .006, .156, .5, 320, .75),
 'deadlines': (R+'objects/deadlines/sheet.jpg', .5, .272, .497, 320, .75),
 'work_group': (R+'objects/work_group/sheet.jpg', 0, .498, .378, 320, .75),
 'material': (R+'material/sheet.jpg', .007, .006, .5, 320, .75),
 'forms': (R+'forms/sheet.jpg', 0, .122, .289, 320, .75),
 'whiteboard': (R+'whiteboard/wb-fit.png', .178, .053, .444, 320, .75),
 'workbench': (R+'whiteboard/frames/GA1.jpg', 0, 0, 1, 320, .75),
 'sketch01': (S+'/early01.png', .333, .0625, .333, 320, .75),
 'directions': (S+'/early03.png', 0, 0, .833, 320, .75),
}
out={}
for k,(f,x0,y0,w,ow,asp) in C.items():
  im=Image.open(f).convert('RGB'); W,H=im.size
  px,py,pw=int(x0*W),int(y0*H),int(w*W); ph=int(pw*asp)
  ph=min(ph,H-py)
  c=im.crop((px,py,px+pw,py+ph)).resize((ow,int(ow*ph/pw)),Image.LANCZOS)
  c.save(S+'/t_'+k+'.jpg',quality=70)
  b=io.BytesIO(); c.save(b,'JPEG',quality=70,optimize=True,progressive=True)
  out[k]='data:image/jpeg;base64,'+base64.b64encode(b.getvalue()).decode()
json.dump(out,open(S+'/thumbs.json','w'))
print(sum(len(v) for v in out.values()))
