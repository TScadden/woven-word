import gzip, json, pathlib, zipfile, struct, hashlib
assets = pathlib.Path(__file__).resolve().parents[2] / 'flutter/assets'
bom = assets/'bom1920.json.gz'
assert hashlib.sha256(bom.read_bytes()).hexdigest() == 'c9b53cff1e5e2266ad2858b635258ac3617d9336201b4baa5d8505af9859f8cd'
books = json.loads(gzip.decompress(bom.read_bytes()))
assert len(books)==15
assert sum(len(b['chapters']) for b in books)==239
assert sum(len(c) for b in books for c in b['chapters'])==6604
assert all(v.strip() for b in books for c in b['chapters'] for v in c)
dc = assets/'dc1921'
index = json.loads((dc/'index.json').read_text())
sections = index['sections']
assert len(sections)==137 and sections==sorted(sections)
assert sections[:5]==[17,20,20,22,22] and sections[-2:]==[270,272]
pages=[]
for f in sorted(dc.glob('pages-*.zip')):
    with zipfile.ZipFile(f) as z:
        assert z.testzip() is None
        first=int(f.stem.split('-')[-1])
        for n in z.namelist():
            p=int(n.split('.')[0])
            assert first<=p<first+8
            b=z.read(n)
            assert b[:8]==b'\x89PNG\r\n\x1a\n'
            w,h=struct.unpack('>II',b[16:24])
            assert 700<w<1200 and h==1400
            pages.append(p)
assert sorted(pages)==list(range(17,274))
print('Historical assets verified: 6604 verses, 257 scanned pages, 137 section/declaration entries.')
readable=dc/'readable.json.gz'
assert hashlib.sha256(readable.read_bytes()).hexdigest() == '484a5f187a85606b4310c73a13dcd2583872d33bc1b5aa72bb7daf263d35b9b3'
corpus=json.loads(gzip.decompress(readable.read_bytes()))
assert corpus['edition']=='1921 edition, 1923 printing'
assert set(corpus['sections'])=={str(i) for i in range(1,137)}
assert sum(len(s['verses']) for s in corpus['sections'].values())==3584
assert all(s['verses'] and all(v.strip() for v in s['verses']) and all(1<=v<=len(s['verses']) for v in s['review']) for s in corpus['sections'].values())
assert len(corpus['declaration'])==11 and all(p.strip() for p in corpus['declaration'])
print('Readable historical D&C: 136 sections, 3584 numbered verse entries, 11 OD1 paragraphs; OCR review markers retained.')
