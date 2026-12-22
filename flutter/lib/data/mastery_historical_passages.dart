// Passage bodies transcribed and checked against the original printed editions.
// See tools/historical/LICENSE-EVIDENCE.md for exact printed pages and sources.
// These are selected mastery passages, not complete chapters or modern editions.
const masteryHistoricalPassages = <String, List<String>>{
  // Pearl of Great Price, 1902 edition, pp. 7, 38, 58, 65–66, 84–86.
  'Moses 1:39': [
    "For behold, this is my work and my glory—to bring to pass the immortality and eternal life of man.",
  ],
  'Moses 7:18': [
    "And the Lord called his people Zion, because they were of one heart and one mind, and dwelt in righteousness; and there was no poor among them.",
  ],
  'Abraham 2:9–11': [
    "And I will make of thee a great nation, and I will bless thee above measure, and make thy name great among all nations, and thou shalt be a blessing unto thy seed after thee, that in their hands they shall bear this ministry and Priesthood unto all nations;",
    "And I will bless them through thy name; for as many as receive this Gospel shall be called after thy name, and shall be accounted thy seed, and shall rise up and bless thee, as their father.",
    "And I will bless them that bless thee, and curse them that curse thee; and in thee (that is, in thy Priesthood) and in thy seed, (that is, thy Priesthood,) for I give unto thee a promise that this right shall continue in thee, and in thy seed after thee (that is to say, the literal seed, or the seed of the body) shall all the families of the earth be blessed, even with the blessings of the Gospel, which are the blessings of salvation, even of life eternal.",
  ],
  'Abraham 3:22–23': [
    "Now the Lord had shown unto me, Abraham, the intelligences that were organized before the world was; and among all these there were many of the noble and great ones;",
    "And God saw these souls that they were good, and he stood in the midst of them, and he said: These I will make my rulers; for he stood among those that were spirits, and he saw that they were good; and he said unto me: Abraham, thou art one of them; thou wast chosen before thou wast born.",
  ],
  'Joseph Smith—History 1:15–20': [
    "After I had retired to the place where I had previously designed to go, having looked around me, and finding myself alone, I kneeled down and began to offer up the desires of my heart to God. I had scarcely done so, when immediately I was seized upon by some power which entirely overcame me, and had such an astonishing influence over me as to bind my tongue so that I could not speak. Thick darkness gathered around me, and it seemed to me for a time as if I were doomed to sudden destruction.",
    "But, exerting all my powers to call upon God to deliver me out of the power of this enemy which had seized upon me, and at the very moment when I was ready to sink into despair and abandon myself to destruction—not to an imaginary ruin, but to the power of some actual being from the unseen world, who had such marvelous power as I had never before felt in any being—just at this moment of great alarm, I saw a pillar of light exactly over my head, above the brightness of the sun, which descended gradually until it fell upon me.",
    "It no sooner appeared than I found myself delivered from the enemy which held me bound. When the light rested upon me I saw two personages, whose brightness and glory defy all description, standing above me in the air. One of them spake unto me, calling me by name, and said, pointing to the other—This is my beloved Son, hear him!",
    "My object in going to inquire of the Lord was to know which of all the sects was right, that I might know which to join. No sooner, therefore, did I get possession of myself, so as to be able to speak, than I asked the personages who stood above me in the light, which of all the sects was right—and which I should join.",
    "I was answered that I must join none of them, for they were all wrong; and the personage who addressed me said that all their creeds were an abomination in his sight; that those professors were all corrupt; that “they draw near to me with their lips, but their hearts are far from me; they teach for doctrines the commandments of men, having a form of godliness, but they deny the power thereof.”",
    "He again forbade me to join with any of them; and many other things did he say unto me, which I cannot write at this time. When I came to myself again, I found myself lying on my back, looking up into heaven.",
  ],
  // Doctrine and Covenants, 1921 edition, 1923 printing.
  'D&C 6:36': [
    "Look unto me in every thought; doubt not, fear not.",
  ],
  'D&C 8:2–3': [
    "Yea, behold, I will tell you in your mind and in your heart, by the Holy Ghost, which shall come upon you and which shall dwell in your heart.",
    "Now, behold, this is the spirit of revelation; behold, this is the spirit by which Moses brought the children of Israel through the Red Sea on dry ground.",
  ],
  'D&C 13:1': [
    "Upon you my fellow servants, in the name of Messiah I confer the Priesthood of Aaron, which holds the keys of the ministering of angels, and of the gospel of repentance, and of baptism by immersion for the remission of sins; and this shall never be taken again from the earth, until the sons of Levi do offer again an offering unto the Lord in righteousness.",
  ],
  'D&C 18:10–11': [
    "Remember the worth of souls is great in the sight of God;",
    "For, behold, the Lord your Redeemer suffered death in the flesh; wherefore he suffered the pain of all men, that all men might repent and come unto him.",
  ],
  'D&C 18:15–16': [
    "And if it so be that you should labor all your days in crying repentance unto this people, and bring, save it be one soul unto me, how great shall be your joy with him in the kingdom of my Father!",
    "And now, if your joy will be great with one soul that you have brought unto me into the kingdom of my Father, how great will be your joy if you should bring many souls unto me!",
  ],
  'D&C 19:16–19': [
    "For behold, I, God, have suffered these things for all, that they might not suffer if they would repent;",
    "But if they would not repent they must suffer even as I;",
    "Which suffering caused myself, even God, the greatest of all, to tremble because of pain, and to bleed at every pore, and to suffer both body and spirit—and would that I might not drink the bitter cup, and shrink—",
    "Nevertheless, glory be to the Father, and I partook and finished my preparations unto the children of men.",
  ],
  'D&C 21:4–6': [
    "Wherefore, meaning the church, thou shalt give heed unto all his words and commandments which he shall give unto you as he receiveth them, walking in all holiness before me;",
    "For his word ye shall receive, as if from mine own mouth, in all patience and faith.",
    "For by doing these things the gates of hell shall not prevail against you; yea, and the Lord God will disperse the powers of darkness from before you, and cause the heavens to shake for your good, and his name’s glory.",
  ],
  'D&C 29:10–11': [
    "For the hour is nigh, and that which was spoken by mine apostles must be fulfilled; for as they spoke so shall it come to pass;",
    "For I will reveal myself from heaven with power and great glory, with all the hosts thereof, and dwell in righteousness with men on earth a thousand years, and the wicked shall not stand.",
  ],
  'D&C 49:15–17': [
    "And again, verily I say unto you, that whoso forbiddeth to marry is not ordained of God, for marriage is ordained of God unto man.",
    "Wherefore, it is lawful that he should have one wife, and they twain shall be one flesh, and all this that the earth might answer the end of its creation;",
    "And that it might be filled with the measure of man, according to his creation before the world was made.",
  ],
  'D&C 58:42–43': [
    "Behold, he who has repented of his sins, the same is forgiven, and I, the Lord, remember them no more.",
    "By this ye may know if a man repenteth of his sins—behold, he will confess them and forsake them.",
  ],
  'D&C 64:9–11': [
    "Wherefore, I say unto you, that ye ought to forgive one another; for he that forgiveth not his brother his trespasses standeth condemned before the Lord; for there remaineth in him the greater sin.",
    "I, the Lord, will forgive whom I will forgive, but of you it is required to forgive all men.",
    "And ye ought to say in your hearts—let God judge between me and thee, and reward thee according to thy deeds.",
  ],
  'D&C 76:22–24': [
    "And now, after the many testimonies which have been given of him, this is the testimony, last of all, which we give of him: That he lives!",
    "For we saw him, even on the right hand of God; and we heard the voice bearing record that he is the Only Begotten of the Father—",
    "That by him, and through him, and of him, the worlds are and were created, and the inhabitants thereof are begotten sons and daughters unto God.",
  ],
  'D&C 82:10': [
    "I, the Lord, am bound when ye do what I say; but when ye do not what I say, ye have no promise.",
  ],
  'D&C 84:20–22': [
    "Therefore, in the ordinances thereof, the power of godliness is manifest.",
    "And without the ordinances thereof, and the authority of the priesthood, the power of godliness is not manifest unto men in the flesh;",
    "For without this no man can see the face of God, even the Father, and live.",
  ],
  'D&C 88:118': [
    "And as all have not faith, seek ye diligently and teach one another words of wisdom; yea, seek ye out of the best books words of wisdom; seek learning, even by study and also by faith.",
  ],
  'D&C 107:8': [
    "The Melchizedek Priesthood holds the right of presidency, and has power and authority over all the offices in the church in all ages of the world, to administer in spiritual things.",
  ],
  'D&C 130:22–23': [
    "The Father has a body of flesh and bones as tangible as man’s; the Son also; but the Holy Ghost has not a body of flesh and bones, but is a personage of Spirit. Were it not so, the Holy Ghost could not dwell in us.",
    "A man may receive the Holy Ghost, and it may descend upon him and not tarry with him.",
  ],
  'D&C 131:1–4': [
    "In the celestial glory there are three heavens or degrees;",
    "And in order to obtain the highest, a man must enter into this order of the priesthood [meaning the new and everlasting covenant of marriage];",
    "And if he does not, he cannot obtain it.",
    "He may enter into the other, but that is the end of his kingdom; he cannot have an increase.",
  ],
  'D&C 135:3': [
    "Joseph Smith, the Prophet and Seer of the Lord, has done more, save Jesus only, for the salvation of men in this world, than any other man that ever lived in it. In the short space of twenty years, he has brought forth the Book of Mormon, which he translated by the gift and power of God, and has been the means of publishing it on two continents; has sent the fulness of the everlasting gospel, which it contained, to the four quarters of the earth; has brought forth the revelations and commandments which compose this book of Doctrine and Covenants, and many other wise documents and instructions for the benefit of the children of men; gathered many thousands of the Latter-day Saints, founded a great city, and left a fame and name that cannot be slain. He lived great, and he died great in the eyes of God and his people; and like most of the Lord’s anointed in ancient times, has sealed his mission and his works with his own blood; and so has his brother Hyrum. In life they were not divided, and in death they were not separated!",
  ],
};
