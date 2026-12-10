import 'package:material_ui/material_ui.dart';
import 'journal_entry.dart';

import '../../core/theme/app_colors.dart';
/// Represents a single gratitude pebble stored in Echo's Gratitude Jar,
/// derived from a [JournalEntry]'s non-empty [JournalEntry.gratitudeNote].
class GratitudePebble {
  final String entryId;
  final String note;
  final String entryTitle;
  final JournalMood mood;
  final DateTime date;
  final bool isPrivate;
  final bool hasCustomLock;
  final int colorIndex;

  const GratitudePebble({
    required this.entryId,
    required this.note,
    required this.entryTitle,
    required this.mood,
    required this.date,
    required this.isPrivate,
    required this.hasCustomLock,
    required this.colorIndex,
  });

  static const List<Color> palette = [
    AppColors.echoLight, // Muted Amber
    AppColors.roo, // Muted Terracotta
    AppColors.semanticSage, // Dusty Sage
    AppColors.seren, // Soft Periwinkle
    Color(0xFFD6C3A5), // Warm Quartz
    AppColors.scout, // Muted Sky-Denim
  ];

  Color get color => palette[colorIndex % palette.length];

  static int deterministicColorIndex(String seed) {
    var hash = 2166136261;
    for (final code in seed.codeUnits) {
      hash ^= code;
      hash = (hash * 16777619) & 0x7fffffff;
    }
    return hash % palette.length;
  }

  factory GratitudePebble.fromJournalEntry(JournalEntry entry) {
    return GratitudePebble(
      entryId: entry.id,
      note: entry.gratitudeNote!.trim(),
      entryTitle: entry.title,
      mood: entry.mood,
      date: entry.date,
      isPrivate: entry.isPrivate,
      hasCustomLock: entry.hasCustomLock,
      colorIndex: deterministicColorIndex(entry.id),
    );
  }
}
