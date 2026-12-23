# Offline Bible word study sources
- Tagged KJV 1769, courtesy CrossWire Bible Society and eBible.org:
  https://ebible.org/Scriptures/eng-kjv2006_usfm.zip
  source date 2026-11-15, archive SHA256 78f16ccdd16a03866285e103a0bb147480efaab6466d345e6de26a6cf0486d92.
  Included copr.htm describes public domain and UK printing limitation; this adds
  only index positions and concordance identifiers, not a new translation.
- HebrewStrong.xml, Open Scriptures Hebrew Bible Project, CC BY 4.0 (https://creativecommons.org/licenses/by/4.0/)
  https://github.com/openscriptures/HebrewLexicon/tree/21c9add13bc727d3a951361778e97e3ff7afd1ce
  SHA256 a628f4f89f8bdaf2483fd3faf1abc8653cc6717758dfc9f24beb7571d9bdd0c4.
  The 1890 Strong's dictionary is public domain; attribution applies to the electronic edition.
- Greek Strong's dictionary in XML, edited Ulrik Sandborg-Petersen, CC0 1.0 (https://creativecommons.org/publicdomain/zero/1.0/)
  https://github.com/morphgnt/strongs-dictionary-xml/tree/dd6758b82f46b620804a8ea677d715844679eea1
  SHA256 91474213b208a4e487d35f85c10e5c90737acc69082dad15dec5431406003545.
- Generated assets are compact JSON gzip; normalize tags to Strong's identifiers,
  discard footnotes, include only whole exact token-aligned verses (31,002 of
  31,102), and filter IDs absent in the lexicon. 14,196 lexical entries and
  360,496 linked English word positions (multi-word translations can share IDs).
  App checks normalized verse fingerprint before providing a definition.
  No guesses for absent or unmatched words, and no inferred mappings to modern
  scripture, non-Bible scripture, or other translations.
- Lexical definitions are historical dictionary entries, not a proof of the
  meaning of a particular occurrence. Curated context is offered only for
  explicitly matched Strong's/source verse entries already in the app.
