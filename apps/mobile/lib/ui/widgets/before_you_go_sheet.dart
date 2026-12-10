import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../screens/scout/before_you_go_screen.dart';

export '../screens/scout/before_you_go_screen.dart'
    show showDeparturePresetDialog, showDepartureEventEditorDialog;

const Color kScoutBlue = AppColors.scout;
const Color kScoutAmber = AppColors.twill;

/// Backward-compatible wrapper delegating to the promoted open-canvas
/// [BeforeYouGoScreen] so existing callers and widget tests keep working.
class BeforeYouGoSheet extends StatelessWidget {
  final String? initialPresetId;
  final String? initialEventId;
  final int initialTab;

  const BeforeYouGoSheet({
    super.key,
    this.initialPresetId,
    this.initialEventId,
    this.initialTab = 0,
  });

  static Future<void> show(
    BuildContext context, {
    String? initialPresetId,
    String? initialEventId,
    int initialTab = 0,
  }) {
    return BeforeYouGoScreen.push(
      context,
      initialPresetId: initialPresetId,
      initialEventId: initialEventId,
      initialTab: initialTab,
    );
  }

  @override
  Widget build(BuildContext context) {
    return BeforeYouGoScreen(
      initialPresetId: initialPresetId,
      initialEventId: initialEventId,
      initialTab: initialTab,
    );
  }
}
