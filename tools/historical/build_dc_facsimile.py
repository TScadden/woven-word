"""Render the original 1923 facsimile. Pass the source PDF, pdftotext -layout output, and destination directory. Requires PyMuPDF and Pillow. Verify the source digest in LICENSE-EVIDENCE.md before use."""
import fitz, re, json, pathlib, zipfile, io, sys
from PIL import Image, ImageOps
pdf=fitz.open(sys.argv[1])
layout=pathlib.Path(sys.argv[2]).read_text().split('\f')
starts={}
for i,p in enumerate(layout,1):
    if not 17 <= i <= 273: continue
    for raw in re.findall(r'^\s*SECTION\s+(\d+)[.,>\s]*$',p,re.M|re.I):
        n=int(raw)
        if n==len(starts)+1: starts[n]=i
        elif n not in starts: print('Skipped ambiguous heading',n,i)
# strict manual reconciliations discovered by reading the original page headings
for n,i in {12:36,81:148,111:220}.items(): starts[n]=i
# regex salvage all missing headings (ordered by exact heading and manual known)
for i,p in enumerate(layout,1):
    if not 17 <= i<=273: continue
    for raw in re.findall(r'^\s*SECTION\s+(\d+)[.,>\s:]*$',p,re.M|re.I):
        n=int(raw)
        if n==18 and i==22:continue
        if 1<=n<=136 and n not in starts: starts[n]=i
assert set(starts)==set(range(1,137)),sorted(set(range(1,137))-set(starts))
starts[137]=272
assert all(starts[n]<=starts[n+1] for n in range(1,137))
print(starts)
out=pathlib.Path(sys.argv[3])
out.mkdir(exist_ok=True)
manifest={'edition':'1921 edition, 1923 printing','source':'https://archive.org/details/doctrinecovenant0000jose_n3n7','pages':[17,273],'sections':[starts[n] for n in range(1,138)],'archiveSize':8}
(out/'index.json').write_text(json.dumps(manifest,separators=(',',':')))
for first in range(17,274,8):
    with zipfile.ZipFile(out/f'pages-{first}.zip','w',compression=zipfile.ZIP_STORED) as z:
        for page in range(first,min(first+8,274)):
            p=pdf[page-1]
            pix=p.get_pixmap(matrix=fitz.Matrix(1400/p.rect.height,1400/p.rect.height),colorspace=fitz.csGRAY,alpha=False)
            im=Image.frombytes('L',[pix.width,pix.height],pix.samples)
            # Preserve the page content, including the original footnotes;
            # 1-bit conversion is an image compression step, not OCR.
            im=ImageOps.autocontrast(im, cutoff=0.3)
            im=im.point(lambda x:255 if x>160 else 0,'1')
            dest=io.BytesIO();im.save(dest,format='PNG',optimize=True)
            z.writestr(f'{page}.png',dest.getvalue())
    print(first,(out/f'pages-{first}.zip').stat().st_size,flush=True)
print('TOTAL', sum(p.stat().st_size for p in out.iterdir()))
