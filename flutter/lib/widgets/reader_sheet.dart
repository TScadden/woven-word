import 'package:flutter/material.dart';

/// The same compact hierarchy for both editions of the scripture reader.
class ReaderSheetHeading extends StatelessWidget {
  const ReaderSheetHeading({super.key, required this.title,
    required this.subtitle, required this.icon});
  final String title, subtitle;
  final IconData icon;
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
      Container(
        width: 44, height: 44,
        decoration: BoxDecoration(color: scheme.primaryContainer,
          borderRadius: BorderRadius.circular(16)),
        child: Icon(icon, color: scheme.onPrimaryContainer),
      ),
      const SizedBox(width: 12),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: TextStyle(fontSize: 23, height: 1.15,
          fontWeight: FontWeight.w800, color: scheme.onSurface)),
        const SizedBox(height: 3),
        Text(subtitle, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600,
          color: scheme.onSurfaceVariant)),
      ])),
    ]);
  }
}

class ReaderDefinitionCard extends StatelessWidget {
  const ReaderDefinitionCard({super.key, required this.label, required this.lemma,
    required this.transliteration, required this.definition, this.example});
  final String label, lemma, transliteration, definition;
  final Widget? example;
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Color.alphaBlend(scheme.onSurface.withValues(alpha: .045), scheme.surface),
        borderRadius: BorderRadius.circular(19),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: TextStyle(color: scheme.primary,
          fontWeight: FontWeight.w800, fontSize: 13)),
        const SizedBox(height: 5),
        SelectableText(lemma, style: TextStyle(fontSize: 28,
          color: scheme.onSurface, fontWeight: FontWeight.w600)),
        Text(transliteration, style: TextStyle(color: scheme.onSurfaceVariant,
          fontSize: 15, fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        Text(definition, style: TextStyle(color: scheme.onSurface, height: 1.35)),
        if (example != null) ...[
          Divider(height: 20, color: scheme.outlineVariant),
          example!,
        ],
      ]),
    );
  }
}

class ReaderMarkQuote extends StatelessWidget {
  const ReaderMarkQuote({super.key, required this.quote});
  final String quote;
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
      decoration: BoxDecoration(color: Color.alphaBlend(scheme.onSurface.withValues(alpha: .045), scheme.surface),
        borderRadius: BorderRadius.circular(16)),
      child: Text(quote, maxLines: 5, overflow: TextOverflow.ellipsis,
        style: TextStyle(fontFamily: 'AbideLora', fontFamilyFallback: const ['serif'],
          fontSize: 17, height: 1.45, color: scheme.onSurface)),
    );
  }
}

class ReaderMarkAction extends StatelessWidget {
  const ReaderMarkAction({super.key, required this.icon, required this.title,
    required this.onTap, this.subtitle, this.destructive = false});
  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;
  final bool destructive;
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final ink = destructive ? scheme.error : scheme.onSurface;
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 6),
      minTileHeight: 48, minVerticalPadding: 5,
      leading: Icon(icon, color: ink),
      title: Text(title, style: TextStyle(color: ink, fontWeight: FontWeight.w600)),
      subtitle: subtitle == null ? null : Text(subtitle!),
      onTap: onTap,
    );
  }
}
