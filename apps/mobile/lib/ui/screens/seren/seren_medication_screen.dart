import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/medication_item.dart';
import '../../../data/models/medication_log.dart';
import '../../../providers/medication_provider.dart';
import '../../widgets/add_edit_medication_sheet.dart';
import 'seren_body_care_shared.dart';

/// Open-Canvas Medication Sanctuary Screen (`Today` | `Cabinet`).
///
/// Promotes [MedicationTrackerSheet] onto the Warm Earthy Sanctuary canvas,
/// replacing streak flame pressure with a calm 7-day adherence rhythm while
/// preserving 100% of [MedicationProvider] & `Snooze 15m` notification sync.
class SerenMedicationScreen extends StatefulWidget {
  final int initialTabIndex;

  const SerenMedicationScreen({
    super.key,
    this.initialTabIndex = 0,
  });

  @override
  State<SerenMedicationScreen> createState() => _SerenMedicationScreenState();
}

class _SerenMedicationScreenState extends State<SerenMedicationScreen> {
  late int _tabIndex;

  @override
  void initState() {
    super.initState();
    _tabIndex = widget.initialTabIndex.clamp(0, 1);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final canvasBg = AppColors.serenWarmCanvas(context);
    final accent = serenAccentAdaptive(context);
    final medProvider = tryWatchSeren<MedicationProvider>(context);

    return Scaffold(
      key: const Key('seren_medication_screen'),
      backgroundColor: canvasBg,
      body: SafeArea(
        child: Column(
          children: [
            SerenScreenAppBar(
              title: l10n.tr('sb_med_title'),
              trailing: InkWell(
                key: const Key('seren_med_add_btn'),
                onTap: () => AddEditMedicationSheet.show(context),
                borderRadius: BorderRadius.circular(24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: accent,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.add_rounded,
                      color: Colors.white,
                      size: 22,
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              child: SerenTwoSegmentSwitcher(
                labels: [
                  l10n.tr('sb_med_tab_today'),
                  l10n.tr('sb_med_tab_cabinet'),
                ],
                selectedIndex: _tabIndex,
                segmentKeys: const [
                  Key('seren_med_tab_today'),
                  Key('seren_med_tab_cabinet'),
                ],
                onChanged: (idx) {
                  HapticFeedback.selectionClick();
                  setState(() => _tabIndex = idx);
                },
              ),
            ),
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                child: _tabIndex == 0
                    ? _MedicationTodayTab(
                        key: const ValueKey('med_today'),
                        provider: medProvider,
                      )
                    : _MedicationCabinetTab(
                        key: const ValueKey('med_cabinet'),
                        provider: medProvider,
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MedicationTodayTab extends StatelessWidget {
  final MedicationProvider? provider;

  const _MedicationTodayTab({super.key, required this.provider});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final primaryInk = AppColors.serenWarmTextPrimary(context);
    final secondaryInk = AppColors.serenWarmTextSecondary(context);
    final accent = serenAccentAdaptive(context);
    final sage = serenSageAdaptive(context);
    final terracotta = AppColors.serenTerracottaAdaptive(context);

    final doses = provider?.todayDoses ?? const <TodayDoseSlot>[];
    final takenCount = provider?.todayDosesTakenCount ?? 0;
    final totalCount = provider?.todayDosesTotalCount ?? 0;
    final rate = provider?.weeklyAdherenceRate ?? 1.0;
    final pct = (rate * 100).round().clamp(0, 100);
    final lowStock = provider?.lowStockMedications ?? const <MedicationItem>[];
    final now = DateTime.now();

    final dayCompleteList = List<bool>.generate(7, (idx) {
      final date = now.subtract(Duration(days: 6 - idx));
      final daySlots = provider?.getDosesForDate(date) ?? const <TodayDoseSlot>[];
      if (daySlots.isEmpty) return false;
      return daySlots.every((s) => s.isTaken);
    });
    final adherentDays = dayCompleteList.where((ok) => ok).length;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
      children: [
        // 1-Hero Calm 7-Day Adherence Rhythm (zero 🔥 flame)
        Container(
          key: const Key('seren_med_rhythm_hero'),
          padding: const EdgeInsets.all(18),
          decoration: serenHeroCardDecoration(context),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.tr('sb_med_rhythm_title'),
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: secondaryInk,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: sage.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      l10n.tr('sb_med_rhythm_summary', {
                        'days': '$adherentDays',
                        'pct': '$pct',
                      }),
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: sage,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                l10n.tr('sb_med_today_doses_summary', {
                  'taken': '$takenCount',
                  'total': '$totalCount',
                }),
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: primaryInk,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: List.generate(7, (idx) {
                  final complete = dayCompleteList[idx];
                  final daySlots = provider?.getDosesForDate(
                        now.subtract(Duration(days: 6 - idx)),
                      ) ??
                      const <TodayDoseSlot>[];
                  final partial = !complete && daySlots.any((s) => s.isTaken);
                  return Container(
                    width: 28,
                    height: 8,
                    decoration: BoxDecoration(
                      color: complete
                          ? sage
                          : (partial
                              ? accent.withValues(alpha: 0.65)
                              : secondaryInk.withValues(alpha: 0.2)),
                      borderRadius: BorderRadius.circular(999),
                    ),
                  );
                }),
              ),
            ],
          ),
        ),

        if (lowStock.isNotEmpty) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: terracotta.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                Icon(Icons.inventory_2_outlined, size: 18, color: terracotta),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    l10n.tr('sb_med_low_supply_banner', {
                      'count': '${lowStock.length}',
                    }),
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: primaryInk,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],

        const SizedBox(height: 20),

        if (doses.isEmpty) ...[
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 28),
            child: Column(
              children: [
                Icon(
                  Icons.medication_liquid_outlined,
                  size: 36,
                  color: accent.withValues(alpha: 0.6),
                ),
                const SizedBox(height: 10),
                Text(
                  l10n.tr('sb_med_empty_today'),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: primaryInk,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  l10n.tr('sb_med_empty_today_hint'),
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13, color: secondaryInk),
                ),
              ],
            ),
          ),
        ] else ...[
          for (int i = 0; i < doses.length; i++) ...[
            if (i > 0) serenHairline(context),
            _DoseSlotRow(slot: doses[i], provider: provider!),
          ],
        ],
      ],
    );
  }
}

class _DoseSlotRow extends StatelessWidget {
  final TodayDoseSlot slot;
  final MedicationProvider provider;

  const _DoseSlotRow({required this.slot, required this.provider});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final primaryInk = AppColors.serenWarmTextPrimary(context);
    final secondaryInk = AppColors.serenWarmTextSecondary(context);
    final accent = serenAccentAdaptive(context);
    final sage = serenSageAdaptive(context);
    final med = slot.medication;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  slot.timeString,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: accent,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      med.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                        color: primaryInk,
                      ),
                    ),
                    Text(
                      '${med.dosageString} · ${med.mealInstruction.shortLabel}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: secondaryInk,
                      ),
                    ),
                  ],
                ),
              ),
              if (!slot.isPending) ...[
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: (slot.isTaken ? sage : secondaryInk)
                        .withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    slot.isTaken
                        ? l10n.tr('sb_med_status_taken')
                        : l10n.tr('sb_med_status_skipped'),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: slot.isTaken ? sage : secondaryInk,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                TextButton(
                  onPressed: slot.log == null
                      ? null
                      : () => provider.undoDose(slot.log!.id),
                  child: Text(
                    l10n.tr('sb_med_undo_btn'),
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: accent,
                    ),
                  ),
                ),
              ],
            ],
          ),
          if (slot.isPending) ...[
            const SizedBox(height: 10),
            if (slot.isSnoozed && slot.snooze != null) ...[
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      l10n.tr('sb_med_snoozed_until', {
                        'time': slot.snooze!.formattedSnoozedUntil,
                      }),
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: accent,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  TextButton(
                    onPressed: () => provider.cancelSnooze(
                      medicationId: med.id,
                      timeString: slot.timeString,
                    ),
                    child: Text(
                      l10n.tr('sb_med_cancel_snooze'),
                      style: TextStyle(
                        fontSize: 12.5,
                        color: secondaryInk,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
            ],
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _MedActionChip(
                  label: l10n.tr('sb_med_take_btn'),
                  bgColor: sage,
                  fgColor: Colors.white,
                  onTap: () {
                    HapticFeedback.lightImpact();
                    provider.recordDose(
                      medicationId: med.id,
                      timeString: slot.timeString,
                      action: MedicationAction.taken,
                    );
                  },
                ),
                _MedActionChip(
                  label: l10n.tr('sb_med_snooze_btn'),
                  bgColor: accent.withValues(alpha: 0.14),
                  fgColor: accent,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    provider.snoozeDose(
                      medicationId: med.id,
                      timeString: slot.timeString,
                    );
                  },
                ),
                _MedActionChip(
                  label: l10n.tr('sb_med_skip_btn'),
                  bgColor: secondaryInk.withValues(alpha: 0.10),
                  fgColor: secondaryInk,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    provider.recordDose(
                      medicationId: med.id,
                      timeString: slot.timeString,
                      action: MedicationAction.skipped,
                    );
                  },
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _MedActionChip extends StatelessWidget {
  final String label;
  final Color bgColor;
  final Color fgColor;
  final VoidCallback onTap;

  const _MedActionChip({
    required this.label,
    required this.bgColor,
    required this.fgColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 40),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Center(
            widthFactor: 1.0,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: fgColor,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MedicationCabinetTab extends StatelessWidget {
  final MedicationProvider? provider;

  const _MedicationCabinetTab({super.key, required this.provider});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final primaryInk = AppColors.serenWarmTextPrimary(context);
    final secondaryInk = AppColors.serenWarmTextSecondary(context);
    final accent = serenAccentAdaptive(context);
    final terracotta = AppColors.serenTerracottaAdaptive(context);
    final meds = provider?.medications ?? const <MedicationItem>[];

    if (meds.isEmpty) {
      return ListView(
        padding: const EdgeInsets.fromLTRB(16, 28, 16, 32),
        children: [
          Icon(
            Icons.medical_services_outlined,
            size: 38,
            color: accent.withValues(alpha: 0.6),
          ),
          const SizedBox(height: 10),
          Text(
            l10n.tr('sb_med_empty_cabinet'),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: primaryInk,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            l10n.tr('sb_med_empty_cabinet_hint'),
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: secondaryInk),
          ),
        ],
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
      itemCount: meds.length,
      separatorBuilder: (_, _) => serenHairline(context),
      itemBuilder: (context, index) {
        final item = meds[index];
        return InkWell(
          onTap: () => AddEditMedicationSheet.show(context, item: item),
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.name,
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                          color: primaryInk,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${item.dosageString} · ${item.scheduleTimes.join(', ')}',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: secondaryInk,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      if (item.currentStock != null) ...[
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: (item.isLowStock
                                        ? terracotta
                                        : secondaryInk)
                                    .withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                item.isLowStock
                                    ? l10n.tr('sb_med_low_supply_chip')
                                    : l10n.tr('sb_med_remaining_count', {
                                        'count': '${item.currentStock}',
                                        'unit': item.localizedUnitLabel,
                                      }),
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: item.isLowStock
                                      ? terracotta
                                      : secondaryInk,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                            ),
                            InkWell(
                              onTap: () => _showRefillDialog(context, item),
                              borderRadius: BorderRadius.circular(999),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 3,
                                ),
                                child: Text(
                                  '+ ${l10n.tr('sb_med_refill_btn')}',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: accent,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                serenBodySwitch(
                  context: context,
                  value: item.isActive,
                  onChanged: (_) => provider?.toggleActive(item.id),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _showRefillDialog(
    BuildContext context,
    MedicationItem item,
  ) async {
    final qtyCtrl = TextEditingController(text: '30');
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        final l10n = sheetCtx.l10n;
        final accent = serenAccentAdaptive(sheetCtx);
        return Container(
          padding: EdgeInsets.fromLTRB(
            20,
            18,
            20,
            MediaQuery.viewInsetsOf(sheetCtx).bottom + 24,
          ),
          decoration: serenWarmSheetDecoration(sheetCtx),
          child: Material(
            type: MaterialType.transparency,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${l10n.tr('sb_med_refill_btn')} · ${item.name}',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: AppColors.serenWarmTextPrimary(sheetCtx),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: qtyCtrl,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: l10n.tr('quantity'),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () async {
                      final added = int.tryParse(qtyCtrl.text.trim()) ?? 0;
                      if (added > 0) {
                        await provider?.refillMedication(item.id, added);
                      }
                      if (sheetCtx.mounted) Navigator.of(sheetCtx).pop();
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: accent,
                      foregroundColor: Colors.white,
                      minimumSize: const Size.fromHeight(48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: Text(l10n.tr('sb_med_refill_btn')),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
