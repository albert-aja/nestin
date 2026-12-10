import 'package:material_ui/material_ui.dart';

import '../screens/scout/location_reminders_screen.dart';

export '../screens/scout/location_reminders_screen.dart'
    show showLocationReminderEditorDialog, showSavedPlaceEditorDialog;

/// Backward-compatible wrapper delegating to the promoted open-canvas
/// [LocationRemindersScreen] so existing callers and widget tests keep working.
class LocationRemindersSheet extends StatelessWidget {
  final int initialTab;

  const LocationRemindersSheet({super.key, this.initialTab = 0});

  static Future<void> show(BuildContext context, {int initialTab = 0}) {
    return LocationRemindersScreen.push(context, initialTab: initialTab);
  }

  @override
  Widget build(BuildContext context) {
    return LocationRemindersScreen(initialTab: initialTab);
  }
}
