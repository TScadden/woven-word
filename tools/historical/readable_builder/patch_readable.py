from pathlib import Path
import json,re,gzip
j=json.loads(Path('dcfull/ocr-verses.json').read_text())
# The following corrections were transcribed directly from original printed page images.
fixes={
(19,12):"Endless punishment is God’s punishment.",
(116,1):"Adam-ondi-Ahman, because, said he, it is the place where Adam shall come to visit his people, or the Ancient of Days shall sit, as spoken of by Daniel the prophet.",
(34,12):"And verily, verily, I say unto you, I come quickly. I am your Lord and your Redeemer. Even so. Amen.",
(63,29):"Wherefore, the land of Zion shall not be obtained but by purchase or by blood, otherwise there is none inheritance for you.",
(84,99):"The Lord hath brought again Zion; The Lord hath redeemed his people, Israel, According to the election of grace, Which was brought to pass by the faith And covenant of their fathers.",
(84,100):"The Lord hath redeemed his people; And Satan is bound and time is no longer. The Lord hath gathered all things in one. The Lord hath brought down Zion from above. The Lord hath brought up Zion from beneath.",
(84,101):"The earth hath travailed and brought forth her strength; And truth is established in her bowels; And the heavens have smiled upon her; And she is clothed with the glory of her God; For he stands in the midst of his people.",
(84,102):"Glory, and honor, and power, and might, Be ascribed to our God; for he is full of mercy, Justice, grace and truth, and peace, Forever and ever, Amen.",
(88,123):"See that ye love one another; cease to be covetous; learn to impart one to another as the gospel requires.",
(93,36):"The glory of God is intelligence, or, in other words, light and truth.",
(93,45):"Verily, I say unto my servant Joseph Smith, Jun., or in other words, I will call you friends, for you are my friends, and ye shall have an inheritance with me—",
(101,59):"And the servant said unto his lord: When shall these things be?",
(105,10):"That they themselves may be prepared, and that my people may be taught more perfectly, and have experience, and know more perfectly concerning their duty, and the things which I require at their hands.",
(105,11):"And this cannot be brought to pass until mine elders are endowed with power from on high.",
(105,19):"I have heard their prayers, and will accept their offering; and it is expedient in me that they should be brought thus far for a trial of their faith.",
(107,1):"There are, in the church, two priesthoods, namely, the Melchizedek and Aaronic, including the Levitical Priesthood.",
(107,2):"Why the first is called the Melchizedek Priesthood is because Melchizedek was such a great high priest.",
(107,25):"The Seventy are also called to preach the gospel, and to be especial witnesses unto the Gentiles and in all the world—thus differing from other officers in the church in the duties of their calling.",
(107,26):"And they form a quorum, equal in authority to that of the Twelve special witnesses or Apostles just named.",
(107,40):"The order of this priesthood was confirmed to be handed down from father to son, and rightly belongs to the literal descendants of the chosen seed, to whom the promises were made.",
(107,41):"This order was instituted in the days of Adam, and came down by lineage in the following manner:",
(107,58):"It is the duty of the Twelve, also, to ordain and set in order all the other officers of the church, agreeable to the revelation which says:",
(107,64):"Then comes the High Priesthood, which is the greatest of all.",
(109,66):"That they may lay down their weapons of bloodshed, and cease their rebellions.",
}
# Reuse previously manually verified Mastery-only historical D&C verse bodies.
s=Path('abide-reader108/flutter/lib/data/mastery_historical_passages.dart').read_text()
for k,body in re.findall(r"^  'D&C (\d+:\d+(?:[–-]\d+)?)': \[\n(.*?)^  \],",s,re.M|re.S):
 sec=int(k.split(':')[0]); first=int(k.split(':')[1].split('–')[0])
 for n,line in enumerate(re.findall(r'^    (".*"),$',body,re.M)):
  fixes[sec,first+n]=json.loads(line)
for (sec,v),s in fixes.items():
 q=j[str(sec)];q['verses'][v-1]=s
 q['review']=[n for n in q['review'] if n!=v]
# OD1 printed pages 256–257, independently transcribed here; unnumbered paragraphs.
od=[
"To Whom it may Concern:",
"Press dispatches having been sent for political purposes, from Salt Lake City, which have been widely published, to the effect that the Utah Commission, in their recent report to the Secretary of the Interior, allege that plural marriages are still being solemnized and that forty or more such marriages have been contracted in Utah since last June or during the past year, also that in public discourses the leaders of the Church have taught, encouraged and urged the continuance of the practice of polygamy—",
"I, therefore, as President of the Church of Jesus Christ of Latter-day Saints, do hereby, in the most solemn manner, declare that these charges are false. We are not teaching polygamy or plural marriage, nor permitting any person to enter into its practice, and I deny that either forty or any other number of plural marriages have during that period been solemnized in our Temples or in any other place in the Territory.",
"One case has been reported, in which the parties allege that the marriage was performed in the Endowment House, in Salt Lake City, in the Spring of 1889, but I have not been able to learn who performed the ceremony; whatever was done in this matter was without my knowledge. In consequence of this alleged occurrence the Endowment House was, by my instructions, taken down without delay.",
"Inasmuch as laws have been enacted by Congress forbidding plural marriages, which laws have been pronounced constitutional by the court of last resort, I hereby declare my intention to submit to those laws, and to use my influence with the members of the Church over which I preside to have them do likewise.",
"There is nothing in my teachings to the Church or in those of my associates, during the time specified, which can be reasonably construed to inculcate or encourage polygamy; and when any Elder of the Church has used language which appeared to convey any such teaching, he has been promptly reproved. And I now publicly declare that my advice to the Latter-day Saints is to refrain from contracting any marriage forbidden by the law of the land.",
"Wilford Woodruff\nPresident of the Church of Jesus Christ of Latter-day Saints.",
"President Lorenzo Snow offered the following:",
"“I move that, recognizing Wilford Woodruff as the President of the Church of Jesus Christ of Latter-day Saints, and the only man on the earth at the present time who holds the keys of the sealing ordinances, we consider him fully authorized by virtue of his position to issue the Manifesto which has been read in our hearing, and which is dated September 24th, 1890, and that as a Church in General Conference assembled, we accept his declaration concerning plural marriages as authoritative and binding.”",
"The vote to sustain the foregoing motion was unanimous.",
"Salt Lake City, Utah, October 6, 1890.",
]
out={'edition':'1921 edition, 1923 printing','source':'https://archive.org/details/doctrinecovenant0000jose_n3n7','sections':j,'declaration':od}
assert set(j)==set(map(str,range(1,137)))
assert sum(len(q['verses']) for q in j.values())==3584
assert all(v.strip() for q in j.values() for v in q['verses'])
target=Path('abide-reader108/flutter/assets/dc1921/readable.json.gz')
target.write_bytes(gzip.compress(json.dumps(out,ensure_ascii=False,separators=(',',':')).encode(),mtime=0))
print('historical selected corrections:',len(fixes),'remaining low-confidence verses:',sum(len(q['review']) for q in j.values()),'asset',target.stat().st_size)
