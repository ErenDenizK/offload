import json,sys
S=sys.argv[1]
t=json.load(open(S+'/thumbs.json'))
h=open(S+'/template.html').read()
sk=t.pop('iskelet')
h=h.replace('%%iskelet%%',sk).replace('%%thumbs%%',json.dumps(t,indent=0))
open('/home/user/offload/sketches/review/index.html','w').write(h)
print(len(h))
