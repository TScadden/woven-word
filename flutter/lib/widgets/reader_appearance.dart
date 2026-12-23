import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum ReadingPalette {
  followApp('Match app'), dark('Dark'), paper('Paper'), light('Light');
  const ReadingPalette(this.label);
  final String label;
}

/// Presentation only; no reader progress or verse data changes.
class ReaderAppearance {
  const ReaderAppearance({this.size = 20, this.palette = ReadingPalette.followApp});
  final double size;
  final ReadingPalette palette;

  static const sizeKey = 'abide.reader.fontSize';
  static const paletteKey = 'abide.reader.palette';

  static Future<ReaderAppearance> load() async {
    final prefs = await SharedPreferences.getInstance();
    final size = prefs.getDouble(sizeKey) ?? 20;
    final palette = ReadingPalette.values.where((p) => p.name == prefs.getString(paletteKey)).firstOrNull;
    return ReaderAppearance(size: size.isFinite ? size.clamp(16.0, 32.0) : 20,
      palette: palette ?? ReadingPalette.followApp);
  }

  Future<void> save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(sizeKey, size);
    await prefs.setString(paletteKey, palette.name);
  }

  ThemeData theme(ThemeData base) {
    final title = base.appBarTheme.titleTextStyle ??
        base.textTheme.titleLarge ?? const TextStyle(fontSize: 22);
    if (palette == ReadingPalette.followApp) {
      return base.copyWith(appBarTheme: base.appBarTheme.copyWith(
        titleTextStyle: title.copyWith(fontFamily: 'Roboto',
          color: base.colorScheme.onSurface)));
    }
    final dark = palette == ReadingPalette.dark;
    final background = switch (palette) {
      ReadingPalette.dark => const Color(0xff101b23),
      ReadingPalette.paper => const Color(0xfff6eedb),
      ReadingPalette.light => const Color(0xfffbfcff),
      ReadingPalette.followApp => base.colorScheme.surface,
    };
    final ink = dark ? const Color(0xffedf5f8) : const Color(0xff242b30);
    final scheme = ColorScheme.fromSeed(seedColor: const Color(0xff227ec1),
      brightness: dark ? Brightness.dark : Brightness.light).copyWith(
        surface: background, onSurface: ink);
    return ThemeData(useMaterial3: true, colorScheme: scheme,
      scaffoldBackgroundColor: background, appBarTheme: base.appBarTheme.copyWith(
        backgroundColor: background, foregroundColor: ink,
        titleTextStyle: title.copyWith(fontFamily: 'Roboto', color: ink)),
      filledButtonTheme: base.filledButtonTheme, outlinedButtonTheme: base.outlinedButtonTheme,
      textButtonTheme: base.textButtonTheme, navigationBarTheme: base.navigationBarTheme);
  }

  TextStyle textStyle(BuildContext context) => TextStyle(
    fontFamily: 'AbideLora', fontFamilyFallback: const ['serif'], fontSize: size,
    height: 1.65, color: Theme.of(context).colorScheme.onSurface);
}

Future<ReaderAppearance?> chooseReaderAppearance(BuildContext context, ReaderAppearance current) =>
    showModalBottomSheet<ReaderAppearance>(context: context, useSafeArea: true,
      isScrollControlled: true, showDragHandle: true, builder: (context) {
        var size = current.size;
        var palette = current.palette;
        return StatefulBuilder(builder: (context, update) {
          final resolved = ReaderAppearance(size: size, palette: palette);
          return Theme(data: resolved.theme(Theme.of(context)), child: Builder(builder: (context) {
            return Material(color: Theme.of(context).colorScheme.surface,
              child: SafeArea(child: SingleChildScrollView(padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  const Text('Reading appearance', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 16),
                  Text('Text size • ${size.round()}'),
                  Slider(value: size, min: 16, max: 32, divisions: 8,
                    semanticFormatterCallback: (value) => '${value.round()} points',
                    onChanged: (v) => update(() => size = v)),
                  const Text('Reading theme', style: TextStyle(fontWeight: FontWeight.w700)),
                  Wrap(spacing: 8, children: [
                    for (final p in ReadingPalette.values)
                      ChoiceChip(label: Text(p.label), selected: p == palette,
                        onSelected: (_) => update(() => palette = p)),
                  ]),
                  const SizedBox(height: 16),
                  Text('Let there be light.', style: resolved.textStyle(context)),
                  const SizedBox(height: 20),
                  FilledButton(onPressed: () => Navigator.pop(context, resolved), child: const Text('Done', style: TextStyle(fontFamily: 'Roboto'))),
                ]))));
          }));
        });
      });

mixin ReaderAppearanceState<T extends StatefulWidget> on State<T> {
  ReaderAppearance appearance = const ReaderAppearance();

  @override
  void initState() {
    super.initState();
    ReaderAppearance.load().then((value) {
      if (mounted) setState(() => appearance = value);
    }).catchError((Object _) {});
  }

  Future<void> readingAppearance() async {
    final value = await chooseReaderAppearance(context, appearance);
    if (!mounted || value == null) return;
    setState(() => appearance = value);
    try {
      await value.save();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not save reading appearance.')));
      }
    }
  }
}
