#!/usr/bin/env python3
"""Build offline Strong's data from pinned external sources (see SOURCES.md).

Only align eBible tags when the entire token sequence matches the reader's own
KJV verse. No fuzzy or positional guessing on changed/ambiguous wording.
"""
import argparse, gzip, json, re, zipfile
import xml.etree.ElementTree as ET
from pathlib import Path

BOOKS = "GEN EXO LEV NUM DEU JOS JDG RUT 1SA 2SA 1KI 2KI 1CH 2CH EZR NEH EST JOB PSA PRO ECC SNG ISA JER LAM EZK DAN HOS JOL AMO OBA JON MIC NAM HAB ZEP HAG ZEC MAL MAT MRK LUK JHN ACT ROM 1CO 2CO GAL EPH PHP COL 1TH 2TH 1TI 2TI TIT PHM HEB JAS 1PE 2PE 1JN 2JN 3JN JUD REV".split()
WORD = re.compile(r"[A-Za-z]+(?:['’][A-Za-z]+)*")
TAG = re.compile(r"\\\+?w\s+([^|]*?)\|([^\\]*?)\\\+?w\*")
def token(s):
    return s.lower().replace('’', "'")
def fingerprint(words):
    h=2166136261
    for c in " ".join(words).encode("ascii"):
        h=((h ^ c)*16777619)&0xffffffff
    return h

def write(path, value):
    raw = json.dumps(value, ensure_ascii=False, separators=(',', ':')).encode()
    path.write_bytes(gzip.compress(raw, mtime=0))

def text(node):
    return ' '.join(''.join(node.itertext()).split()) if node is not None else ''

def lexicon(hebrew, greek):
    out={}
    ns='{http://openscriptures.github.com/morphhb/namespace}'
    for entry in ET.parse(hebrew).getroot().findall(ns+'entry'):
        word=entry.find(ns+'w')
        if word is None: continue
        definition=text(entry.find(ns+'meaning')) or text(entry.find(ns+'usage'))
        if definition:
            out[entry.attrib['id']] = [text(word),word.get('xlit',''),definition]
    for entry in ET.parse(greek).getroot().findall('entries/entry'):
        word=entry.find('greek')
        if word is None: continue
        definition=text(entry.find('strongs_def')) or text(entry.find('kjv_def'))
        if definition:
            out['G'+str(int(entry.attrib['strongs']))] = [word.get('unicode',''),word.get('translit',''),definition]
    return out

def tagged_words(raw):
    # Footnotes/references are not verse text. Preserve italic supplied words,
    # but never give them a Strong's number unless the source itself tags them.
    raw=re.sub(r'\\(?:f|x)\s.*?\\(?:f|x)\*',' ', raw)
    out=[]
    def add(s,codes=()):
        s=re.sub(r'\\\+?[a-z0-9]+\*?', ' ',s)
        out.extend((token(w.group()), list(codes)) for w in WORD.finditer(s))
    last=0
    for m in TAG.finditer(raw):
        add(raw[last:m.start()])
        codes=[f'{l}{int(n)}' for l,n in re.findall(r'([HG])(\d+)',m.group(2))]
        add(m.group(1),codes)
        last=m.end()
    add(raw[last:])
    return out

def main():
    parser=argparse.ArgumentParser()
    parser.add_argument('usfm',type=Path); parser.add_argument('hebrew',type=Path); parser.add_argument('greek',type=Path)
    args=parser.parse_args()
    root=Path(__file__).resolve().parents[2]/'flutter/assets'
    target=root/'strongs'; target.mkdir(exist_ok=True)
    kjv=json.loads(gzip.decompress((root/'kjv.json.gz').read_bytes()))
    defs=lexicon(args.hebrew,args.greek)
    write(target/'lexicon.json.gz', defs)
    total=good=tagged=0
    with zipfile.ZipFile(args.usfm) as z:
        for b,book in enumerate(BOOKS):
            f=next(n for n in z.namelist() if f'-{book}eng-kjv2006.usfm' in n)
            usfm=z.read(f).decode('utf-8-sig')
            chapter=0; rows={}
            for line in usfm.splitlines():
                if m:=re.match(r'^\\c\s+(\d+)',line): chapter=int(m.group(1)); continue
                if not (m:=re.match(r'^\\v\s+(\d+)\s+(.*)$',line)): continue
                verse=int(m.group(1))
                if chapter < 1 or chapter>len(kjv[b]) or verse>len(kjv[b][chapter-1]): continue
                source=tagged_words(m.group(2))
                reader=[token(w.group()) for w in WORD.finditer(kjv[b][chapter-1][verse-1])]
                total+=1
                if [w for w,codes in source]!=reader: continue
                good+=1
                mapping={str(i):[c for c in codes if c in defs] for i,(_,codes) in enumerate(source) if codes}
                mapping={i:cs for i,cs in mapping.items() if cs}
                if mapping: rows[f'{chapter}:{verse}']=[fingerprint(reader), mapping]; tagged+=len(mapping)
            write(target/f'book-{b}.json.gz',rows)
    print(f'{len(defs)} lexicon entries; {good}/{total} exact verses; {tagged} tagged word positions')
if __name__=='__main__': main()
