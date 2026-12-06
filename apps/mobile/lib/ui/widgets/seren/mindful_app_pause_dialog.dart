import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../providers/break_the_cycle_provider.dart';

/// Calm, non-judgmental 3–5 second intention check (`BTC-02`) for ambiguous apps.
///
/// Displays the user's own written *"Why"* without URL/content inspection,
/// failure logging, or punitive streak resets.
class MindfulAppPauseDialog extends StatefulWidget {
  final String packageName;
  final String appDisplayName;
  final VoidCallback? onStepBackToUrgeSupport;

  const MindfulAppPauseDialog({
    super.key,
    required this.packageName,
    required this.appDisplayName,
    this.onStepBackToUrgeSupport,
  });

  static Future<String?> show(
    BuildContext context, {
    required String packageName,
    String? appDisplayName,
    VoidCallback? onStepBackToUrgeSupport,
  }) {
    final resolvedName = appDisplayName ??
        _resolveAppDisplayName(context, packageName);
    return showDialog<String>(
      context: context,
      barrierDismissible: true,
      builder: (_) => MindfulAppPauseDialog(
        packageName: packageName,
        appDisplayName: resolvedName,
        onStepBackToUrgeSupport: onStepBackToUrgeSupport,
      ),
    );
  }

  static String _resolveAppDisplayName(BuildContext context, String pkg) {
    try {
      final btc = Provider.of<BreakTheCycleProvider>(context, listen: false);
      final name = btc.mindfulAppPauseConfig.monitoredAppNames[pkg];
      if (name != null && name.trim().isNotEmpty) return name;
    } catch (_) {}
    return pkg;
  }

  @override
  State<MindfulAppPauseDialog> createState() => _MindfulAppPauseDialogState();
}

class _MindfulAppPauseDialogState extends State<MindfulAppPauseDialog> {
  late int _initialPauseSeconds;
  late int _secondsLeft;
  Timer? _countdownTimer;

  @override
  void initState() {
    super.initState();
    var initialSeconds = 4;
    try {
      initialSeconds = Provider.of<BreakTheCycleProvider>(
        context,
        listen: false,
      ).mindfulAppPauseConfig.pauseDurationSeconds;
    } catch (_) {}
    _initialPauseSeconds = initialSeconds.clamp(3, 5);
    _secondsLeft = _initialPauseSeconds;
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_secondsLeft <= 1) {
        timer.cancel();
        setState(() => _secondsLeft = 0);
      } else {
        setState(() => _secondsLeft -= 1);
      }
    });
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    super.dispose();
  }

  BreakTheCycleProvider? _tryBtc(BuildContext context, {bool listen = false}) {
    try {
      return Provider.of<BreakTheCycleProvider>(context, listen: listen);
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final btc = _tryBtc(context, listen: true);
    final strictBlockMode =
        btc?.mindfulAppPauseConfig.strictBlockMode ?? false;
    final activeWhys = btc?.activeCommitments
            .map((c) => c.myWhy.trim())
            .where((w) => w.isNotEmpty)
            .toList() ??
        const <String>[];
    final displayedWhy = activeWhys.isNotEmpty
        ? activeWhys.first
        : l10n.tr('btc_mindful_pause_default_why');

    final serenAccent = AppColors.serenAdaptive(context);
    final heroWash = AppColors.heroWashForAccent(context, AppColors.seren);
    final reducedMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final progress = _initialPauseSeconds > 0
        ? ((_initialPauseSeconds - _secondsLeft) / _initialPauseSeconds)
            .clamp(0.0, 1.0)
        : 1.0;

    return AlertDialog(
      backgroundColor: AppColors.sheetSurface(context),
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      contentPadding: const EdgeInsets.fromLTRB(22, 24, 22, 18),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: SizedBox(
                key: const Key('btc_mindful_pause_breath_ring'),
                width: 108,
                height: 108,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox(
                      width: 104,
                      height: 104,
                      child: reducedMotion
                          ? CircularProgressIndicator(
                              value: progress,
                              strokeWidth: 3.5,
                              backgroundColor:
                                  serenAccent.withValues(alpha: 0.14),
                              valueColor:
                                  AlwaysStoppedAnimation<Color>(serenAccent),
                            )
                          : TweenAnimationBuilder<double>(
                              tween: Tween<double>(begin: 0, end: progress),
                              duration: const Duration(milliseconds: 650),
                              curve: Curves.easeOutCubic,
                              builder: (_, val, _) => CircularProgressIndicator(
                                value: val,
                                strokeWidth: 3.5,
                                backgroundColor:
                                    serenAccent.withValues(alpha: 0.14),
                                valueColor:
                                    AlwaysStoppedAnimation<Color>(serenAccent),
                              ),
                            ),
                    ),
                    AnimatedScale(
                      scale: reducedMotion
                          ? 1.0
                          : (_secondsLeft > 0 ? 1.05 : 0.98),
                      duration: const Duration(milliseconds: 900),
                      curve: Curves.easeInOut,
                      child: Container(
                        width: 84,
                        height: 84,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: serenAccent.withValues(alpha: 0.12),
                        ),
                        padding: const EdgeInsets.all(8),
                        child: Image.asset(
                          strictBlockMode
                              ? 'assets/mascots/sprites/seren/strict_sanctuary_gate.png'
                              : 'assets/mascots/sprites/seren/mindful_doorway_hourglass.png',
                          fit: BoxFit.contain,
                          errorBuilder: (_, _, _) => Icon(
                            Icons.nights_stay_rounded,
                            size: 40,
                            color: serenAccent,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              '${l10n.tr('btc_mindful_pause_dialog_title')} • ${widget.appDisplayName}',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary(context),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              l10n.tr('btc_mindful_pause_dialog_quip'),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                height: 1.4,
                color: AppColors.textSecondary(context),
              ),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: heroWash,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.tr('btc_mindful_pause_why_prefix'),
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: serenAccent,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    displayedWhy,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w500,
                      height: 1.35,
                      color: AppColors.textPrimary(context),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            if (strictBlockMode) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: serenAccent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  l10n.tr('btc_mindful_pause_strict_blocked_note'),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textPrimary(context),
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ] else ...[
              OutlinedButton(
                key: const Key('btc_mindful_pause_continue_btn'),
                onPressed: _secondsLeft > 0
                    ? null
                    : () {
                        btc?.grantMindfulPauseClearPurposeContinue(
                          widget.packageName,
                        );
                        Navigator.of(context).pop('continue');
                      },
                style: OutlinedButton.styleFrom(
                  backgroundColor: AppColors.recessedSurface(context),
                  foregroundColor: AppColors.textPrimary(context),
                  side: BorderSide.none,
                  minimumSize: const Size(48, 48),
                  padding: const EdgeInsets.symmetric(
                    vertical: 12,
                    horizontal: 14,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                child: Text(
                  _secondsLeft > 0
                      ? '${l10n.tr('btc_mindful_pause_continue_btn')} ($_secondsLeft)'
                      : l10n.tr('btc_mindful_pause_continue_btn'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              const SizedBox(height: 8),
            ],
            FilledButton.icon(
              key: const Key('btc_mindful_pause_step_back_btn'),
              onPressed: () async {
                await btc?.recordMindfulPauseStepBack(widget.packageName);
                if (!context.mounted) return;
                Navigator.of(context).pop('step_back');
                widget.onStepBackToUrgeSupport?.call();
              },
              style: FilledButton.styleFrom(
                backgroundColor: serenAccent,
                foregroundColor: Colors.white,
                minimumSize: const Size(48, 48),
                padding: const EdgeInsets.symmetric(
                  vertical: 12,
                  horizontal: 14,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              icon: const Icon(Icons.spa_rounded, size: 18),
              label: Text(
                l10n.tr('btc_mindful_pause_step_back_btn'),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(height: 6),
            if (strictBlockMode)
              TextButton(
                key: const Key('btc_mindful_pause_close_btn'),
                onPressed: () => Navigator.of(context).pop('close'),
                style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                child: Text(
                  l10n.tr('btc_mindful_pause_close_btn'),
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary(context),
                  ),
                ),
              )
            else
              TextButton(
                key: const Key('btc_mindful_pause_snooze_btn'),
                onPressed: () async {
                  await btc?.snoozeMindfulAppPause(const Duration(hours: 1));
                  if (!context.mounted) return;
                  Navigator.of(context).pop('snooze_1h');
                },
                style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                child: Text(
                  l10n.tr('btc_mindful_pause_snooze_btn'),
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary(context),
                  ),
                ),
              ),
            const SizedBox(height: 4),
            Text(
              l10n.tr('btc_mindful_pause_zero_inspection_note'),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11,
                color: AppColors.textMuted(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
