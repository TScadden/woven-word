#!/usr/bin/env python3
"""Generate the offline English reverse index from shipped verified KJV tags.
No historical scripture is analyzed or assigned a Strong's ID.
"""
import gzip
import json
from collections import defaultdict
from pathlib import Path

from build import WORD, token, fingerprint, write

root = Path(__file__).resolve().parents[2] / 'flutter/assets'
kjv = json.loads(gzip.decompress((root / 'kjv.json.gz').read_bytes()))
names = [b['name'] for b in json.loads(gzip.decompress((root / 'data.json.gz').read_bytes()))['books']]
dictionary = json.loads(gzip.decompress((root / 'strongs/lexicon.json.gz').read_bytes()))
records = defaultdict(dict)
for book, chapters in enumerate(kjv):
    tags = json.loads(gzip.decompress((root / f'strongs/book-{book}.json.gz').read_bytes()))
    for location, (check, indices) in tags.items():
        chapter, verse = map(int, location.split(':'))
        text = chapters[chapter - 1][verse - 1]
        words = [token(m.group()) for m in WORD.finditer(text)]
        assert check == fingerprint(words), (book, chapter, verse)
        reference = f'{names[book]} {chapter}:{verse}'
        for i, ids in indices.items():
            word = words[int(i)]
            for ident in ids:
                assert ident in dictionary
                prior = records[word].get(ident)
                if prior:
                    prior[3] += 1
                    # Prefer compact examples without changing the real attribution.
                    if len(text) < len(prior[2]):
                        prior[1:3] = [reference, text]
                else:
                    records[word][ident] = [ident, reference, text, 1]
index = {}
for word, rows in records.items():
    # Keep up to six distinct definitions per language, highest tagged frequency
    # first. A long tail is not presented as an exhaustive concordance.
    values = sorted(rows.values(), key=lambda row: (-row[3], row[0]))
    index[word] = [row for lang in ('H', 'G') for row in
        [r for r in values if r[0].startswith(lang)][:6]]
shards = [dict() for _ in range(128)]
for word, rows in sorted(index.items()):
    shards[fingerprint([word]) & 127][word] = rows
for i, shard in enumerate(shards):
    write(root / f'strongs/english-{i:03d}.json.gz', shard)
print(f'{len(index)} indexed English spellings, {sum(map(len,index.values()))} representative tagged KJV parallels')
