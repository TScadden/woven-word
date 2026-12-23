#!/usr/bin/env python3
"""Verify canonical index bytes, independent of the runner's gzip header."""
from pathlib import Path
import gzip, hashlib
root=Path(__file__).resolve().parents[2]
rows=(root/'tools/strongs/english-index.sha256').read_text().splitlines()
assert len(rows)==128
for row in rows:
    digest,path=row.split()
    actual=hashlib.sha256(gzip.decompress((root/'flutter'/path).read_bytes())).hexdigest()
    assert actual==digest, path
assert len(list((root/'flutter/assets/strongs').glob('english-*.json.gz')))==128
print("128 English concordance shards verified against canonical JSON SHA-256")
