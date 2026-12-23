import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'bible_data.dart';
import 'come_follow_me.dart';
import 'mastery_data.dart';
import 'seminary.dart';

/// Sunday through Saturday, using the same local civil-day numbers as Study.
int recapWeekStart(DateTime now) => studyDay(now) - now.weekday % 7;
DateTime recapDate(int day) => DateTime.utc(1970).add(Duration(days: day));

String studyReflectionKey(String profileId, int week, int day) =>
    'cfm.reflection.$week.$day.${Uri.encodeComponent(profileId)}';

class RecapReading {
  const RecapReading(this.day, this.title, this.detail);
  final int day;
  final String title, detail;
}

class RecapNote {
  const RecapNote(this.title, this.text);
  final String title, text;
}

/// Actual completed study records are counted by the date they were marked,
/// not by the assigned lesson date, which can differ when catching up.
class StudyRecap {
  const StudyRecap(this.start, this.readings, this.unknownDays, this.notes);
  final int start;
  final List<RecapReading> readings;
  final Set<int> unknownDays;
  final List<RecapNote> notes;

  Set<int> get days => {...unknownDays, for (final r in readings) r.day};

  static StudyRecap load(
    SharedPreferences prefs,
    String profileId,
    BibleData bible,
    int start,
    DateTime now,
  ) {
    final end = start + 6;
    final today = studyDay(now);
    bool included(int day) => day >= start && day <= end && day <= today;
    final readings = <RecapReading>[];
    final completedSlots = <String>{};
    final legacy = <int>{};
    final notes = <RecapNote>[];
    final plans = <int, List<List<ReadingPart>>>{};
    for (final entry
        in prefs.getStringList('cfm.days.v2.$profileId') ?? <String>[]) {
      final m = RegExp(r'^(\d+)/(\d+):(\d+)$').firstMatch(entry);
      if (m == null) continue;
      final week = int.tryParse(m.group(1)!);
      final slot = int.tryParse(m.group(2)!);
      final day = int.tryParse(m.group(3)!);
      if (week == null || slot == null || day == null || !included(day)) {
        continue;
      }
      final key = '$week/$slot';
      if (completedSlots.contains(key)) continue;
      if (week >= 0 && week < lessons.length && slot >= 0 && slot < 7) {
        final plan = plans.putIfAbsent(week, () => dailyPlan(bible, week));
        final refs = plan[slot].map((p) => p.label).join(' · ');
        final detail = slot == 6
            ? 'Weekly review'
            : refs.isEmpty
            ? 'Reflection / review'
            : refs;
        readings.add(RecapReading(day, lessons[week].title, detail));
        completedSlots.add(key);
      } else if (curriculum.containsKey(week) &&
          slot >= 1 &&
          slot <= curriculum[week]!.length) {
        readings.add(
          RecapReading(
            day,
            'Seminary · Lesson $slot',
            curriculum[week]![slot - 1],
          ),
        );
        completedSlots.add(key);
      }
    }
    for (final entry
        in prefs.getStringList('cfm.slots.v1.$profileId') ?? <String>[]) {
      final day = int.tryParse(entry.split(':').last);
      if (day != null && included(day)) legacy.add(day);
    }
    readings.sort((a, b) => a.day.compareTo(b.day));
    legacy.removeAll(readings.map((r) => r.day));
    // Notes are attached to the assigned reading week, not a made-up date.
    final currentLesson = weekAt(recapDate(start));
    final noteWeeks = <int>{
      if (currentLesson >= 0) currentLesson,
      for (final slot in completedSlots)
        if (int.parse(slot.split('/').first) < lessons.length)
          int.parse(slot.split('/').first),
    };
    for (final week in noteWeeks.toList()..sort()) {
      final discussion = prefs
          .getString('cfm.discussion.$week.$profileId')
          ?.trim();
      if (discussion != null && discussion.isNotEmpty) {
        notes.add(RecapNote('${lessons[week].title} · discussion', discussion));
      }
      for (var day = 0; day < 7; day++) {
        final note = prefs
            .getString(studyReflectionKey(profileId, week, day))
            ?.trim();
        if (note != null && note.isNotEmpty) {
          notes.add(
            RecapNote('${lessons[week].title} · ${dayNames[day]}', note),
          );
        }
      }
    }
    return StudyRecap(start, readings, legacy, notes);
  }
}

/// A quiz mistake suggests review; only explicit "I know it" marks a passage
/// mastered. The existing mastery.known profile format remains untouched.
class MasteryReview {
  MasteryReview(this.prefs, this.profileId);
  final SharedPreferences prefs;
  final String profileId;
  String get key => 'mastery.review.v1.${Uri.encodeComponent(profileId)}';

  Map<String, (int, bool)> load() {
    final result = <String, (int, bool)>{};
    try {
      final saved = jsonDecode(prefs.getString(key) ?? '{}');
      if (saved is! Map) return result;
      for (final p in masteryPassages) {
        final row = saved[p.id];
        if (row is List &&
            row.length == 2 &&
            row[0] is int &&
            row[1] is bool &&
            row[0] >= 0) {
          result[p.id] = (row[0] as int, row[1] as bool);
        }
      }
    } catch (_) {
      // Corrupt optional recommendation metadata cannot erase mastery.
    }
    return result;
  }

  Future<void> record(
    MasteryPassage passage,
    bool correct,
    DateTime now,
  ) async {
    final next = load();
    next[passage.id] = (studyDay(now), correct);
    if (!await prefs.setString(
      key,
      jsonEncode({
        for (final e in next.entries) e.key: [e.value.$1, e.value.$2],
      }),
    )) {
      throw StateError('Review result could not be saved');
    }
  }

  List<MasteryPassage> recommended(
    List<MasteryPassage> deck,
    Set<String> known,
    DateTime now, {
    int limit = 8,
  }) {
    final today = studyDay(now);
    final saved = load();
    // Missed recently, then new/unfamiliar material, then overdue known cards.
    // Never infer a recent review for migrated known records without history.
    final candidates = [...deck];
    int priority(MasteryPassage p) {
      final review = saved[p.id];
      if (review != null && !review.$2) return 0;
      if (!known.contains(p.id) && review == null) return 1;
      if (!known.contains(p.id) && review!.$1 < today) return 2;
      if (known.contains(p.id) && (review == null || today - review.$1 >= 7)) {
        return 3;
      }
      return 4;
    }

    candidates.sort((a, b) {
      final rank = priority(a).compareTo(priority(b));
      if (rank != 0) return rank;
      final age = (saved[a.id]?.$1 ?? -1).compareTo(saved[b.id]?.$1 ?? -1);
      return age != 0 ? age : a.id.compareTo(b.id);
    });
    return candidates.where((p) => priority(p) < 4).take(limit).toList();
  }
}
