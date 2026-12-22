from pathlib import Path
from PIL import Image
import zipfile,numpy as np,io,statistics,re,xml.etree.ElementTree as E,json,collections,difflib,unicodedata
root=Path('abide-mocks/flutter/assets/dc1921')
idx=json.loads((root/'index.json').read_text())
ref=json.loads(Path('dcfull/reference.json').read_text())
objects=E.parse('dcfull/djvu.xml').findall('.//OBJECT')
def norm(t):return re.sub(r'[^a-z0-9]','',unicodedata.normalize('NFKD',t.lower()))
def geom(n):
 z=17+(n-17)//8*8
 with zipfile.ZipFile(root/f'pages-{z}.zip') as f: im=Image.open(io.BytesIO(f.read(f'{n}.png'))).convert('L')
 a=np.array(im)<160;h,w=a.shape
 v=a[int(h*.12):int(h*.85)].mean(0); sep=max(range(int(w*.4),int(w*.6)),key=lambda j:v[j])/w
 found=[]
 for i in range(int(h*.61),int(h*.93)):
  p=np.flatnonzero(np.diff(np.r_[False,a[i],False])); mr=int(max(p[1::2]-p[::2],default=0))/w; density=a[i].sum()/w
  if mr>.10 and density>.30:found.append((i/h,density+mr))
 foot=.94
 if found:
  y=max(found,key=lambda x:x[1])[0];foot=min(a for a,b in found if abs(a-y)<.006)
 return sep,foot
# section start markers from the original indexed pages.
perpage={}; starts=collections.defaultdict(list)
for n in range(17,274):
 o=objects[n-1];h=int(o.attrib['height']);w=int(o.attrib['width'])
 sep,foot=geom(n)
 # The OCR right-column left edge is more reliable when the central line
 # is faint. Locate the repeated non-indented right-column margin.
 margins=[]
 for l in o.findall('.//LINE'):
  ws=l.findall('./WORD'); coords=[list(map(int,x.attrib['coords'].split(','))) for x in ws]
  if not coords:continue
  x=min(q[0] for q in coords)/w; x1=max(q[2] for q in coords)/w; y=min(q[3] for q in coords)/h
  if .10<y<.84 and x1>.71 and .42<x<.65:margins.append(round(x,2))
 if margins:
  mode,count=collections.Counter(margins).most_common(1)[0]
  if count>=5:sep=mode-.009
 lines=[]
 for l in o.findall('.//LINE'):
  words=l.findall('./WORD');xs=[]
  for wd in words:
   t=wd.text or ''
   x0,y1,x1,y0=map(int,wd.attrib['coords'].split(','))
   xs.append((x0/w,y0/h,x1/w,y1/h,t))
  if not xs:continue
  y=min(t[1] for t in xs);mh=statistics.median(t[3]-t[1] for t in xs)
  text=' '.join(t[4] for t in xs).strip()
  m=re.match(r'^SECTION\s+(\d+)\.?',text,re.I)
  if m and 1<=int(m[1])<=136 and idx['sections'][int(m[1])-1]==n:
   starts[n].append((y,int(m[1])));continue
  if n==idx['sections'][136] and re.match(r'^OFFICIAL DECLARATION',text,re.I):
   starts[n].append((y,137));continue
  if y<.091 or y>=foot-.001 or mh<.0083 or min(t[0] for t in xs)>.97:continue
  lines.append((y,xs,text))
 perpage[n]=(sep,foot,lines)
def split(lines,sep,wide=False):
 sides=[[],[]]
 for y,ws,t in lines:
  if wide:
   sides[0].append((y,min(q[0] for q in ws),t));continue
  left=[];right=[]
  for x0,y0,x1,y1,word in ws:
   if x0<sep<x1 and '|' in word:
    a,b=word.split('|',1); left.append(a);right.append(b)
   elif x0<sep<x1 and ']' in word:
    a,b=word.split(']',1); left.append(a);right.append(b)
   elif (x0+x1)/2<sep:left.append(word)
   else:right.append(word)
  if left:sides[0].append((y,min(q[0] for q in ws if q[0]<sep), ' '.join(left)))
  if right:sides[1].append((y,max(min(q[0] for q in ws if q[2]>sep),sep), ' '.join(right)))
 # merge line fragments at same baseline (OCR frequently splits segments on a line)
 out=[]
 for side in sides:
  ordered=sorted(side,key=lambda q:(q[0],q[1]))
  group=[]
  for y,x,t in ordered:
   if group and abs(y-group[0][0])>.006:
    out.append(' '.join(q[2] for q in sorted(group,key=lambda q:q[1])));group=[]
   group.append((y,x,t))
  if group:out.append(' '.join(q[2] for q in sorted(group,key=lambda q:q[1])))
 return out
sec_lines=collections.defaultdict(list);curr=0;init=set();notes=[]
special={13,116,120,137}
for n,(sep,foot,lines) in perpage.items():
 anchors=sorted(starts[n])
 bounds=[(.091,curr)]+anchors+[(.94,0)]
 for (lo,sec),(hi,_) in zip(bounds,bounds[1:]):
  if not sec:continue
  curr=sec
  rows=[r for r in lines if r[0]>=lo+(0 if lo==.091 else .005) and r[0]<hi-.008]
  # Determine the verse 1 start in the section's opening region, using printed numeral and historical text for verification.
  if sec not in init:
   if sec in special:
    # Leave headings in the source for alignment; handle unnumbered sections separately.
    pass
   else:
    prefix=[norm(w) for w in ref[str(sec)]['1'].split()][:5]
    cands=[]
    for y,ws,t in rows:
     left=' '.join(q[4] for q in ws if (q[0]+q[2])/2<sep)
     m=re.match(r'^[1lI][.,:;]?\s*(.+)',left)
     if m:
      words=[norm(q) for q in m[1].split()[:5]]
      sim=difflib.SequenceMatcher(None,' '.join(words),' '.join(prefix)).ratio()
      cands.append((sim,y,left))
    if cands:
     sim,y,_=max(cands)
     if sim>.45: rows=[r for r in rows if r[0]>=y-.006];init.add(sec)
     else: notes.append((sec,n,'weak #1',sim));continue
    else: notes.append((sec,n,'no #1'));continue
  wide=(sec in [116,137])
  # section 13 has unnumbered two-column paragraph; 120 same.
  text=split(rows,sep,wide)
  sec_lines[sec]+=text
Path('dcfull/geometry-sections.json').write_text(json.dumps(sec_lines,ensure_ascii=False))
print('sections',len(sec_lines),'notes',notes)
for k in [1,11,13,15,35,41,55,101,103,116,120,136,137]:
 print('\n',k,' '.join(sec_lines[k][:20])[:700])
