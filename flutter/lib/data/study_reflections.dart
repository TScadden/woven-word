import 'bible_data.dart';
import 'come_follow_me.dart';
import 'scripture_text.dart';

/// Offline, authored study material. Anchors use the core canonical book index
/// and KJV chapter/verse numbering. Never show a question about a verse outside
/// the assigned reading. Hebrew lexeme numbers are Strong's concordance;
/// Jewish traditions are explicitly distinguished from the biblical text.
class StudyInsight {
  const StudyInsight(this.kind, this.reference, this.title, this.body,
      this.sourceLabel, this.sourceUrl);
  final String kind;
  final String reference;
  final String title;
  final String body;
  final String sourceLabel;
  final String sourceUrl;
}

class StudyReflection {
  const StudyReflection(this.reference, this.question, {this.insight, this.curated = false});
  final String reference;
  final String question;
  final StudyInsight? insight;
  final bool curated;
}

// Book, chapter, first and last verses required for the question, question.
const _reflections = <(int, int, int, int, String)>[
  (22, 61, 1, 1, 'Isaiah says the Lord anointed him to bring good news and bind up broken hearts. What does this reveal about the kind of Messiah Jesus came to be?'),
  (41, 2, 7, 7, 'Why do you think Luke gives the detail of the manger? What does the humble setting of Jesus’s birth suggest about the way God works?'),
  (22, 53, 4, 5, 'What contrast does Isaiah draw between the suffering servant’s burdens and the way others see him? How does that change the way you understand Christ’s sacrifice?'),
  (18, 35, 9, 9, 'What makes the psalmist rejoice: his circumstances or the Lord’s salvation? What difference might that distinction make in your own worship?'),
  (22, 25, 8, 8, 'Isaiah pictures death swallowed up and tears wiped away. Which part of that promise gives you the most hope, and why?'),
  (35, 3, 14, 20, 'Zephaniah calls Zion to rejoice, then describes the Lord rejoicing over His people. What changes when you picture God taking joy in you rather than simply expecting you to obey?'),
  (35, 3, 17, 17, 'How does the image of God singing over His people in verse 17 change your understanding of His love?'),
  (39, 1, 1, 17, 'Matthew includes generations of very different people in Jesus’s genealogy. What does that history teach you about the people through whom God works?'),
  (39, 1, 18, 25, 'Joseph planned to act quietly and mercifully before receiving the angel’s message. What do his choices reveal about righteousness and compassion?'),
  (41, 1, 5, 17, 'Zacharias and Elisabeth had waited for a child for years. What does the angel’s announcement teach about hope when answers seem delayed?'),
  (41, 1, 18, 25, 'How do Zacharias’s questions and the angel’s response help you think about the difference between honest uncertainty and trust?'),
  (41, 1, 26, 38, 'Mary asks how the promise can happen before accepting it. What can her response teach you about faith when the path is still unclear?'),
  (41, 1, 39, 45, 'What does Elisabeth’s response to Mary teach you about recognizing and encouraging faith in others?'),
  (41, 1, 46, 55, 'In Mary’s song, whom does God lift up and whom does He bring low? What do these reversals reveal about His priorities?'),
  (41, 1, 57, 80, 'How does Zacharias move from silence to blessing God? What does his prophecy suggest about the purpose of John’s life?'),
  (39, 2, 1, 12, 'What differences do you notice between the wise men’s search for Jesus and Herod’s reaction to news of Him?'),
  (39, 2, 13, 23, 'Joseph responds to several warnings by changing his plans. What can his actions teach about acting on guidance when it is inconvenient?'),
  (41, 2, 1, 20, 'Why might the announcement have been made to shepherds? What do their responses teach about sharing good news?'),
  (41, 2, 21, 38, 'What do Simeon and Anna have in common in the way they wait for and recognize Jesus?'),
  (41, 2, 39, 52, 'What does Luke tell us about Jesus’s growth and His sense of purpose? Which kind of growth matters most to you right now?'),
  (42, 1, 1, 5, 'John describes the Word using the images of life and light. What does the light do when it encounters darkness?'),
  (42, 1, 6, 18, 'John distinguishes the witness from the Light. How can we point others toward Christ rather than toward ourselves?'),
  (42, 1, 19, 34, 'Why does John emphasize who he is not before pointing to Jesus? What does the title Lamb of God add to your understanding?'),
  (42, 1, 35, 51, 'Jesus asks the first disciples what they are seeking. How would you answer that question, and what does His invitation to come and see mean to you?'),
  (39, 3, 1, 12, 'John asks for fruits worthy of repentance. What would observable fruit look like in an ordinary day?'),
  (39, 3, 13, 17, 'Why is Jesus’s willingness to be baptized significant given John’s hesitation? What do the Father’s words reveal?'),
  (40, 1, 14, 20, 'What do the fishermen leave behind in response to Jesus’s invitation? What might discipleship ask you to set aside?'),
  (41, 3, 10, 14, 'John gives different, practical counsel to the crowds, tax collectors, and soldiers. What do their instructions have in common?'),
  (39, 4, 1, 11, 'How does Jesus answer each temptation? What does His use of scripture teach about preparing before temptation comes?'),
  (41, 4, 16, 21, 'Jesus reads Isaiah’s promise in the synagogue and relates it to His mission. Which of the people named in that passage stand out to you?'),
  (41, 5, 1, 11, 'Peter tries again after an unsuccessful night at Jesus’s invitation. What can the story teach about trusting Him after disappointment?'),
  (42, 2, 1, 11, 'What do the servants do before they see the miracle at Cana? What does that sequence teach about trust?'),
  (42, 3, 1, 17, 'Why does Nicodemus struggle with the image of being born again? What is Jesus inviting him to understand differently?'),
  (42, 4, 5, 26, 'How does Jesus’s conversation with the Samaritan woman move from ordinary water to worship and spiritual life?'),
  (39, 5, 3, 12, 'Which Beatitude challenges the world’s idea of success most strongly? What does Christ promise in its place?'),
  (39, 5, 14, 16, 'Why does Jesus describe disciples as light that others can see? How can good works glorify God without becoming a performance?'),
  (39, 5, 43, 48, 'What reason does Jesus give for loving enemies? How does the Father’s example shape the command?'),
  (41, 6, 27, 36, 'What do Jesus’s instructions about enemies and the mercy of the Father have in common?'),
  (39, 6, 5, 15, 'What priorities do you notice in the Lord’s Prayer? Which one would you like to bring more fully into your own prayers?'),
  (39, 6, 25, 34, 'How does Jesus use birds and lilies to teach about worry? What distinction does He make between seeking the kingdom and seeking security?'),
  (39, 7, 24, 27, 'Both builders hear the words. What is the difference between their responses, and how can you build on what you read?'),
  (39, 8, 5, 13, 'What does the centurion understand about authority that amazes Jesus? What is remarkable about his faith?'),
  (40, 2, 1, 12, 'Why does Jesus address forgiveness before healing the man brought by his friends? What does the friends’ persistence teach?'),
  (40, 4, 1, 20, 'What distinguishes the good soil from the other soils? Which condition of the heart would you want to cultivate?'),
  (41, 7, 36, 50, 'How does Jesus contrast the woman’s love with Simon’s hospitality? What connection does He draw between forgiveness and love?'),
  (39, 9, 35, 38, 'What does Jesus see when He looks at the crowds, and what does He invite His disciples to pray for?'),
  (39, 10, 29, 31, 'What does Jesus’s image of sparrows teach about the Father’s awareness of individuals?'),
  (40, 5, 25, 34, 'What does Jesus notice about the woman in the crowd, and how does He address her?'),
  (41, 9, 23, 26, 'What does Jesus mean by taking up a cross daily? How is that different from a single dramatic act?'),
  (39, 11, 28, 30, 'What does Jesus promise to those who come to Him with burdens? How do His gentleness and the image of a yoke belong together?'),
  (39, 12, 9, 13, 'What does Jesus’s question about doing good on the Sabbath reveal about the purpose of commandments?'),
  (41, 11, 5, 13, 'What do the examples of a persistent friend and caring parent reveal about approaching God in prayer?'),
  (39, 13, 44, 46, 'How do the buried treasure and pearl describe what people value? What does each person willingly give up?'),
  (41, 8, 43, 48, 'What makes the woman’s encounter with Jesus personal rather than merely physical?'),
  (41, 13, 6, 9, 'How does the gardener’s response in the fig-tree parable combine patience with a call to change?'),
  (39, 28, 6, 10, 'How do the women’s actions move from fear to sharing the news? What does the resurrection invite them to do?'),
  (42, 5, 1, 9, 'Why might Jesus ask the man whether he wants to be made whole? What changes when the man acts on Jesus’s words?'),
  (42, 6, 26, 35, 'What distinction does Jesus make between physical bread and the bread of life? What are you seeking from Him?'),
  (39, 14, 28, 33, 'What happens when Peter shifts his attention from Jesus to the wind? How does Jesus respond when Peter calls for help?'),
  (39, 16, 13, 20, 'Why is Peter’s answer to Jesus’s question different from what the crowd says? What does it mean to know Him personally?'),
  (39, 17, 1, 9, 'What does the Father ask the disciples to do after the transfiguration? How might hearing Christ change your study?'),
  (39, 18, 21, 35, 'What makes the forgiven servant’s treatment of his fellow servant so striking? How does receiving mercy change our obligations?'),
  (41, 10, 25, 37, 'Which characters see the wounded man, and which one acts? What definition of neighbor emerges from the story?'),
  (42, 7, 37, 39, 'Jesus invites the thirsty to come to Him. How does John explain the image of living water?'),
  (42, 8, 1, 11, 'How does Jesus respond to the woman and to her accusers? What do His words teach about mercy and responsibility?'),
  (42, 9, 1, 7, 'How does Jesus redirect the disciples’ question about blame? What does His response suggest about how to meet another person’s suffering?'),
  (42, 10, 11, 18, 'How does the good shepherd differ from someone hired to watch the sheep? What does Jesus’s willingness to give His life reveal?'),
  (41, 15, 11, 32, 'What does the father do before the younger son can finish his speech? How does the older son’s response contrast with his father’s?'),
  (42, 11, 21, 35, 'How does Jesus respond to Martha’s faith and Mary’s grief? What can both encounters teach about His character?'),
  (39, 20, 1, 16, 'Why do the workers who began early complain? What does the landowner’s generosity challenge you to reconsider?'),
  (39, 21, 28, 32, 'Which son actually does his father’s will? What does the contrast suggest about words and action?'),
  (39, 22, 34, 40, 'How do the two greatest commandments relate to each other? What would it look like to live them together?'),
  (39, 25, 31, 46, 'Which small acts does the King call service to Himself? What does that change about how you see everyday opportunities?'),
  (42, 13, 1, 17, 'What does Jesus’s act of washing feet teach about authority and greatness?'),
  (42, 14, 15, 27, 'What does Jesus promise about the Comforter, and how is His peace different from what the world gives?'),
  (42, 15, 1, 8, 'What does the branch need in order to bear fruit? What might abiding in Christ look like in daily life?'),
  (42, 17, 20, 23, 'Who is included in Jesus’s prayer for unity? What does that reveal about His concern for future disciples?'),
  (41, 22, 39, 46, 'How does Jesus express His own desire while yielding to the Father’s will? What does that teach about prayer?'),
  (41, 23, 33, 43, 'What do Jesus’s words to His enemies and the man beside Him reveal about mercy in suffering?'),
  (42, 20, 11, 18, 'What changes for Mary when Jesus calls her by name? What does He ask her to do next?'),
  (42, 21, 15, 19, 'What connection does Jesus make between Peter’s love and caring for His sheep?'),
  (43, 2, 37, 47, 'What practical changes follow the people’s response to Peter’s message? What does their community teach about discipleship?'),
  (43, 9, 10, 19, 'What makes Ananias’s obedience difficult? How does his willingness change Saul’s experience?'),
  (43, 10, 34, 35, 'What does Peter learn about God’s impartiality? How might that change who you see as belonging?'),
  (44, 5, 1, 5, 'How does Paul connect difficulty, endurance, character, and hope? Which link in that progression stands out?'),
  (44, 8, 35, 39, 'Which things does Paul say cannot separate us from God’s love? What difference does that assurance make when circumstances are hard?'),
  (45, 13, 4, 7, 'Which description of charity would make the biggest change in one of your relationships?'),
  (45, 15, 20, 22, 'Why does Paul connect Christ’s resurrection with the hope of resurrection for others?'),
  (46, 12, 7, 10, 'How does Paul’s experience challenge the idea that strength means having no weakness?'),
  (47, 5, 22, 25, 'Which fruit of the Spirit do you want to cultivate, and how does Paul contrast it with the desires described earlier?'),
  (48, 6, 10, 18, 'Which piece of the armor of God corresponds to something you can practice today?'),
  (49, 4, 6, 9, 'What does Paul place alongside prayer when he speaks about peace?'),
  (50, 3, 12, 17, 'What do the virtues Paul asks believers to put on have in common?'),
  (51, 5, 16, 18, 'How could rejoicing, praying, and giving thanks fit into an ordinary day?'),
  (53, 4, 12, 16, 'What does Paul ask Timothy to model despite his youth? Which area would you like to strengthen?'),
  (57, 11, 1, 3, 'How does the writer describe faith in relation to what we cannot yet see?'),
  (58, 1, 5, 8, 'What does James say about asking God for wisdom, and what kind of trust does he describe?'),
  (58, 2, 14, 18, 'How does James distinguish saying we have faith from showing it?'),
  (59, 1, 6, 9, 'What image does Peter use for faith tested by hardship? What does he say is more valuable than gold?'),
  (61, 4, 7, 12, 'Why does John connect loving others with knowing God?'),
  (65, 21, 1, 5, 'Which promise in the vision of the new creation brings you the most comfort?'),
  (0, 1, 26, 28, 'What does creation in God’s image suggest about the dignity and responsibility of every person?'),
  (0, 2, 7, 7, 'How does the story of humanity formed from the ground and receiving life from God hold humility and divine worth together?'),
  (0, 3, 8, 10, 'Why do the people hide when God calls? What does His question invite them to do?'),
  (0, 4, 8, 10, 'How does Cain respond to responsibility for his brother? What does this story teach about concern for others?'),
  (0, 6, 8, 9, 'How does Noah’s character contrast with the world around him?'),
  (0, 9, 11, 17, 'What purpose does the rainbow serve in the covenant account? What does remembering a promise change?'),
  (0, 11, 1, 9, 'What do the builders of Babel hope to achieve, and how does that goal shape their choices?'),
  (0, 12, 1, 3, 'What does Abram leave behind, and what does God promise will come through him?'),
  (0, 15, 5, 6, 'How does God use the stars to help Abram imagine a promise that seems impossible?'),
  (0, 22, 11, 14, 'What does the name Abraham gives the place reveal about what he learned there?'),
  (0, 28, 10, 17, 'How does Jacob’s dream change his view of the place where he stopped?'),
  (0, 32, 24, 30, 'What does Jacob seek in his encounter, and why is his changed name significant?'),
  (0, 39, 7, 12, 'What reasons does Joseph give for refusing the temptation? What do they reveal about his loyalties?'),
  (0, 45, 4, 8, 'How does Joseph describe his painful past when speaking to his brothers? What does that teach about reconciliation without denying harm?'),
  (1, 3, 7, 12, 'What does God say He has seen and heard, and what does He call Moses to do in response?'),
  (1, 3, 13, 14, 'What does Moses want to know about God before going to Israel? What meaning do you find in God’s reply?'),
  (1, 12, 11, 14, 'What details of the Passover prepare the people to leave Egypt? What does remembrance preserve?'),
  (1, 13, 8, 9, 'Why are parents told to recount the Exodus personally to their children?'),
  (1, 14, 13, 16, 'What does Moses say to the fearful people, and what does God tell them to do next? How do faith and action work together?'),
  (1, 16, 14, 21, 'Why are the people told to gather manna according to their need? What might daily dependence on God teach?'),
  (1, 20, 8, 11, 'How is Sabbath rest connected with God’s work of creation?'),
  (2, 19, 17, 18, 'How does the command to love your neighbor connect with the warning against resentment?'),
  (4, 6, 4, 9, 'Where and when does Moses ask Israel to remember God’s words? How could you make remembrance part of daily life?'),
  (4, 30, 15, 20, 'What choices does Moses set before Israel, and how does he describe choosing life?'),
  (5, 1, 7, 9, 'What does God link to courage in His counsel to Joshua?'),
  (5, 24, 14, 15, 'Why does Joshua emphasize choosing whom to serve? What does a deliberate choice change?'),
  (7, 1, 16, 17, 'What does Ruth promise Naomi, and what does that reveal about committed love?'),
  (8, 3, 9, 10, 'How does Samuel learn to recognize the Lord’s voice, and what does his response teach about listening?'),
  (8, 16, 6, 7, 'How does God’s way of seeing differ from Samuel’s first impression?'),
  (9, 7, 18, 22, 'How does David respond to God’s promise, and what does his prayer reveal about gratitude?'),
  (10, 3, 5, 12, 'What does Solomon ask for instead of wealth or long life? How does that request reveal his priorities?'),
  (10, 19, 11, 13, 'What contrast does Elijah experience between dramatic events and the quiet voice?'),
  (11, 5, 9, 14, 'Why does Naaman initially resist the instruction, and what changes when he listens?'),
  (16, 4, 13, 16, 'What does Mordecai ask Esther to consider about her circumstances? How does she respond to the risk?'),
  (17, 19, 25, 27, 'What hope does Job express while he is suffering?'),
  (18, 23, 1, 4, 'How does the shepherd’s presence change the image of the dark valley?'),
  (18, 46, 1, 3, 'Why can the psalmist speak of refuge even when the world feels unstable?'),
  (18, 51, 10, 12, 'What does the psalmist ask God to renew within him, beyond simply removing consequences?'),
  (19, 3, 5, 6, 'What is the difference between trusting the Lord and leaning exclusively on your own understanding?'),
  (22, 6, 5, 8, 'How does Isaiah move from recognizing his own inadequacy to volunteering for God’s work?'),
  (22, 7, 14, 14, 'What does the name Immanuel communicate about God’s presence? How might that promise encourage you?'),
  (22, 9, 6, 7, 'Which title given to the promised ruler stands out to you, and what does it communicate?'),
  (22, 40, 28, 31, 'What contrast does Isaiah draw between human exhaustion and the strength of those who wait upon the Lord?'),
  (22, 43, 1, 2, 'God promises to be with His people through waters and fire. How is presence different from a promise that hardship will never come?'),
  (22, 49, 14, 16, 'How does Isaiah answer Zion’s fear of being forgotten? What image communicates the Lord’s remembrance?'),
  (22, 55, 8, 9, 'What does Isaiah’s comparison of heaven and earth suggest about the limits of our perspective?'),
  (23, 31, 31, 34, 'How does the promised new covenant move God’s law from outward instruction to inward commitment?'),
  (25, 36, 25, 27, 'What does the image of a new heart communicate about God’s work of inner transformation?'),
  (26, 3, 16, 18, 'How do the three men express faith while acknowledging that deliverance might not come as they hope?'),
  (26, 6, 10, 11, 'How does Daniel continue his prayer practice under pressure?'),
  (31, 4, 1, 11, 'What does the plant teach Jonah about God’s concern for Nineveh?'),
  (32, 6, 8, 8, 'How do doing justice, loving mercy, and walking humbly belong together?'),
  (34, 3, 17, 19, 'What makes Habakkuk’s rejoicing especially remarkable in the circumstances he describes?'),
  (38, 3, 10, 10, 'What invitation and promise does Malachi connect to bringing the tithes? What does trusting God with resources mean to you?'),
];

// Book, chapter, KJV verse, UXLC verse (superscriptions may differ),
// displayed word, transliteration, Strong's Hebrew number, contextual note.
const _hebrew = <(int, int, int, int, String, String, String, String)>[
  (35, 3, 14, 14, 'רָנִּי', 'ranni', '7442', 'A call to sing or cry out in joy. The command is not merely to feel happy inwardly; it calls Zion to express joy aloud. Notice the cluster of joyful commands in this verse.'),
  (22, 61, 1, 1, 'מָשַׁח', 'māshaḥ', '4886', 'To anoint, often by applying oil. Isaiah links being anointed with being sent to comfort and free others. The title Messiah also comes from this Hebrew root.'),
  (22, 25, 8, 8, 'לָנֶצַח', 'lāneṣaḥ', '5331', 'In this phrase, the word points to lasting duration: forever. Isaiah’s promise is not only that death will be defeated, but that the defeat will endure.'),
  (0, 2, 7, 7, 'הָאֲדָמָה', 'hāʾădāmāh', '127', 'The ground or soil. The Hebrew words for human (adam) and ground (adamah) sound alike; the verse pairs humanity’s earthly origin with the life God breathes into it.'),
  (0, 1, 1, 1, 'בְּרֵאשִׁית', 'berēʾshīt', '7225', 'The word for beginning occurs with a prefixed preposition meaning in or at. The verse opens by locating creation in its beginning, and the first Hebrew verb is God\'s action.'),
  (0, 1, 27, 27, 'בְּצֶלֶם', 'betselem', '6754', 'An image or likeness. The repeated language of image in verse 27 makes human dignity central to the creation account.'),
  (0, 3, 9, 9, 'אַיֶּכָּה', 'ayyekkāh', '335', 'A form of the interrogative where? with a second-person suffix. In this narrative, God addresses the hiding human directly rather than beginning with an accusation.'),
  (0, 6, 8, 8, 'חֵן', 'ḥēn', '2580', 'Favor or grace. Noah finds favor in the Lord’s eyes; the word emphasizes favor received rather than a title Noah gives himself.'),
  (0, 9, 13, 13, 'קַשְׁתִּי', 'qashtī', '7198', 'My bow. The Hebrew noun can refer to a bow used for shooting and to the bow seen in the clouds. In this context it becomes the sign of a covenant.'),
  (0, 15, 6, 6, 'צְדָקָה', 'tsedāqāh', '6666', 'Righteousness or rightness. The verse links Abram’s trust in God with what God counts to him as righteousness.'),
  (1, 3, 14, 14, 'אֶהְיֶה', 'ʾehyeh', '1961', 'A first-person form of the verb to be or become. It can be rendered I am or I will be, depending on context. Compare God’s assurance of being with Moses in verse 12.'),
  (1, 20, 8, 8, 'זָכוֹר', 'zākhor', '2142', 'Remember. The Sabbath command begins with an active call to remember, tying the weekly practice to what God has done.'),
  (4, 6, 4, 4, 'שְׁמַע', 'shemaʿ', '8085', 'Hear or listen; in context hearing calls for attention and response. The same word gives the Shema prayer its familiar name.'),
  (7, 1, 16, 16, 'עַמֵּךְ', 'ʿammēkh', '5971', 'Your people. Ruth’s pledge uses the vocabulary of peoplehood as well as personal loyalty: she binds her future to Naomi’s people and God.'),
  (18, 23, 1, 1, 'רֹעִי', 'rōʿī', '7462', 'My shepherd. The word derives from the verb for tending or pasturing a flock; the personal suffix makes the image a relationship of care.'),
  (18, 51, 10, 12, 'לֵב', 'lēv', '3820', 'Heart, including the inner life of thought, will, and feeling. The psalm’s prayer for a clean heart asks for deep renewal, not simply outward appearances.'),
  (22, 7, 14, 14, 'עִמָּנוּ אֵל', 'ʿimmānū ʾēl', '410', 'The name contains a phrase meaning God is with us. El is a Hebrew word for God. The name is a sign within Isaiah’s own setting and is also applied to Jesus in Matthew 1:23.'),
  (22, 53, 4, 4, 'חֳלָיֵנוּ', 'ḥŏlāyēnū', '2483', 'Our sicknesses or infirmities. The KJV uses griefs here. The bodily language helps make the servant’s burden concrete; it is paired with sorrows in the same verse.'),
  (22, 40, 31, 31, 'וְקוֹיֵ', 'veqovē', '6960', 'Those who wait or hope. This is a form of a verb that can express expectation; the verse portrays waiting on the Lord as active hope rather than mere delay.'),
  (32, 6, 8, 8, 'חֶסֶד', 'ḥesed', '2617', 'Kindness, mercy, or faithful love. Micah pairs loving this quality with acting justly and walking humbly, rather than treating mercy as a feeling alone.'),
  (38, 3, 10, 10, 'הַמַּעֲשֵׂר', 'hammaʿăśēr', '4643', 'The tithe or tenth part. In the passage it is brought into the storehouse, connecting worship with provision for the community.'),
];

// Book, chapter, verse, tradition title, explanation, named source, source URL.
const _traditions = <(int, int, int, String, String, String, String)>[
  (1, 13, 8, 'Passover remembrance', 'The Mishnah makes the Exodus personal at the Passover meal: each generation is to regard itself as having left Egypt. It grounds this practice in Exodus 13:8, where the parent recounts what God did for them.', 'Mishnah Pesachim 10:5', 'https://www.sefaria.org/Mishnah_Pesachim.10.5'),
  (4, 6, 4, 'The Shema', 'Deuteronomy 6:4–9 forms the opening passage of the Shema, a central Jewish prayer. The Mishnah discusses reciting it in the evening and morning, connected to the instructions about lying down and rising.', 'Mishnah Berakhot 1:1–3', 'https://www.sefaria.org/Mishnah_Berakhot.1.1-3'),
  (39, 22, 37, 'The Shema', 'Jesus’s answer invokes Deuteronomy 6:5, the command to love God within the Shema. In Jewish tradition the passage is recited as part of accepting God’s kingship; the Mishnah connects this with accepting the commandments.', 'Mishnah Berakhot 2:2', 'https://www.sefaria.org/Mishnah_Berakhot.2.2'),
  (42, 7, 37, 'Water at the Feast of Booths', 'The Mishnah preserves a description of a Temple water-pouring ritual during Sukkot. John 7 places Jesus’s invitation to the thirsty at that festival, giving the image of living water a vivid cultural setting. The later Mishnah is context, not proof of what every listener understood.', 'Mishnah Sukkah 4:9', 'https://www.sefaria.org/Mishnah_Sukkah.4.9'),
  (2, 16, 30, 'Yom Kippur and reconciliation', 'Rabbinic tradition distinguishes offenses against God from offenses against another person. The Mishnah teaches that the latter require seeking reconciliation with the person harmed, connecting this teaching to Leviticus 16:30.', 'Mishnah Yoma 8:9', 'https://www.sefaria.org/Mishnah_Yoma.8.9'),
  (39, 5, 23, 'Reconciliation and worship', 'A later rabbinic teaching likewise emphasizes making peace with the person harmed before seeking atonement. It is a useful parallel to Jesus’s instruction about first reconciling with a brother or sister; it is not a claim that He was quoting the Mishnah.', 'Mishnah Yoma 8:9', 'https://www.sefaria.org/Mishnah_Yoma.8.9'),
];

const _external = <String, String>{
  'Moses 1': 'What does God tell Moses about his identity, and how does that knowledge shape his response to temptation?',
  'Moses 2': 'What patterns do you notice in the days of Creation, and what do they teach about God’s purposes?',
  'Moses 3': 'What does God’s care for the garden suggest about our responsibilities within creation?',
  'Moses 4': 'How do the choices in this chapter reveal the difference between God’s plan and the adversary’s?',
  'Moses 5': 'How does the angel help Adam understand why he offers sacrifice?',
  'Moses 6': 'How does the Lord respond to Enoch’s concern about his weakness?',
  'Moses 7': 'Why does Enoch wonder at God’s tears, and what does God’s response reveal about His love?',
  'Moses 8': 'What does Noah’s response to God reveal about courage when others do not listen?',
  'Abraham 1': 'What desires lead Abraham to seek a different way of life, and how do his experiences shape them?',
  'Abraham 2': 'What responsibilities accompany God’s promises to Abraham?',
  'Abraham 3': 'What does the account of the council teach about agency and the purpose of mortal life?',
  'Abraham 4': 'What do the repeated acts of organizing and preparing teach about the Creation?',
  'Abraham 5': 'What relationships and responsibilities are established in the garden?',
  'Joseph Smith—Matthew 1': 'What signs and invitations to watchfulness stand out in this chapter, and how can you prepare without becoming fearful?',
};

String _ref(BibleData data, int ch, int first, int last) =>
    '${data.refName(ch, first)}${last > first ? '–$last' : ''}';

bool _contains(ReadingPart part, BibleData data, int book, int chapter, int first, int last) {
  final ch = part.chapter;
  if (ch == null || ch < 0 || ch >= data.chapters.length) return false;
  final c = data.chapters[ch];
  return c.b == book && c.c == chapter && part.first <= first && part.last >= last;
}

// Keep only Hebrew consonants. UXLC is in Hebrew versification and includes
// pointing and cantillation. Guard against wrong verse, missing Hebrew asset,
// and ScriptureText's normal KJV fallback before showing any word insight.
String _consonants(String value) => value.replaceAll(RegExp(r'[^\u05d0-\u05ea]'), '');

StudyInsight? _insight(BibleData data, ScriptureText texts, List<ReadingPart> parts) {
  for (final part in parts) {
    if (part.chapter == null) continue;
    final ch = part.chapter!;
    if (texts.hasTranslation(WwTranslation.hebrew)) {
      for (final (b, c, v, hv, word, transliteration, strongs, note) in _hebrew) {
        if (!_contains(part, data, b, c, v, v)) continue;
        final verses = texts.chapterVerses(WwTranslation.hebrew, data, ch);
        if (hv < 1 || hv > verses.length ||
            !_consonants(verses[hv - 1]).contains(_consonants(word))) {
          continue;
        }
        return StudyInsight('Hebrew word study', data.refName(ch, v),
            '$word · $transliteration', note, "Strong’s H$strongs",
            'https://biblehub.com/strongs/hebrew/$strongs.htm');
      }
    }
    for (final (b, c, v, title, note, source, url) in _traditions) {
      if (_contains(part, data, b, c, v, v)) {
        return StudyInsight('Jewish tradition', data.refName(ch, v), title, note, source, url);
      }
    }
  }
  return null;
}

/// Context for the exact verse and Strong’s identifier, if curated and
/// verified against the original-language verse. Generic dictionary glosses
/// never acquire a speculative historical claim.
StudyInsight? readerWordContext(BibleData data, ScriptureText texts, int ch,
    int v, Set<String> ids) {
  if (ch < 0 || ch >= data.chapters.length ||
      !texts.hasTranslation(WwTranslation.hebrew)) { return null; }
  final chapter = data.chapters[ch];
  for (final (b, c, verse, hv, word, transliteration, strongs, note) in _hebrew) {
    if (b != chapter.b || c != chapter.c || verse != v ||
        !ids.contains('H$strongs')) { continue; }
    final lines = texts.exactChapterVerses(WwTranslation.hebrew, data, ch);
    if (hv < 1 || hv > lines.length ||
        !_consonants(lines[hv - 1]).contains(_consonants(word))) { continue; }
    return StudyInsight('Hebrew word study', data.refName(ch, v),
        '$word · $transliteration', note, 'Strong’s H$strongs',
        'https://biblehub.com/strongs/hebrew/$strongs.htm');
  }
  return null;
}

StudyInsight? readerVerseTradition(BibleData data, int ch, int v) {
  if (ch < 0 || ch >= data.chapters.length) return null;
  final chapter = data.chapters[ch];
  for (final (b, c, verse, title, note, source, url) in _traditions) {
    if (b == chapter.b && c == chapter.c && verse == v) {
      return StudyInsight('Jewish tradition', data.refName(ch, v), title, note, source, url);
    }
  }
  return null;
}

/// Returns one optional insight and one reflection tied to actual assigned
/// text, including days without a new reading and external scripture lessons.
StudyReflection studyReflection(BibleData data, ScriptureText texts, int week,
    int day, List<ReadingPart> parts) {
  final all = dailyPlan(data, week).expand((p) => p).toList();
  if (day == 6) {
    final first = all.firstOrNull?.label ?? lessons[week].title;
    final last = all.lastOrNull?.label ?? first;
    final prompt = first == last
        ? 'Revisit $first. Which verse changed the way you understand this reading, and why would you share it with someone at church?'
        : 'Compare $first with $last. What connection or contrast stood out this week? Pick one verse to share and explain why it matters.';
    return StudyReflection('Weekly review', prompt);
  }
  final revisit = parts.isEmpty;
  final selected = revisit && all.isNotEmpty
      ? <ReadingPart>[all[day % all.length]] : parts;
  if (selected.isEmpty) {
    return StudyReflection(lessons[week].title,
        'Read the assigned lesson and identify a specific verse you want to understand better.');
  }
  final insight = _insight(data, texts, selected);
  // Curated questions are used only when the day's actual range contains every
  // required verse. A split chapter can never receive a later passage's question.
  if (!revisit) {
    for (final part in selected) {
      if (part.chapter == null) {
        final q = _external[part.label];
        if (q != null) return StudyReflection(part.label, q, insight: insight, curated: true);
        continue;
      }
      for (final (b, c, a, z, q) in _reflections) {
        if (_contains(part, data, b, c, a, z)) {
          return StudyReflection(_ref(data, part.chapter!, a, z), q,
              insight: insight, curated: true);
        }
      }
    }
  }
  final part = selected.first;
  final ch = part.chapter;
  if (ch == null) {
    return StudyReflection(part.label,
        revisit ? 'Revisit ${part.label}. Which detail of God’s guidance in this chapter can you explain in your own words?'
            : (_external[part.label] ?? 'In ${part.label}, which event or teaching changes your understanding of God’s work?'),
        insight: insight);
  }

  // Text-grounded fallback for a passage without a curated question: select
  // a real verse (not a model-generated quote) and quote a short exact excerpt.
  // Vary the task while identifying the verse and its reading explicitly.
  final verses = texts.chapterVerses(WwTranslation.kjv, data, ch);
  final end = part.last < verses.length ? part.last : verses.length;
  final candidates = <int>[
    for (var v = part.first; v <= end; v++)
      if (verses[v - 1].trim().split(RegExp(r'\s+')).length >= 6) v,
  ];
  final v = candidates.isNotEmpty ? candidates[(week + day) % candidates.length] : part.first;
  final reference = _ref(data, ch, part.first, part.last);
  final verseRef = data.refName(ch, v);
  if (v < 1 || v > verses.length || verses[v - 1].trim().isEmpty) {
    return StudyReflection(reference, 'Read $reference. Which specific verse or detail best explains what is happening here?', insight: insight);
  }
  final words = verses[v - 1].trim().split(RegExp(r'\s+'));
  final excerpt = words.take(14).join(' ') + (words.length > 14 ? '…' : '');
  final task = switch (day % 6) {
    0 => 'What does the surrounding reading help you understand about these words?',
    1 => 'What do these words reveal about the people, events, or teaching in this passage?',
    2 => 'How would you explain these words in your own language without losing their meaning?',
    3 => 'Find another verse in this reading that adds to or contrasts with these words. What do you notice?',
    4 => 'Which detail in the rest of the passage gives these words more meaning?',
    _ => 'What is one lesson you can draw from these words in their context, and how could you live it?',
  };
  return StudyReflection(verseRef,
      '${revisit ? 'Revisit' : 'Consider'} $verseRef (KJV): “$excerpt” $task',
      insight: insight);
}
