import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:woven_word/data/user_data.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('two notes in a verse survive reload, clearing color and switching profiles', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final store = await UserDataStore.load(prefs);
    final data = store.data;
    final id = data.activeProfileId;
    final k = verseKey(42, 3, 16);
    data.setNote(id, 'kjv', k, 'Whole verse');
    for (final i in [0, 4]) {
      final span = HighlightSpan(verseKey: k, start: i, end: i + 3,
          anchor: i == 0 ? 'For' : 'God', color: HlColor.gold);
      data.applySpan(id, 'kjv', span);
      data.profiles[id]!.quotes[quoteKey('kjv', span)] = 'Note $i';
    }
    await store.save();
    final restored = (await UserDataStore.load(prefs)).data;
    expect(restored.profiles[id]!.quotes.values, containsAll(['Note 0', 'Note 4']));
    expect(restored.note(id, 'kjv', k), 'Whole verse');
    expect(restored.spansFor(id, 'web', k), isEmpty);
    restored.clearVerseSpans(id, 'kjv', k);
    expect(restored.profiles[id]!.quotes, hasLength(2));
    final second = restored.createProfile('Other');
    restored.setActiveProfile(second);
    expect(restored.profiles[second]?.quotes ?? {}, isEmpty);
    restored.deleteProfile(id);
    expect(restored.profiles[id], isNull);
  });
}
