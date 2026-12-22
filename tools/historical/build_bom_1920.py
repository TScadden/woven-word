"""Extract only the public-domain 1920 column from BYU ODH OpenScripture TSV.
CC BY 4.0 data; credit WordCruncher and BYU Office of Digital Humanities.
Input: checkout of https://github.com/BYU-ODH/OpenScripture at a pinned commit.
"""
import csv, gzip, json, pathlib, re, sys
BOOKS = ['1 Nephi','2 Nephi','Jacob','Enos','Jarom','Omni','Words of Mormon','Mosiah','Alma','Helaman','3 Nephi','4 Nephi','Mormon','Ether','Moroni']
root = pathlib.Path(sys.argv[1])
out = pathlib.Path(sys.argv[2])
books = []
for name in BOOKS:
    verses = {}
    with (root / 'book-of-mormon' / f'{name}.tsv').open(encoding='utf-8-sig') as f:
        for row in csv.DictReader(f, delimiter='\t', quoting=csv.QUOTE_NONE):
            citation = row['Citation']
            match = re.fullmatch(re.escape(name) + r' (\d+):(\d+)', citation)
            assert match, citation
            ch, v = map(int, match.groups())
            token = row['1920']
            verses.setdefault((ch,v), [])
            if token != '∅':
                verses[(ch,v)].append(' ' if token == '⌴' else token)
    chapters = []
    for ch in range(1, max(c for c,v in verses)+1):
        count = max(v for c,v in verses if c==ch)
        arr = [''.join(verses[(ch,v)]).strip() for v in range(1,count+1)]
        assert all(arr), (name,ch)
        chapters.append(arr)
    books.append({'name':name,'chapters':chapters})
assert sum(len(b['chapters']) for b in books)==239
assert sum(len(c) for b in books for c in b['chapters'])==6604
out.write_bytes(gzip.compress(json.dumps(books,ensure_ascii=False,separators=(',',':')).encode(),mtime=0))
print(len(books),'books, 239 chapters, 6604 verses',out.stat().st_size,'bytes')
