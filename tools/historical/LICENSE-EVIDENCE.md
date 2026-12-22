# Historical scripture corpus

- Book of Mormon, 1920 edition (printed 1921): https://www.churchofjesuschrist.org/study/manual/about-the-scriptures/history?lang=eng ; original historical printing https://archive.org/details/bookofmormonacco00bookuoft
- The US public domain covers works published before these dates; https://www.copyright.gov/what-is-copyright/index.html . Modern editions, supplementary material and modern Church copy are not included.
- Transcription source: WordCruncher and BYU Office of Digital Humanities, OpenScripture (https://github.com/BYU-ODH/OpenScripture), data under CC BY 4.0 https://creativecommons.org/licenses/by/4.0/ . We extract only 1920 readings, omit empty alignment tokens and convert spacing tokens, group into books/chapters/verses, gzip. No 1981/2013 columns added. Source tree: 5bb892306b4cf27e6aabd2f675fb67bbbc57eb5d.
- 15 books / 239 chapters / 6,604 verses; asset SHA-256: c9b53cff1e5e2266ad2858b635258ac3617d9336201b4baa5d8505af9859f8cd.
- Independent 1921 Doctrine and Covenants historical facsimile, 1923 printing: https://archive.org/details/doctrinecovenant0000jose_n3n7. The bundled page images are from the original 1923 publication, rendered at 1400px and converted to monochrome; pages 17–273 in source PDF (printed pages 1–257). Section starts are mapped to exact printed headings; the app does not bundle unreviewed OCR or modern text. Two available OCR scans contain damaged words, footnote interleaving and misnumbered verses; a text corpus must be proofread before bundling. No current Church edition or modern headings/footnotes.
- This is a US rights analysis; distribution in other jurisdictions needs separate review. No official affiliation or endorsement is implied.

- Original facsimile PDF SHA-256: cba4ea1c050e60551ebf1e5ce34004dc5561b4bbc7b967a4cc2bd93a91effb07. Local validation: all 257 pages, each 1400px, nonblank and decoded; 136 sections + declaration indexed. No OCR is displayed.

- Readable D&C preview: Sections 1 (printed pages 1–3), 4 (page 6), and 89 (pages 154–155) manually transcribed against the bundled original page images, verifying verse sequence and including only the numbered verse bodies. Superscript footnote references, line-break hyphenation and typography normalized; headings and footnotes remain in scan. Other sections and declaration remain scan-only. No modern edition supplied.
