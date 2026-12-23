import 'package:flutter/material.dart';

import '../data/chapter_completion.dart';
import '../data/user_data.dart';
import 'study_bubble.dart';

/// Completion is deliberately manual and occurs only when the reader's
/// end-of-text footer is tapped. No scrolling, opening a scan or navigating
/// between chapters changes completion records.
class ChapterCompletionFooter extends StatefulWidget {
  const ChapterCompletionFooter({
    super.key,
    required this.store,
    required this.completionKey,
    required this.label,
    this.unit = 'chapter',
  });
  final UserDataStore store;
  final String completionKey;
  final String label, unit;

  @override
  State<ChapterCompletionFooter> createState() =>
      _ChapterCompletionFooterState();
}

class _ChapterCompletionFooterState extends State<ChapterCompletionFooter> {
  bool saving = false;
  bool get completed => widget.store.data.chapterCompleted(
    widget.store.data.activeProfileId,
    widget.completionKey,
  );

  Future<void> _toggle() async {
    if (saving) return;
    final store = widget.store;
    final model = store.data;
    final profile = model.activeProfileId;
    final key = widget.completionKey;
    final previous = model.chapterCompleted(profile, key);
    setState(() => saving = true);
    model.setChapterCompleted(profile, key, !previous);
    try {
      await store.save();
    } catch (_) {
      // Undo only this mutation, and never mutate a replaced live model.
      if (identical(model, store.data)) {
        model.setChapterCompleted(profile, key, previous);
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not save reading progress. Try again.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    // While saving do not claim a status until the confirmed local write.
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 18),
      child: StudyRaisedPanel(
        face: colors.secondaryContainer,
        edge: Color.lerp(colors.secondaryContainer, colors.onSurface, .2)!,
        radius: 24,
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Icon(
              completed && !saving
                  ? Icons.check_circle_rounded
                  : Icons.auto_stories_rounded,
              color: colors.primary,
              size: 32,
            ),
            const SizedBox(height: 8),
            Text(
              widget.label,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: colors.onSecondaryContainer,
                fontSize: 18,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              saving
                  ? 'Saving to this device…'
                  : completed
                  ? 'Marked complete'
                  : 'Finished reading? Keep track of your scripture study.',
              textAlign: TextAlign.center,
              style: TextStyle(color: colors.onSecondaryContainer),
            ),
            const SizedBox(height: 14),
            StudyBubble(
              key: ValueKey(
                completed && !saving
                    ? 'chapter-completion-undo'
                    : 'chapter-completion-mark',
              ),
              face: completed && !saving
                  ? colors.surfaceContainerHighest
                  : colors.primary,
              edge: Color.lerp(
                completed && !saving
                    ? colors.surfaceContainerHighest
                    : colors.primary,
                colors.onSurface,
                .22,
              )!,
              onPressed: saving ? null : _toggle,
              haptics: false,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    completed && !saving
                        ? Icons.undo_rounded
                        : Icons.check_rounded,
                    color: studyInkOn(
                      completed && !saving
                          ? colors.surfaceContainerHighest
                          : colors.primary,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      completed && !saving
                          ? 'Undo ${widget.unit} completion'
                          : 'Mark ${widget.unit} complete',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: studyInkOn(
                          completed && !saving
                              ? colors.surfaceContainerHighest
                              : colors.primary,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The numeric caption remains the same, including for existing chapter chips;
/// the accessible completion state is appended and the check is not color-only.
class ChapterCompletionChip extends StatelessWidget {
  const ChapterCompletionChip({
    super.key,
    required this.number,
    required this.completed,
    required this.onPressed,
    this.unit = 'Chapter',
  });
  final int number;
  final bool completed;
  final VoidCallback onPressed;
  final String unit;

  @override
  Widget build(BuildContext context) => Semantics(
    label: '$unit $number, ${completed ? "complete" : "not complete"}',
    button: true,
    excludeSemantics: true,
    onTap: onPressed,
    child: ActionChip(
      label: Text('$number'),
      avatar: completed
          ? Icon(
              Icons.check_circle_rounded,
              color: Theme.of(context).colorScheme.primary,
              size: 18,
            )
          : null,
      onPressed: onPressed,
    ),
  );
}

class ChapterProgressCaption extends StatelessWidget {
  const ChapterProgressCaption({
    super.key,
    required this.progress,
    required this.unit,
    this.compact = false,
    this.color,
  });
  final ChapterReadingProgress progress;
  final String unit;
  final bool compact;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Semantics(
      label:
          '${progress.completed} of ${progress.total} $unit read, ${progress.percentage}',
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: compact
            ? CrossAxisAlignment.stretch
            : CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            compact
                ? '${progress.percentage} read'
                : '${progress.completed} / ${progress.total} $unit read',
            textAlign: compact ? TextAlign.center : TextAlign.start,
            style: TextStyle(
              color: color ?? colors.onSurfaceVariant,
              fontWeight: FontWeight.w700,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 4),
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: LinearProgressIndicator(
              value: progress.fraction,
              minHeight: compact ? 5 : 7,
              color: colors.primary,
              backgroundColor: colors.surfaceContainerHighest,
            ),
          ),
        ],
      ),
    );
  }
}

/// Explicit shortcut within the selected book: first unfinished chapter,
/// never implicitly marks earlier chapters complete.
class NextUnreadButton extends StatelessWidget {
  const NextUnreadButton({
    super.key,
    required this.unit,
    required this.number,
    this.onPressed,
  });
  final String unit;
  final int? number;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final face = colors.secondaryContainer;
    final ink = studyInkOn(face);
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
      child: number == null
          ? Text(
              'All ${unit}s read',
              style: const TextStyle(fontWeight: FontWeight.w700),
            )
          : StudyBubble(
              face: face,
              edge: Color.lerp(face, colors.onSurface, .2)!,
              minHeight: 44,
              depth: 3,
              haptics: false,
              onPressed: onPressed,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.next_plan_rounded, color: ink),
                  const SizedBox(width: 7),
                  Flexible(
                    child: Text(
                      'Next unread $unit · $number',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontWeight: FontWeight.w800, color: ink),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
