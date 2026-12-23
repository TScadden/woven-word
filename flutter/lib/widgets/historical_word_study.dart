import 'package:flutter/material.dart';

import '../data/strongs_lookup.dart';
import 'reader_sheet.dart';

/// A word study is a biblical concordance lookup of the historical English
/// spelling, not a reconstruction of a lost source text.
Future<void> showHistoricalWordStudy(BuildContext context, String word,
    String reference, String edition) async {
  final result = StrongLookup.shared.relatedEnglish(word);
  await showModalBottomSheet<void>(context: context, useSafeArea: true,
      isScrollControlled: true, showDragHandle: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      builder: (sheet) => SafeArea(child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          ReaderSheetHeading(title: word, subtitle: '$reference • Word study',
              icon: Icons.translate_rounded),
          const SizedBox(height: 12),
          Text(edition == 'bom1920'
              ? 'Original Hebrew wording unknown. Biblical Strong’s equivalents are shown for comparison.'
              : 'D&C is an English text. Biblical Strong’s equivalents are shown for comparison.'),
          const SizedBox(height: 14),
          FutureBuilder<List<StrongParallel>>(future: result, builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return const Text('Word study could not load. Close and tap the word again to retry.');
            }
            final entries = snapshot.data ?? const [];
            if (entries.isEmpty) {
              return const Text('No verified biblical Strong’s equivalent found for this English word.');
            }
            return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              if (!entries.any((e) => e.definition.id.startsWith('H')))
                const Padding(padding: EdgeInsets.only(bottom: 8),
                    child: Text('No verified Hebrew equivalent found; Greek biblical matches are shown.')),
              for (final item in entries) ReaderDefinitionCard(
                label: 'Strong’s ${item.definition.id} • ${item.definition.language}',
                lemma: item.definition.lemma,
                transliteration: item.definition.transliteration,
                definition: item.definition.definition,
                example: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(item.relatedWording
                      ? 'Related English wording: “${item.matchedWord}”'
                      : 'Biblical use: “${item.matchedWord}”',
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                  Text('${item.reference} · KJV'),
                  const SizedBox(height: 4),
                  Text(item.verse, style: const TextStyle(height: 1.35)),
                ]),
              ),
              const SizedBox(height: 12),
              const Text('Representative tagged KJV occurrences: CrossWire / eBible.org. Hebrew lexicon: Open Scriptures (CC BY 4.0); Greek: Ulrik Sandborg-Petersen (CC0).'),
            ]);
          }),
        ]))));
}
