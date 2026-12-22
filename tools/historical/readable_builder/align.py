import re,json,difflib,unicodedata,collections
from pathlib import Path
ref=json.loads(Path('dcfull/reference.json').read_text())
src=json.loads(Path('dcfull/geometry-sections.json').read_text())
def norm(t):return re.sub(r'[^a-z0-9]','',unicodedata.normalize('NFKD',t.lower()))
def tidy(t):
 t=t.replace('|','').replace(']the','the').replace(']and','and').replace('_',' ').replace('~','')
 t=re.sub(r'(?<=\s)[*°”“‘’\'"]+(?=[A-Za-z])','',t)
 t=re.sub(r'(?<=\S)\s+([,;:!?\.])',r'\1',t)
 return t.strip()
def tokenize(lines):
 out=[];marks=[]
 for line in lines:
  # Printed verse labels, not the words of the passage.
  m=re.match(r'^([0-9]{1,3})[.,:;]\s*',line)
  if m:
   marks.append((len(out),int(m[1])));line=line[m.end():]
  # Exclude obvious remaining reference lines (body has little numeric citation density).
  if len(re.findall(r'\d[:.]\d',line))>=2 or re.match(r'^(?:[a-zA-Z],\s*(?:see|vers?\.|sec\.)|SEC\.\s+\d+)',line):continue
  words=tidy(line).split()
  if not words:continue
  if out and out[-1].endswith('-') and words[0][0].islower():
   # A physical line-end hyphen can be removed without introducing words.
   out[-1]=out[-1][:-1]+words.pop(0)
  out+=words
 return out,marks
results={};stats=[]
for sec in range(1,137):
 k=str(sec)
 if k not in src:
  print('MISSING',k);continue
 vals=ref[k]; rwords=[];starts=[]
 for vk,v in vals.items():
  starts.append(len(rwords));rwords+=v.split()
 s,marks=tokenize(src[k]); sn=[norm(w) for w in s];rn=[norm(w) for w in rwords]
 sm=difflib.SequenceMatcher(None,rn,sn,autojunk=False)
 matching=sm.get_matching_blocks()
 known={i+j:a+j for i,a,n in matching for j in range(n)}
 # Pick boundaries from first matched tokens, preferring nearby printed verse markers.
 import bisect
 ks=sorted(known)
 boundaries=[]
 for v,rstart in enumerate(starts,1):
  pos=bisect.bisect_left(ks,rstart)
  if pos<len(ks):
   ri=ks[pos];si=known[ri]
   approx=max(0,si-(ri-rstart))
  else:approx=len(s)
  near=[(abs(i-approx),i) for i,n in marks if (n==v or (str(n).replace('8','3')==str(v))) and abs(i-approx)<=8]
  if near:approx=min(near)[1]
  if boundaries:approx=max(approx,boundaries[-1])
  boundaries.append(approx)
 # start before the first matching token, strip any header only when special unnumbered
 if sec in [13,116,120] and ks:
  boundaries[0]=known[ks[0]]
 boundaries.append(len(s))
 verses=[]; low=[]
 for v,(a,b) in enumerate(zip(boundaries,boundaries[1:]),1):
  tokens=s[a:b]; expected=vals[str(v)].split()
  # Trim only obvious non-source OCR debris: use exact matching blocks plus retain small differences,
  # never insert words from the modern comparison.
  ls=[norm(w) for w in tokens]; lr=[norm(w) for w in expected]
  m=difflib.SequenceMatcher(None,lr,ls,autojunk=False)
  matched=sum(x.size for x in m.get_matching_blocks())
  cov=matched/max(1,len(lr))
  out=[]
  for op,i0,i1,j0,j1 in m.get_opcodes():
   if op=='equal':out+=tokens[j0:j1]
   elif op=='replace':
    # keep historical material (even if different). Drop abnormally long inserts likely footnotes.
    if j1-j0<=max(6,(i1-i0)*2+4): out+=tokens[j0:j1]
    else: low.append(v);out+=tokens[j0:j0+max(6,(i1-i0)*2+4)]
   elif op=='insert':
    if j1-j0<=4:out+=tokens[j0:j1]
    else:low.append(v)
  cleaned=tidy(' '.join(out))
  if cov<.83 or not cleaned or len(out)<len(expected)*.75:low.append(v)
  if not cleaned:cleaned='[Text unclear in OCR — consult original scan.]'
  verses.append(cleaned)
 overall=sum(b.size for b in matching)/max(1,len(rn))
 stats.append((sec,round(overall,3),len(set(low)),len(verses)))
 results[k]={'verses':verses,'review':sorted(set(low))}
Path('dcfull/ocr-verses.json').write_text(json.dumps(results,ensure_ascii=False))
print('coverage',sum(n for _,_,_,n in stats),'sections',len(results),'overall',(sum(c*n for _,c,_,n in stats)/sum(n for _,_,_,n in stats)))
print('low',sum(l for _,_,l,_ in stats),'worst',sorted(stats,key=lambda q:q[1])[:25])
for k in ['1','13','19','29','76','101','107','116','120','135','136']:
 print(k,results.get(k,{}).get('verses',[])[:2])
