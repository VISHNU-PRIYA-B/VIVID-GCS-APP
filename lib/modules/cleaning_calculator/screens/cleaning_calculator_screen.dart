import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../ui/app_theme.dart';
import '../../../ui/gcs_widgets.dart';
import '../models/calculator_models.dart';
import '../services/calculator_engine.dart';

class CleaningCalculatorScreen extends StatefulWidget {
  const CleaningCalculatorScreen({super.key});

  @override
  State<CleaningCalculatorScreen> createState() =>
      _CleaningCalculatorScreenState();
}

class _CleaningCalculatorScreenState extends State<CleaningCalculatorScreen> {
  final _specs = const WiperqueSpecs();

  late final TextEditingController _areaCtrl;
  late final TextEditingController _workHoursCtrl;
  late final TextEditingController _breakHoursCtrl;
  late final TextEditingController _workDaysCtrl;
  late final TextEditingController _robotsCtrl;

  AreaUnit _unit = AreaUnit.sqFt;
  CleaningFrequency _frequency = CleaningFrequency.weekly;

  @override
  void initState() {
    super.initState();
    _areaCtrl = TextEditingController(text: '50000');
    _workHoursCtrl = TextEditingController(text: '8');
    _breakHoursCtrl = TextEditingController(text: '1');
    _workDaysCtrl = TextEditingController(text: '6');
    _robotsCtrl = TextEditingController(text: '1');
  }

  @override
  void dispose() {
    _areaCtrl.dispose();
    _workHoursCtrl.dispose();
    _breakHoursCtrl.dispose();
    _workDaysCtrl.dispose();
    _robotsCtrl.dispose();
    super.dispose();
  }

  CalculatorInput get _currentInput => CalculatorInput(
        area: double.tryParse(_areaCtrl.text) ?? 0,
        unit: _unit,
        frequency: _frequency,
        workingHoursPerDay: double.tryParse(_workHoursCtrl.text) ?? 8,
        breakHoursPerDay: double.tryParse(_breakHoursCtrl.text) ?? 1,
        workingDaysPerWeek: int.tryParse(_workDaysCtrl.text) ?? 6,
        robotCount: int.tryParse(_robotsCtrl.text) ?? 1,
      );

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: AppTheme.themeId,
      builder: (context, _, __) {
        final input = _currentInput;
        final result = CleaningCalculatorEngine.calculate(input, specs: _specs);

        return Scaffold(
          backgroundColor: AppTheme.bg,
          appBar: AppBar(
            backgroundColor: AppTheme.bgPanel.withOpacity(0.95),
            surfaceTintColor: Colors.transparent,
            elevation: 0,
            iconTheme: IconThemeData(color: AppTheme.textHi),
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Wiperque Cleaning Calculator',
                  style: AppTheme.display(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textHi,
                  ),
                ),
                Text(
                  'PRE-JOB FACADE ESTIMATOR · 6 L TANK SPEC',
                  style: AppTheme.body(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.cyan,
                    letterSpacing: 0.8,
                  ),
                ),
              ],
            ),
            actions: const [
              ThemeToggleButton(),
              SizedBox(width: 8),
            ],
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(1),
              child: Container(height: 1, color: AppTheme.borderDim),
            ),
          ),
          body: Stack(
            children: [
              Positioned.fill(
                child: CustomPaint(
                  painter: GridPainter(color: AppTheme.borderDim),
                ),
              ),
              LayoutBuilder(
                builder: (context, constraints) {
                  final isWide = constraints.maxWidth >= 820;

                  return SingleChildScrollView(
                    padding: EdgeInsets.all(AppTheme.screenPad(context) * 0.6),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (isWide)
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(flex: 5, child: _buildInputCard()),
                              const SizedBox(width: 16),
                              Expanded(
                                flex: 6,
                                child: _buildHeroSummaryCard(input, result),
                              ),
                            ],
                          )
                        else ...[
                          _buildInputCard(),
                          const SizedBox(height: 16),
                          _buildHeroSummaryCard(input, result),
                        ],
                        const SizedBox(height: 16),
                        _buildVisualOverviewCard(input, result),
                        const SizedBox(height: 16),
                        if (isWide)
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(child: _buildDayByDayCard(input, result)),
                              const SizedBox(width: 16),
                              Expanded(
                                child: _buildOverTimeAndDailyCard(input, result),
                              ),
                            ],
                          )
                        else ...[
                          _buildDayByDayCard(input, result),
                          const SizedBox(height: 16),
                          _buildOverTimeAndDailyCard(input, result),
                        ],
                        const SizedBox(height: 16),
                        _buildSpecsCard(),
                      ],
                    ),
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }

  // ── 1. INPUT CARD ──────────────────────────────────────────────────────────
  Widget _buildInputCard() {
    return GcsCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const GcsSectionLabel('Building & Shift Parameters'),
              const Spacer(),
              GcsChip(label: 'OFFLINE', color: AppTheme.green),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: GcsTextField(
                  controller: _areaCtrl,
                  label: 'Total facade area',
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  onChanged: (_) => setState(() {}),
                ),
              ),
              const SizedBox(width: 8),
              _buildToggleChip(
                label: 'sq ft',
                selected: _unit == AreaUnit.sqFt,
                onTap: () => setState(() => _unit = AreaUnit.sqFt),
              ),
              const SizedBox(width: 6),
              _buildToggleChip(
                label: 'm²',
                selected: _unit == AreaUnit.sqM,
                onTap: () => setState(() => _unit = AreaUnit.sqM),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            'Cleaning frequency',
            style: AppTheme.body(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppTheme.textMid,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: _buildToggleChip(
                  label: 'Daily',
                  selected: _frequency == CleaningFrequency.daily,
                  onTap: () =>
                      setState(() => _frequency = CleaningFrequency.daily),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildToggleChip(
                  label: 'Weekly',
                  selected: _frequency == CleaningFrequency.weekly,
                  onTap: () =>
                      setState(() => _frequency = CleaningFrequency.weekly),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: GcsTextField(
                  controller: _workHoursCtrl,
                  label: 'Working hrs / day',
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  onChanged: (_) => setState(() {}),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: GcsTextField(
                  controller: _breakHoursCtrl,
                  label: 'Break hrs',
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  onChanged: (_) => setState(() {}),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: GcsTextField(
                  controller: _workDaysCtrl,
                  label: 'Working days / wk',
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  onChanged: (_) => setState(() {}),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: GcsTextField(
                  controller: _robotsCtrl,
                  label: 'Number of robots',
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  onChanged: (_) => setState(() {}),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildToggleChip({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      borderRadius: BorderRadius.circular(AppTheme.rSm),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        height: 54,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? AppTheme.cyan.withOpacity(0.16) : AppTheme.bgRaised,
          borderRadius: BorderRadius.circular(AppTheme.rSm),
          border: Border.all(
            color: selected ? AppTheme.cyan : AppTheme.borderDim,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Text(
          label,
          style: AppTheme.body(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: selected ? AppTheme.cyan : AppTheme.textMid,
          ),
        ),
      ),
    );
  }

  // ── 2. HERO SUMMARY CARD ───────────────────────────────────────────────────
  Widget _buildHeroSummaryCard(CalculatorInput input, CalculatorResult result) {
    final onTarget = result.spareDays >= 0;
    final areaFormatted =
        '${CleaningCalculatorEngine.formatNumber(input.areaSqFt)} sq ft '
        '(${CleaningCalculatorEngine.formatNumber(input.areaSqM)} m²)';
    final statusText = onTarget
        ? '${input.robotCount} robot(s) can clean the whole building within ${result.targetDays} working day(s), with ${result.spareDays.toStringAsFixed(1)} day(s) to spare.'
        : '${input.robotCount} robot(s) need ${result.workingDays.toStringAsFixed(1)} days. Deploy ${result.robotsNeeded} robot(s) to finish within ${result.targetDays} day(s).';

    return GcsCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const GcsSectionLabel('Estimated Completion'),
              const Spacer(),
              StatusBadge(
                label: onTarget ? 'ON TARGET' : 'ADD ROBOTS',
                color: onTarget ? AppTheme.green : AppTheme.amber,
              ),
            ],
          ),
          const SizedBox(height: 8),
          GcsMonoValue(
            value: result.workingDays.toStringAsFixed(1),
            unit: 'working days',
            color: AppTheme.tele,
            fontSize: 38,
          ),
          const SizedBox(height: 4),
          Text(
            '$areaFormatted · ${input.robotCount} robot(s) · '
            '${input.netWorkingHoursPerDay.toStringAsFixed(1)} h net/day',
            style: AppTheme.body(fontSize: 12, color: AppTheme.textMid),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _buildMetricTile(
                  icon: Icons.water_drop_rounded,
                  value: CleaningCalculatorEngine.formatWater(
                    result.waterPerCleaningL,
                  ),
                  label: 'Water per full cleaning',
                  accent: AppTheme.cyan,
                  filled: true,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _buildMetricTile(
                  icon: Icons.timer_rounded,
                  value: CleaningCalculatorEngine.formatDuration(
                    result.totalRunTimeMin,
                  ),
                  label: 'Machine run time (clean + refills)',
                  accent: AppTheme.tele,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _buildMetricTile(
                  icon: Icons.local_gas_station_rounded,
                  value: '${result.tankFills}',
                  label:
                      'Tank fills (${_specs.tankCapacityL.toStringAsFixed(0)} L each)',
                  accent: AppTheme.amber,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _buildMetricTile(
                  icon: Icons.precision_manufacturing_rounded,
                  value: '${result.robotsNeeded}',
                  label:
                      'Robots needed for ${result.targetDays} working day(s)',
                  accent: onTarget ? AppTheme.green : AppTheme.orange,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: (onTarget ? AppTheme.green : AppTheme.amber)
                  .withOpacity(0.10),
              borderRadius: BorderRadius.circular(AppTheme.rSm),
              border: Border.all(
                color: (onTarget ? AppTheme.green : AppTheme.amber)
                    .withOpacity(0.35),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  onTarget
                      ? Icons.check_circle_outline_rounded
                      : Icons.info_outline_rounded,
                  size: 16,
                  color: onTarget ? AppTheme.green : AppTheme.amber,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    statusText,
                    style: AppTheme.body(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textHi,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricTile({
    required IconData icon,
    required String value,
    required String label,
    required Color accent,
    bool filled = false,
  }) {
    final fg = filled ? AppTheme.on(accent) : AppTheme.textHi;
    final subFg = filled ? AppTheme.on(accent).withOpacity(0.82) : AppTheme.textMid;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: filled ? accent : AppTheme.bgRaised.withOpacity(0.65),
        borderRadius: BorderRadius.circular(AppTheme.rMd),
        border: Border.all(color: filled ? accent : AppTheme.borderDim),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 15, color: filled ? fg : accent),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.mono(
                    fontSize: 19,
                    fontWeight: FontWeight.w700,
                    color: fg,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: AppTheme.body(fontSize: 11, color: subFg),
          ),
        ],
      ),
    );
  }

  // ── 3. LIVE ILLUSTRATIONS CARD ─────────────────────────────────────────────
  Widget _buildVisualOverviewCard(
    CalculatorInput input,
    CalculatorResult result,
  ) {
    return GcsCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const GcsSectionLabel('Visual Job Simulation'),
              const Spacer(),
              GcsChip(
                label: '${input.robotCount} BOT(S) · ${result.tankFills} FILLS',
                color: AppTheme.cyan,
              ),
            ],
          ),
          const SizedBox(height: 14),
          LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth >= 680;
              final facadeWidget = _buildIllustrationBox(
                title: 'Facade Coverage & Robot Deployment',
                subtitle:
                    'Each band = 1 working day · ${input.robotCount} suspended Wiperque unit(s)',
                height: 170,
                painter: _FacadeCoveragePainter(
                  days: result.dayByDayPlan,
                  robotCount: input.robotCount,
                  primary: AppTheme.cyan,
                  secondary: AppTheme.tele,
                  border: AppTheme.borderMid,
                  surface: AppTheme.bgRaised,
                  textCol: AppTheme.textMid,
                ),
              );
              final tankWidget = _buildIllustrationBox(
                title: '6 L Tank Cycle (20 min Clean / 5 min Refill)',
                subtitle:
                    '${_specs.areaPerTankSqFt.round()} sq ft per tank · ${result.tankFills} total fills',
                height: 170,
                painter: _TankCyclePainter(
                  tankLiters: _specs.tankCapacityL,
                  cleanMin: _specs.cleaningMinPerTank,
                  refillMin: _specs.refillTimeMin,
                  totalFills: result.tankFills,
                  waterColor: AppTheme.cyan,
                  refillColor: AppTheme.amber,
                  border: AppTheme.borderMid,
                  textHi: AppTheme.textHi,
                  textMid: AppTheme.textMid,
                ),
              );

              if (wide) {
                return Row(
                  children: [
                    Expanded(flex: 6, child: facadeWidget),
                    const SizedBox(width: 14),
                    Expanded(flex: 5, child: tankWidget),
                  ],
                );
              }
              return Column(
                children: [
                  facadeWidget,
                  const SizedBox(height: 14),
                  tankWidget,
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildIllustrationBox({
    required String title,
    required String subtitle,
    required double height,
    required CustomPainter painter,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.bgRaised.withOpacity(0.45),
        borderRadius: BorderRadius.circular(AppTheme.rMd),
        border: Border.all(color: AppTheme.borderDim),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: AppTheme.body(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppTheme.textHi,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: AppTheme.body(fontSize: 10.5, color: AppTheme.textMid),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: height,
            width: double.infinity,
            child: CustomPaint(painter: painter),
          ),
        ],
      ),
    );
  }

  // ── 4. DAY-BY-DAY PLAN CARD ────────────────────────────────────────────────
  Widget _buildDayByDayCard(CalculatorInput input, CalculatorResult result) {
    final capDisplay = _unit == AreaUnit.sqFt
        ? '${CleaningCalculatorEngine.formatNumber(result.dailyAreaSqFt * input.robotCount)} sq ft'
        : '${CleaningCalculatorEngine.formatNumber(result.dailyAreaSqM * input.robotCount)} m²';

    return GcsCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const GcsSectionLabel('Day-by-Day Cleaning Plan'),
          const SizedBox(height: 14),
          ...result.dayByDayPlan.take(14).map((item) {
            final areaLabel = _unit == AreaUnit.sqFt
                ? '${CleaningCalculatorEngine.formatNumber(item.areaSqFt)} sq ft'
                : '${CleaningCalculatorEngine.formatNumber(item.areaSqM)} m²';
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                children: [
                  SizedBox(
                    width: 54,
                    child: Text(
                      'Day ${item.dayNumber}',
                      style: AppTheme.mono(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.textMid,
                      ),
                    ),
                  ),
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: item.fillFraction,
                        minHeight: 13,
                        backgroundColor: AppTheme.bgRaised,
                        valueColor: AlwaysStoppedAnimation<Color>(AppTheme.cyan),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  SizedBox(
                    width: 88,
                    child: Text(
                      areaLabel,
                      textAlign: TextAlign.right,
                      style: AppTheme.mono(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.textHi,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
          if (result.dayByDayPlan.length > 14)
            Text(
              '+ ${result.dayByDayPlan.length - 14} more days...',
              style: AppTheme.body(fontSize: 11, color: AppTheme.textLo),
            ),
          const SizedBox(height: 6),
          Text(
            'Full bar = 1 day at capacity ($capDisplay with ${input.robotCount} robot(s)).',
            style: AppTheme.body(fontSize: 11.5, color: AppTheme.textMid),
          ),
        ],
      ),
    );
  }

  // ── 5. WATER & TIME OVER TIME + SHIFT BAR ──────────────────────────────────
  Widget _buildOverTimeAndDailyCard(
    CalculatorInput input,
    CalculatorResult result,
  ) {
    final totalShiftMin = input.workingHoursPerDay * 60.0;
    final cleanFrac = (result.dailyCleaningMin / math.max(1, totalShiftMin))
        .clamp(0.0, 1.0);
    final refillFrac = (result.dailyRefillMin / math.max(1, totalShiftMin))
        .clamp(0.0, 1.0);
    final breakFrac =
        ((input.breakHoursPerDay * 60.0) / math.max(1, totalShiftMin))
            .clamp(0.0, 1.0);

    return GcsCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const GcsSectionLabel('Water & Time Over Time'),
          const SizedBox(height: 12),
          _buildTableHeader(),
          Divider(color: AppTheme.borderDim, height: 14),
          ...result.overTime.map(
            (row) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: Text(
                      row.label,
                      style: AppTheme.body(
                        fontSize: 12.5,
                        color: AppTheme.textMid,
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: Text(
                      row.cleanings % 1 == 0
                          ? row.cleanings.toStringAsFixed(0)
                          : row.cleanings.toStringAsFixed(1),
                      textAlign: TextAlign.right,
                      style: AppTheme.mono(
                        fontSize: 12.5,
                        color: AppTheme.textHi,
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: Text(
                      CleaningCalculatorEngine.formatWater(row.waterL),
                      textAlign: TextAlign.right,
                      style: AppTheme.mono(
                        fontSize: 12.5,
                        color: AppTheme.tele,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: Text(
                      '${row.robotHours.toStringAsFixed(1)} h',
                      textAlign: TextAlign.right,
                      style: AppTheme.mono(
                        fontSize: 12.5,
                        color: AppTheme.textHi,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          const GcsSectionLabel('One Robot · One Working Day'),
          const SizedBox(height: 10),
          // Shift composition bar
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: SizedBox(
              height: 12,
              child: Row(
                children: [
                  if (cleanFrac > 0)
                    Expanded(
                      flex: (cleanFrac * 1000).round(),
                      child: Container(color: AppTheme.cyan),
                    ),
                  if (refillFrac > 0)
                    Expanded(
                      flex: (refillFrac * 1000).round(),
                      child: Container(color: AppTheme.amber),
                    ),
                  if (breakFrac > 0)
                    Expanded(
                      flex: (breakFrac * 1000).round(),
                      child: Container(color: AppTheme.borderMid),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 12,
            runSpacing: 4,
            children: [
              _legendDot(AppTheme.cyan, 'Cleaning'),
              _legendDot(AppTheme.amber, 'Refills'),
              _legendDot(AppTheme.borderMid, 'Break'),
            ],
          ),
          const SizedBox(height: 10),
          _buildKeyValueRow(
            'Cleaning time',
            CleaningCalculatorEngine.formatDuration(result.dailyCleaningMin),
          ),
          _buildKeyValueRow(
            'Refills',
            '${result.dailyRefillsCount.toStringAsFixed(1)} × ${_specs.refillTimeMin.toStringAsFixed(0)} min = '
                '${CleaningCalculatorEngine.formatDuration(result.dailyRefillMin)}',
          ),
          _buildKeyValueRow(
            'Area cleaned',
            '${CleaningCalculatorEngine.formatNumber(result.dailyAreaSqFt)} sq ft · '
                '${CleaningCalculatorEngine.formatNumber(result.dailyAreaSqM)} m²',
          ),
          _buildKeyValueRow(
            'Water used',
            CleaningCalculatorEngine.formatWater(result.dailyWaterL),
          ),
        ],
      ),
    );
  }

  Widget _legendDot(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(label, style: AppTheme.body(fontSize: 11, color: AppTheme.textMid)),
      ],
    );
  }

  Widget _buildTableHeader() {
    final style = AppTheme.body(
      fontSize: 11,
      fontWeight: FontWeight.w700,
      color: AppTheme.textLo,
    );
    return Row(
      children: [
        Expanded(flex: 3, child: Text('Period', style: style)),
        Expanded(
          flex: 2,
          child: Text('Cleanings', textAlign: TextAlign.right, style: style),
        ),
        Expanded(
          flex: 2,
          child: Text('Water', textAlign: TextAlign.right, style: style),
        ),
        Expanded(
          flex: 2,
          child: Text('Robot hrs', textAlign: TextAlign.right, style: style),
        ),
      ],
    );
  }

  // ── 6. SPECS CARD ──────────────────────────────────────────────────────────
  Widget _buildSpecsCard() {
    return GcsCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const GcsSectionLabel('Wiperque Specifications Used'),
          const SizedBox(height: 10),
          _buildKeyValueRow(
            'Machine speed',
            '${_specs.machineSpeedMPerMin.toStringAsFixed(0)} m/min',
          ),
          _buildKeyValueRow(
            'Cleaning rate',
            '≈ ${_specs.cleaningRateSqFtPerMin.toStringAsFixed(1)} sq ft '
                '(${_specs.cleaningRateSqMPerMin.toStringAsFixed(0)} m²) per min',
          ),
          _buildKeyValueRow(
            'Tank capacity / water use',
            '${_specs.tankCapacityL.toStringAsFixed(0)} L · '
                '${(_specs.waterUseLPerMin * 1000).toStringAsFixed(0)} ml per min',
          ),
          _buildKeyValueRow(
            'Cleaning per tank',
            '${_specs.cleaningMinPerTank.toStringAsFixed(0)} min · '
                '${CleaningCalculatorEngine.formatNumber(_specs.areaPerTankSqFt)} sq ft '
                '(${_specs.areaPerTankSqM.toStringAsFixed(0)} m²)',
          ),
          _buildKeyValueRow(
            'Refill time per tank',
            '${_specs.refillTimeMin.toStringAsFixed(0)} min',
          ),
        ],
      ),
    );
  }

  Widget _buildKeyValueRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: AppTheme.body(fontSize: 12.5, color: AppTheme.textMid)),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: AppTheme.mono(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: AppTheme.textHi,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ═════════════════════════════════════════════════════════════════════════════
// ILLUSTRATION 1: Building Facade & Suspended Wiperque Robots
// ═════════════════════════════════════════════════════════════════════════════
class _FacadeCoveragePainter extends CustomPainter {
  final List<DayPlanItem> days;
  final int robotCount;
  final Color primary;
  final Color secondary;
  final Color border;
  final Color surface;
  final Color textCol;

  _FacadeCoveragePainter({
    required this.days,
    required this.robotCount,
    required this.primary,
    required this.secondary,
    required this.border,
    required this.surface,
    required this.textCol,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final bldgRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(size.width * 0.14, 18, size.width * 0.72, size.height - 28),
      const Radius.circular(8),
    );

    // Building shell
    canvas.drawRRect(bldgRect, Paint()..color = surface);

    // Day-by-day horizontal bands inside facade
    final totalDays = math.max(1, days.length);
    final bandHeight = bldgRect.height / math.min(totalDays, 8);
    canvas.save();
    canvas.clipRRect(bldgRect);
    for (int i = 0; i < math.min(totalDays, 8); i++) {
      final frac = i < days.length ? days[i].fillFraction : 1.0;
      final bandRect = Rect.fromLTWH(
        bldgRect.left,
        bldgRect.top + i * bandHeight,
        bldgRect.width * frac,
        bandHeight - 1,
      );
      canvas.drawRect(
        bandRect,
        Paint()..color = primary.withOpacity(i.isEven ? 0.24 : 0.14),
      );
    }

    // Glass mullion grid
    final gridPaint = Paint()
      ..color = border.withOpacity(0.55)
      ..strokeWidth = 1;
    const cols = 6;
    const rows = 5;
    for (int c = 1; c < cols; c++) {
      final x = bldgRect.left + (bldgRect.width / cols) * c;
      canvas.drawLine(Offset(x, bldgRect.top), Offset(x, bldgRect.bottom), gridPaint);
    }
    for (int r = 1; r < rows; r++) {
      final y = bldgRect.top + (bldgRect.height / rows) * r;
      canvas.drawLine(Offset(bldgRect.left, y), Offset(bldgRect.right, y), gridPaint);
    }
    canvas.restore();

    // Building outline + roof parapet
    canvas.drawRRect(
      bldgRect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = border,
    );
    canvas.drawLine(
      Offset(bldgRect.left - 10, bldgRect.bottom),
      Offset(bldgRect.right + 10, bldgRect.bottom),
      Paint()
        ..color = border
        ..strokeWidth = 2,
    );

    // Suspended Wiperque robots (capped visually at 5)
    final visibleBots = robotCount.clamp(1, 5);
    final ropePaint = Paint()
      ..color = secondary.withOpacity(0.75)
      ..strokeWidth = 1.4;
    for (int i = 0; i < visibleBots; i++) {
      final x = bldgRect.left +
          bldgRect.width * ((i + 1) / (visibleBots + 1));
      final botY = bldgRect.top + bldgRect.height * (0.28 + (i % 2) * 0.22);

      // Roof anchor + rope
      canvas.drawCircle(Offset(x, bldgRect.top - 5), 3, Paint()..color = secondary);
      canvas.drawLine(Offset(x, bldgRect.top - 5), Offset(x, botY), ropePaint);

      // Robot body
      final botRect = RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(x, botY), width: 22, height: 15),
        const Radius.circular(4),
      );
      canvas.drawRRect(botRect, Paint()..color = secondary);
      canvas.drawRRect(
        botRect,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..color = surface,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _FacadeCoveragePainter old) =>
      old.robotCount != robotCount || old.days.length != days.length;
}

// ═════════════════════════════════════════════════════════════════════════════
// ILLUSTRATION 2: 6 L Tank & 20m Clean / 5m Refill Cycle
// ═════════════════════════════════════════════════════════════════════════════
class _TankCyclePainter extends CustomPainter {
  final double tankLiters;
  final double cleanMin;
  final double refillMin;
  final int totalFills;
  final Color waterColor;
  final Color refillColor;
  final Color border;
  final Color textHi;
  final Color textMid;

  _TankCyclePainter({
    required this.tankLiters,
    required this.cleanMin,
    required this.refillMin,
    required this.totalFills,
    required this.waterColor,
    required this.refillColor,
    required this.border,
    required this.textHi,
    required this.textMid,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // Left side: 6 L Water Tank graphic
    final tankW = math.min(72.0, size.width * 0.28);
    final tankH = size.height - 32;
    final tankRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(14, 18, tankW, tankH),
      const Radius.circular(10),
    );

    // Tank cap
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(14 + tankW * 0.3, 10, tankW * 0.4, 8),
        const Radius.circular(3),
      ),
      Paint()..color = border,
    );

    // Water fill (80% visual level)
    canvas.save();
    canvas.clipRRect(tankRect);
    final fillTop = tankRect.top + tankRect.height * 0.20;
    canvas.drawRect(
      Rect.fromLTRB(tankRect.left, fillTop, tankRect.right, tankRect.bottom),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [waterColor.withOpacity(0.55), waterColor.withOpacity(0.9)],
        ).createShader(tankRect.outerRect),
    );
    canvas.restore();

    canvas.drawRRect(
      tankRect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = border,
    );

    _drawText(
      canvas,
      '${tankLiters.toStringAsFixed(0)} L',
      Offset(tankRect.center.dx, tankRect.center.dy + 6),
      textHi,
      15,
      FontWeight.w800,
      centered: true,
    );

    // Right side: Cycle Ring (20 min Clean / 5 min Refill)
    final rightLeft = tankRect.right + 22;
    final rightW = size.width - rightLeft - 10;
    final center = Offset(rightLeft + rightW * 0.5, size.height * 0.5);
    final radius = math.min(rightW, size.height) * 0.38;
    final cycleTotal = cleanMin + refillMin;
    final cleanSweep = (cleanMin / cycleTotal) * 2 * math.pi;
    final refillSweep = (refillMin / cycleTotal) * 2 * math.pi;

    final arcRect = Rect.fromCircle(center: center, radius: radius);
    canvas.drawArc(
      arcRect,
      -math.pi / 2,
      cleanSweep,
      false,
      Paint()
        ..color = waterColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 10
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawArc(
      arcRect,
      -math.pi / 2 + cleanSweep + 0.08,
      math.max(0.1, refillSweep - 0.16),
      false,
      Paint()
        ..color = refillColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 10
        ..strokeCap = StrokeCap.round,
    );

    _drawText(
      canvas,
      '${cycleTotal.toStringAsFixed(0)} min',
      Offset(center.dx, center.dy - 8),
      textHi,
      14,
      FontWeight.w800,
      centered: true,
    );
    _drawText(
      canvas,
      'per cycle',
      Offset(center.dx, center.dy + 9),
      textMid,
      10,
      FontWeight.w600,
      centered: true,
    );
  }

  void _drawText(
    Canvas canvas,
    String text,
    Offset pos,
    Color color,
    double size,
    FontWeight weight, {
    bool centered = false,
  }) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(color: color, fontSize: size, fontWeight: weight),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final offset = centered
        ? Offset(pos.dx - tp.width / 2, pos.dy - tp.height / 2)
        : pos;
    tp.paint(canvas, offset);
  }

  @override
  bool shouldRepaint(covariant _TankCyclePainter old) =>
      old.totalFills != totalFills || old.tankLiters != tankLiters;
}










// import 'package:flutter/material.dart';
// import '../models/calculator_models.dart';
// import '../services/calculator_engine.dart';
// import 'package:vivid_mapping_sandbox/ui/app_theme.dart';

// class CleaningCalculatorScreen extends StatefulWidget {
//   const CleaningCalculatorScreen({super.key});

//   @override
//   State<CleaningCalculatorScreen> createState() =>
//       _CleaningCalculatorScreenState();
// }

// class _CleaningCalculatorScreenState extends State<CleaningCalculatorScreen> {
//   // ── Theme-driven colours (read live from the active theme) ────────────────
//   Color get _bg => AppTheme.bg;
//   Color get _input => AppTheme.bgRaised.withOpacity(0.7);
//   Color get _accent => AppTheme.cyan;
//   Color get _border => AppTheme.borderDim;
//   Color get _muted => AppTheme.textMid;

//   final _specs = const WiperqueSpecs();

//   late final TextEditingController _areaCtrl;
//   late final TextEditingController _workHoursCtrl;
//   late final TextEditingController _breakHoursCtrl;
//   late final TextEditingController _workDaysCtrl;
//   late final TextEditingController _robotsCtrl;

//   AreaUnit _unit = AreaUnit.sqFt;
//   CleaningFrequency _frequency = CleaningFrequency.weekly;

//   @override
//   void initState() {
//     super.initState();
//     _areaCtrl = TextEditingController(text: '50000');
//     _workHoursCtrl = TextEditingController(text: '8');
//     _breakHoursCtrl = TextEditingController(text: '1');
//     _workDaysCtrl = TextEditingController(text: '6');
//     _robotsCtrl = TextEditingController(text: '1');
//   }

//   @override
//   void dispose() {
//     _areaCtrl.dispose();
//     _workHoursCtrl.dispose();
//     _breakHoursCtrl.dispose();
//     _workDaysCtrl.dispose();
//     _robotsCtrl.dispose();
//     super.dispose();
//   }

//   CalculatorInput get _currentInput => CalculatorInput(
//         area: double.tryParse(_areaCtrl.text) ?? 0,
//         unit: _unit,
//         frequency: _frequency,
//         workingHoursPerDay: double.tryParse(_workHoursCtrl.text) ?? 8,
//         breakHoursPerDay: double.tryParse(_breakHoursCtrl.text) ?? 1,
//         workingDaysPerWeek: int.tryParse(_workDaysCtrl.text) ?? 6,
//         robotCount: int.tryParse(_robotsCtrl.text) ?? 1,
//       );

//   // ── Text helpers ──────────────────────────────────────────────────────────
//   TextStyle _title(double size) => AppTheme.display(
//         fontSize: size,
//         fontWeight: FontWeight.w700,
//         color: AppTheme.textHi,
//       );

//   TextStyle _label(double size) =>
//       AppTheme.body(fontSize: size, color: _muted);

//   @override
//   Widget build(BuildContext context) {
//     final input = _currentInput;
//     final result = CleaningCalculatorEngine.calculate(input, specs: _specs);

//     return Scaffold(
//       backgroundColor: _bg,
//       appBar: AppBar(
//         backgroundColor: _bg,
//         surfaceTintColor: Colors.transparent,
//         foregroundColor: AppTheme.textHi,
//         iconTheme: IconThemeData(color: AppTheme.textHi),
//         elevation: 0,
//         title: Text(
//           'Wiperque Façade Cleaning Calculator',
//           style: AppTheme.display(
//             fontWeight: FontWeight.w700,
//             fontSize: 18,
//             color: AppTheme.textHi,
//           ),
//         ),
//       ),
//       body: Container(
//         decoration: BoxDecoration(gradient: AppTheme.canvasGradient),
//         child: LayoutBuilder(
//           builder: (context, constraints) {
//             final isWide = constraints.maxWidth >= 820;

//             return SingleChildScrollView(
//               padding: const EdgeInsets.all(16),
//               child: Column(
//                 crossAxisAlignment: CrossAxisAlignment.stretch,
//                 children: [
//                   if (isWide)
//                     Row(
//                       crossAxisAlignment: CrossAxisAlignment.start,
//                       children: [
//                         Expanded(flex: 5, child: _buildInputCard()),
//                         const SizedBox(width: 16),
//                         Expanded(
//                           flex: 6,
//                           child: _buildHeroSummaryCard(input, result),
//                         ),
//                       ],
//                     )
//                   else ...[
//                     _buildInputCard(),
//                     const SizedBox(height: 16),
//                     _buildHeroSummaryCard(input, result),
//                   ],
//                   const SizedBox(height: 16),
//                   if (isWide)
//                     Row(
//                       crossAxisAlignment: CrossAxisAlignment.start,
//                       children: [
//                         Expanded(child: _buildDayByDayCard(input, result)),
//                         const SizedBox(width: 16),
//                         Expanded(child: _buildOverTimeAndDailyCard(result)),
//                       ],
//                     )
//                   else ...[
//                     _buildDayByDayCard(input, result),
//                     const SizedBox(height: 16),
//                     _buildOverTimeAndDailyCard(result),
//                   ],
//                   const SizedBox(height: 16),
//                   _buildSpecsCard(),
//                 ],
//               ),
//             );
//           },
//         ),
//       ),
//     );
//   }

//   Widget _buildCard({required Widget child}) {
//     return Container(
//       padding: const EdgeInsets.all(18),
//       decoration: AppTheme.card(radius: AppTheme.rLg),
//       child: child,
//     );
//   }

//   Widget _buildInputCard() {
//     return _buildCard(
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           Text('Your building', style: _title(17)),
//           const SizedBox(height: 14),
//           Text('Total façade area to clean', style: _label(13)),
//           const SizedBox(height: 6),
//           Row(
//             children: [
//               Expanded(child: _buildNumberField(_areaCtrl)),
//               const SizedBox(width: 8),
//               _buildToggleChip(
//                 label: 'sq ft',
//                 selected: _unit == AreaUnit.sqFt,
//                 onTap: () => setState(() => _unit = AreaUnit.sqFt),
//               ),
//               const SizedBox(width: 6),
//               _buildToggleChip(
//                 label: 'm²',
//                 selected: _unit == AreaUnit.sqM,
//                 onTap: () => setState(() => _unit = AreaUnit.sqM),
//               ),
//             ],
//           ),
//           const SizedBox(height: 16),
//           Text('How often do you want it cleaned?', style: _label(13)),
//           const SizedBox(height: 6),
//           Row(
//             children: [
//               Expanded(
//                 child: _buildToggleChip(
//                   label: 'Daily',
//                   selected: _frequency == CleaningFrequency.daily,
//                   onTap: () =>
//                       setState(() => _frequency = CleaningFrequency.daily),
//                 ),
//               ),
//               const SizedBox(width: 8),
//               Expanded(
//                 child: _buildToggleChip(
//                   label: 'Weekly',
//                   selected: _frequency == CleaningFrequency.weekly,
//                   onTap: () =>
//                       setState(() => _frequency = CleaningFrequency.weekly),
//                 ),
//               ),
//             ],
//           ),
//           const SizedBox(height: 16),
//           Row(
//             children: [
//               Expanded(
//                 child: _buildLabeledField('Working hours / day', _workHoursCtrl),
//               ),
//               const SizedBox(width: 12),
//               Expanded(
//                 child: _buildLabeledField('Break hours', _breakHoursCtrl),
//               ),
//             ],
//           ),
//           const SizedBox(height: 12),
//           Row(
//             children: [
//               Expanded(
//                 child: _buildLabeledField('Working days / week', _workDaysCtrl),
//               ),
//               const SizedBox(width: 12),
//               Expanded(
//                 child: _buildLabeledField('Number of robots', _robotsCtrl),
//               ),
//             ],
//           ),
//         ],
//       ),
//     );
//   }

//   Widget _buildLabeledField(String label, TextEditingController controller) {
//     return Column(
//       crossAxisAlignment: CrossAxisAlignment.start,
//       children: [
//         Text(label, style: _label(12)),
//         const SizedBox(height: 6),
//         _buildNumberField(controller),
//       ],
//     );
//   }

//   Widget _buildNumberField(TextEditingController controller) {
//     return TextField(
//       controller: controller,
//       keyboardType: const TextInputType.numberWithOptions(decimal: true),
//       cursorColor: _accent,
//       style: AppTheme.mono(
//         color: AppTheme.textHi,
//         fontWeight: FontWeight.w600,
//       ),
//       onChanged: (_) => setState(() {}),
//       decoration: InputDecoration(
//         filled: true,
//         fillColor: _input,
//         isDense: true,
//         contentPadding:
//             const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
//         border: OutlineInputBorder(
//           borderRadius: BorderRadius.circular(AppTheme.rXs),
//           borderSide: BorderSide(color: _border),
//         ),
//         enabledBorder: OutlineInputBorder(
//           borderRadius: BorderRadius.circular(AppTheme.rXs),
//           borderSide: BorderSide(color: _border),
//         ),
//         focusedBorder: OutlineInputBorder(
//           borderRadius: BorderRadius.circular(AppTheme.rXs),
//           borderSide: BorderSide(color: _accent, width: 1.4),
//         ),
//       ),
//     );
//   }

//   Widget _buildToggleChip({
//     required String label,
//     required bool selected,
//     required VoidCallback onTap,
//   }) {
//     return InkWell(
//       onTap: onTap,
//       borderRadius: BorderRadius.circular(AppTheme.rXs),
//       child: Container(
//         padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
//         alignment: Alignment.center,
//         decoration: BoxDecoration(
//           color: selected ? _accent.withOpacity(0.18) : _input,
//           borderRadius: BorderRadius.circular(AppTheme.rXs),
//           border: Border.all(color: selected ? _accent : _border),
//         ),
//         child: Text(
//           label,
//           style: AppTheme.body(
//             color: selected ? _accent : AppTheme.textMid,
//             fontWeight: FontWeight.w600,
//           ),
//         ),
//       ),
//     );
//   }

//   Widget _buildHeroSummaryCard(CalculatorInput input, CalculatorResult result) {
//     final areaFormatted =
//         '${CleaningCalculatorEngine.formatNumber(input.areaSqFt)} sq ft '
//         '(${CleaningCalculatorEngine.formatNumber(input.areaSqM)} m²)';
//     final statusText = result.spareDays >= 0
//         ? '${input.robotCount} robot(s) can clean the whole building within ${result.targetDays} working day(s), with ${result.spareDays.toStringAsFixed(1)} day(s) to spare.'
//         : '${input.robotCount} robot(s) need ${result.workingDays.toStringAsFixed(1)} days. Use ${result.robotsNeeded} robot(s) to finish within ${result.targetDays} day(s).';

//     return _buildCard(
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           Text('Time to clean the whole building once', style: _label(13)),
//           const SizedBox(height: 4),
//           Row(
//             crossAxisAlignment: CrossAxisAlignment.baseline,
//             textBaseline: TextBaseline.alphabetic,
//             children: [
//               Text(
//                 result.workingDays.toStringAsFixed(1),
//                 style: AppTheme.display(
//                   color: AppTheme.textHi,
//                   fontSize: 40,
//                   fontWeight: FontWeight.w800,
//                 ),
//               ),
//               const SizedBox(width: 8),
//               Text('working days', style: _label(18)),
//             ],
//           ),
//           Text(
//             '$areaFormatted with ${input.robotCount} robot(s), '
//             '${input.netWorkingHoursPerDay.toStringAsFixed(1)} h net/day.',
//             style: _label(12),
//           ),
//           const SizedBox(height: 16),
//           Row(
//             children: [
//               Expanded(
//                 child: _buildMetricTile(
//                   value: CleaningCalculatorEngine.formatWater(
//                       result.waterPerCleaningL),
//                   label: 'Water per full cleaning',
//                   highlight: true,
//                 ),
//               ),
//               const SizedBox(width: 10),
//               Expanded(
//                 child: _buildMetricTile(
//                   value: CleaningCalculatorEngine.formatDuration(
//                       result.totalRunTimeMin),
//                   label: 'Machine run time (cleaning + refills)',
//                 ),
//               ),
//             ],
//           ),
//           const SizedBox(height: 10),
//           Row(
//             children: [
//               Expanded(
//                 child: _buildMetricTile(
//                   value: '${result.tankFills}',
//                   label:
//                       'Tank fills (${_specs.tankCapacityL.toStringAsFixed(0)} L each)',
//                 ),
//               ),
//               const SizedBox(width: 10),
//               Expanded(
//                 child: _buildMetricTile(
//                   value: '${result.robotsNeeded}',
//                   label:
//                       'Robots needed to finish within ${result.targetDays} day(s)',
//                 ),
//               ),
//             ],
//           ),
//           const SizedBox(height: 12),
//           Container(
//             width: double.infinity,
//             padding: const EdgeInsets.all(10),
//             decoration: BoxDecoration(
//               color: _input,
//               borderRadius: BorderRadius.circular(AppTheme.rXs),
//               border: Border.all(color: _border),
//             ),
//             child: Text(
//               statusText,
//               style: AppTheme.body(fontSize: 12, color: AppTheme.textMid),
//             ),
//           ),
//         ],
//       ),
//     );
//   }

//   Widget _buildMetricTile({
//     required String value,
//     required String label,
//     bool highlight = false,
//   }) {
//     final Color onAccent = AppTheme.on(_accent);
//     return Container(
//       padding: const EdgeInsets.all(12),
//       decoration: BoxDecoration(
//         color: highlight ? _accent : _input,
//         borderRadius: BorderRadius.circular(AppTheme.rSm),
//         border: Border.all(color: highlight ? _accent : _border),
//       ),
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           Text(
//             value,
//             style: AppTheme.display(
//               color: highlight ? onAccent : AppTheme.textHi,
//               fontSize: 20,
//               fontWeight: FontWeight.w800,
//             ),
//           ),
//           const SizedBox(height: 2),
//           Text(
//             label,
//             style: AppTheme.body(
//               color: highlight ? onAccent.withOpacity(0.8) : _muted,
//               fontSize: 11,
//             ),
//           ),
//         ],
//       ),
//     );
//   }

//   Widget _buildDayByDayCard(CalculatorInput input, CalculatorResult result) {
//     final capDisplay = _unit == AreaUnit.sqFt
//         ? '${CleaningCalculatorEngine.formatNumber(result.dailyAreaSqFt * input.robotCount)} sq ft'
//         : '${CleaningCalculatorEngine.formatNumber(result.dailyAreaSqM * input.robotCount)} m²';

//     return _buildCard(
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           Text('Day-by-day cleaning plan', style: _title(17)),
//           const SizedBox(height: 14),
//           ...result.dayByDayPlan.take(14).map((item) {
//             final areaLabel = _unit == AreaUnit.sqFt
//                 ? '${CleaningCalculatorEngine.formatNumber(item.areaSqFt)} sq ft'
//                 : '${CleaningCalculatorEngine.formatNumber(item.areaSqM)} m²';
//             return Padding(
//               padding: const EdgeInsets.only(bottom: 10),
//               child: Row(
//                 children: [
//                   SizedBox(
//                     width: 54,
//                     child: Text(
//                       'Day ${item.dayNumber}',
//                       style: AppTheme.body(
//                         color: AppTheme.textMid,
//                         fontSize: 13,
//                       ),
//                     ),
//                   ),
//                   Expanded(
//                     child: ClipRRect(
//                       borderRadius: BorderRadius.circular(6),
//                       child: LinearProgressIndicator(
//                         value: item.fillFraction,
//                         minHeight: 14,
//                         backgroundColor: _input,
//                         valueColor: AlwaysStoppedAnimation<Color>(_accent),
//                       ),
//                     ),
//                   ),
//                   const SizedBox(width: 10),
//                   SizedBox(
//                     width: 86,
//                     child: Text(
//                       areaLabel,
//                       textAlign: TextAlign.right,
//                       style: AppTheme.mono(
//                         color: AppTheme.textMid,
//                         fontSize: 12,
//                       ),
//                     ),
//                   ),
//                 ],
//               ),
//             );
//           }),
//           if (result.dayByDayPlan.length > 14)
//             Text(
//               '+ ${result.dayByDayPlan.length - 14} more days...',
//               style: _label(12),
//             ),
//           const SizedBox(height: 6),
//           Text(
//             'A full bar is one day at full capacity: $capDisplay with ${input.robotCount} robot(s).',
//             style: _label(12),
//           ),
//         ],
//       ),
//     );
//   }

//   Widget _buildOverTimeAndDailyCard(CalculatorResult result) {
//     final cell = AppTheme.mono(color: AppTheme.textHi, fontSize: 13);

//     return _buildCard(
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           Text('Water & time over time', style: _title(17)),
//           const SizedBox(height: 12),
//           _buildTableHeader(),
//           Divider(color: _border),
//           ...result.overTime.map(
//             (row) => Padding(
//               padding: const EdgeInsets.symmetric(vertical: 6),
//               child: Row(
//                 children: [
//                   Expanded(
//                     flex: 3,
//                     child: Text(
//                       row.label,
//                       style: AppTheme.body(
//                         color: AppTheme.textMid,
//                         fontSize: 13,
//                       ),
//                     ),
//                   ),
//                   Expanded(
//                     flex: 2,
//                     child: Text(
//                       row.cleanings % 1 == 0
//                           ? row.cleanings.toStringAsFixed(0)
//                           : row.cleanings.toStringAsFixed(1),
//                       textAlign: TextAlign.right,
//                       style: cell,
//                     ),
//                   ),
//                   Expanded(
//                     flex: 2,
//                     child: Text(
//                       CleaningCalculatorEngine.formatWater(row.waterL),
//                       textAlign: TextAlign.right,
//                       style: cell,
//                     ),
//                   ),
//                   Expanded(
//                     flex: 2,
//                     child: Text(
//                       '${row.robotHours.toStringAsFixed(1)} h',
//                       textAlign: TextAlign.right,
//                       style: cell,
//                     ),
//                   ),
//                 ],
//               ),
//             ),
//           ),
//           const SizedBox(height: 16),
//           Text('One robot, one working day', style: _title(16)),
//           const SizedBox(height: 8),
//           _buildKeyValueRow(
//             'Cleaning time',
//             CleaningCalculatorEngine.formatDuration(result.dailyCleaningMin),
//           ),
//           _buildKeyValueRow(
//             'Refills',
//             '${result.dailyRefillsCount.toStringAsFixed(1)} × ${_specs.refillTimeMin.toStringAsFixed(0)} min = '
//                 '${CleaningCalculatorEngine.formatDuration(result.dailyRefillMin)}',
//           ),
//           _buildKeyValueRow(
//             'Area cleaned',
//             '${CleaningCalculatorEngine.formatNumber(result.dailyAreaSqFt)} sq ft · '
//                 '${CleaningCalculatorEngine.formatNumber(result.dailyAreaSqM)} m²',
//           ),
//           _buildKeyValueRow(
//             'Water used',
//             CleaningCalculatorEngine.formatWater(result.dailyWaterL),
//           ),
//         ],
//       ),
//     );
//   }

//   Widget _buildTableHeader() {
//     final style = _label(12);
//     return Row(
//       children: [
//         Expanded(flex: 3, child: Text('Period', style: style)),
//         Expanded(
//           flex: 2,
//           child: Text('Cleanings', textAlign: TextAlign.right, style: style),
//         ),
//         Expanded(
//           flex: 2,
//           child: Text('Water', textAlign: TextAlign.right, style: style),
//         ),
//         Expanded(
//           flex: 2,
//           child: Text('Robot hours', textAlign: TextAlign.right, style: style),
//         ),
//       ],
//     );
//   }

//   Widget _buildSpecsCard() {
//     return _buildCard(
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           Text('Wiperque specifications used', style: _title(16)),
//           const SizedBox(height: 10),
//           _buildKeyValueRow(
//             'Machine speed',
//             '${_specs.machineSpeedMPerMin.toStringAsFixed(0)} m/min',
//           ),
//           _buildKeyValueRow(
//             'Cleaning rate',
//             '≈ ${_specs.cleaningRateSqFtPerMin.toStringAsFixed(1)} sq ft '
//                 '(${_specs.cleaningRateSqMPerMin.toStringAsFixed(0)} m²) per min',
//           ),
//           _buildKeyValueRow(
//             'Tank capacity / water use',
//             '${_specs.tankCapacityL.toStringAsFixed(0)} L · '
//                 '${(_specs.waterUseLPerMin * 1000).toStringAsFixed(0)} ml per min',
//           ),
//           _buildKeyValueRow(
//             'Cleaning per tank',
//             '${_specs.cleaningMinPerTank.toStringAsFixed(0)} min · '
//                 '${CleaningCalculatorEngine.formatNumber(_specs.areaPerTankSqFt)} sq ft '
//                 '(${_specs.areaPerTankSqM.toStringAsFixed(0)} m²)',
//           ),
//           _buildKeyValueRow(
//             'Refill time per tank',
//             '${_specs.refillTimeMin.toStringAsFixed(0)} min',
//           ),
//         ],
//       ),
//     );
//   }

//   Widget _buildKeyValueRow(String label, String value) {
//     return Padding(
//       padding: const EdgeInsets.symmetric(vertical: 5),
//       child: Row(
//         mainAxisAlignment: MainAxisAlignment.spaceBetween,
//         children: [
//           Text(label, style: _label(13)),
//           Text(
//             value,
//             style: AppTheme.mono(
//               color: AppTheme.textHi,
//               fontSize: 13,
//               fontWeight: FontWeight.w600,
//             ),
//           ),
//         ],
//       ),
//     );
//   }
// }



// // import 'package:flutter/material.dart';
// // import '../models/calculator_models.dart';
// // import '../services/calculator_engine.dart';
// // import 'package:vivid_mapping_sandbox/ui/app_theme.dart';

// // class CleaningCalculatorScreen extends StatefulWidget {
// //   const CleaningCalculatorScreen({super.key});

// //   @override
// //   State<CleaningCalculatorScreen> createState() =>
// //       _CleaningCalculatorScreenState();
// // }

// // class _CleaningCalculatorScreenState extends State<CleaningCalculatorScreen> {
// //   static const _bgDark = Color(0xFF07161F);
// //   static const _cardDark = Color(0xFF0E2330);
// //   static const _inputDark = Color(0xFF091923);
// //   static const _accentCyan = Color(0xFF28B8DC);
// //   static const _borderColor = Color(0xFF1D3A4C);
// //   static const _textMuted = Color(0xFF8AA8B8);

// //   final _specs = const WiperqueSpecs();

// //   late final TextEditingController _areaCtrl;
// //   late final TextEditingController _workHoursCtrl;
// //   late final TextEditingController _breakHoursCtrl;
// //   late final TextEditingController _workDaysCtrl;
// //   late final TextEditingController _robotsCtrl;

// //   AreaUnit _unit = AreaUnit.sqFt;
// //   CleaningFrequency _frequency = CleaningFrequency.weekly;

// //   @override
// //   void initState() {
// //     super.initState();
// //     _areaCtrl = TextEditingController(text: '50000');
// //     _workHoursCtrl = TextEditingController(text: '8');
// //     _breakHoursCtrl = TextEditingController(text: '1');
// //     _workDaysCtrl = TextEditingController(text: '6');
// //     _robotsCtrl = TextEditingController(text: '1');
// //   }

// //   @override
// //   void dispose() {
// //     _areaCtrl.dispose();
// //     _workHoursCtrl.dispose();
// //     _breakHoursCtrl.dispose();
// //     _workDaysCtrl.dispose();
// //     _robotsCtrl.dispose();
// //     super.dispose();
// //   }

// //   CalculatorInput get _currentInput => CalculatorInput(
// //         area: double.tryParse(_areaCtrl.text) ?? 0,
// //         unit: _unit,
// //         frequency: _frequency,
// //         workingHoursPerDay: double.tryParse(_workHoursCtrl.text) ?? 8,
// //         breakHoursPerDay: double.tryParse(_breakHoursCtrl.text) ?? 1,
// //         workingDaysPerWeek: int.tryParse(_workDaysCtrl.text) ?? 6,
// //         robotCount: int.tryParse(_robotsCtrl.text) ?? 1,
// //       );

// //   @override
// //   Widget build(BuildContext context) {
// //     final input = _currentInput;
// //     final result = CleaningCalculatorEngine.calculate(input, specs: _specs);

// //     return Scaffold(
// //       backgroundColor: _bgDark,
// //       appBar: AppBar(
// //         backgroundColor: _bgDark,
// //         elevation: 0,
// //         title: const Text(
// //           'Wiperque Façade Cleaning Calculator',
// //           style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
// //         ),
// //       ),
// //       body: LayoutBuilder(
// //         builder: (context, constraints) {
// //           final isWide = constraints.maxWidth >= 820;

// //           return SingleChildScrollView(
// //             padding: const EdgeInsets.all(16),
// //             child: Column(
// //               crossAxisAlignment: CrossAxisAlignment.stretch,
// //               children: [
// //                 if (isWide)
// //                   Row(
// //                     crossAxisAlignment: CrossAxisAlignment.start,
// //                     children: [
// //                       Expanded(flex: 5, child: _buildInputCard()),
// //                       const SizedBox(width: 16),
// //                       Expanded(flex: 6, child: _buildHeroSummaryCard(input, result)),
// //                     ],
// //                   )
// //                 else ...[
// //                   _buildInputCard(),
// //                   const SizedBox(height: 16),
// //                   _buildHeroSummaryCard(input, result),
// //                 ],
// //                 const SizedBox(height: 16),
// //                 if (isWide)
// //                   Row(
// //                     crossAxisAlignment: CrossAxisAlignment.start,
// //                     children: [
// //                       Expanded(child: _buildDayByDayCard(input, result)),
// //                       const SizedBox(width: 16),
// //                       Expanded(child: _buildOverTimeAndDailyCard(result)),
// //                     ],
// //                   )
// //                 else ...[
// //                   _buildDayByDayCard(input, result),
// //                   const SizedBox(height: 16),
// //                   _buildOverTimeAndDailyCard(result),
// //                 ],
// //                 const SizedBox(height: 16),
// //                 _buildSpecsCard(),
// //               ],
// //             ),
// //           );
// //         },
// //       ),
// //     );
// //   }

// //   Widget _buildCard({required Widget child}) {
// //     return Container(
// //       padding: const EdgeInsets.all(18),
// //       decoration: BoxDecoration(
// //         color: _cardDark,
// //         borderRadius: BorderRadius.circular(14),
// //         border: Border.all(color: _borderColor),
// //       ),
// //       child: child,
// //     );
// //   }

// //   Widget _buildInputCard() {
// //     return _buildCard(
// //       child: Column(
// //         crossAxisAlignment: CrossAxisAlignment.start,
// //         children: [
// //           const Text(
// //             'Your building',
// //             style: TextStyle(
// //               color: Colors.white,
// //               fontSize: 17,
// //               fontWeight: FontWeight.w700,
// //             ),
// //           ),
// //           const SizedBox(height: 14),
// //           const Text(
// //             'Total façade area to clean',
// //             style: TextStyle(color: _textMuted, fontSize: 13),
// //           ),
// //           const SizedBox(height: 6),
// //           Row(
// //             children: [
// //               Expanded(child: _buildNumberField(_areaCtrl)),
// //               const SizedBox(width: 8),
// //               _buildToggleChip(
// //                 label: 'sq ft',
// //                 selected: _unit == AreaUnit.sqFt,
// //                 onTap: () => setState(() => _unit = AreaUnit.sqFt),
// //               ),
// //               const SizedBox(width: 6),
// //               _buildToggleChip(
// //                 label: 'm²',
// //                 selected: _unit == AreaUnit.sqM,
// //                 onTap: () => setState(() => _unit = AreaUnit.sqM),
// //               ),
// //             ],
// //           ),
// //           const SizedBox(height: 16),
// //           const Text(
// //             'How often do you want it cleaned?',
// //             style: TextStyle(color: _textMuted, fontSize: 13),
// //           ),
// //           const SizedBox(height: 6),
// //           Row(
// //             children: [
// //               Expanded(
// //                 child: _buildToggleChip(
// //                   label: 'Daily',
// //                   selected: _frequency == CleaningFrequency.daily,
// //                   onTap: () =>
// //                       setState(() => _frequency = CleaningFrequency.daily),
// //                 ),
// //               ),
// //               const SizedBox(width: 8),
// //               Expanded(
// //                 child: _buildToggleChip(
// //                   label: 'Weekly',
// //                   selected: _frequency == CleaningFrequency.weekly,
// //                   onTap: () =>
// //                       setState(() => _frequency = CleaningFrequency.weekly),
// //                 ),
// //               ),
// //             ],
// //           ),
// //           const SizedBox(height: 16),
// //           Row(
// //             children: [
// //               Expanded(
// //                 child: _buildLabeledField('Working hours / day', _workHoursCtrl),
// //               ),
// //               const SizedBox(width: 12),
// //               Expanded(
// //                 child: _buildLabeledField('Break hours', _breakHoursCtrl),
// //               ),
// //             ],
// //           ),
// //           const SizedBox(height: 12),
// //           Row(
// //             children: [
// //               Expanded(
// //                 child: _buildLabeledField('Working days / week', _workDaysCtrl),
// //               ),
// //               const SizedBox(width: 12),
// //               Expanded(
// //                 child: _buildLabeledField('Number of robots', _robotsCtrl),
// //               ),
// //             ],
// //           ),
// //         ],
// //       ),
// //     );
// //   }

// //   Widget _buildLabeledField(String label, TextEditingController controller) {
// //     return Column(
// //       crossAxisAlignment: CrossAxisAlignment.start,
// //       children: [
// //         Text(label, style: const TextStyle(color: _textMuted, fontSize: 12)),
// //         const SizedBox(height: 6),
// //         _buildNumberField(controller),
// //       ],
// //     );
// //   }

// //   Widget _buildNumberField(TextEditingController controller) {
// //     return TextField(
// //       controller: controller,
// //       keyboardType: const TextInputType.numberWithOptions(decimal: true),
// //       style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
// //       onChanged: (_) => setState(() {}),
// //       decoration: InputDecoration(
// //         filled: true,
// //         fillColor: _inputDark,
// //         isDense: true,
// //         contentPadding:
// //             const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
// //         enabledBorder: OutlineInputBorder(
// //           borderRadius: BorderRadius.circular(8),
// //           borderSide: const BorderSide(color: _borderColor),
// //         ),
// //         focusedBorder: OutlineInputBorder(
// //           borderRadius: BorderRadius.circular(8),
// //           borderSide: const BorderSide(color: _accentCyan),
// //         ),
// //       ),
// //     );
// //   }

// //   Widget _buildToggleChip({
// //     required String label,
// //     required bool selected,
// //     required VoidCallback onTap,
// //   }) {
// //     return InkWell(
// //       onTap: onTap,
// //       borderRadius: BorderRadius.circular(8),
// //       child: Container(
// //         padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
// //         alignment: Alignment.center,
// //         decoration: BoxDecoration(
// //           color: selected ? _accentCyan.withOpacity(0.2) : _inputDark,
// //           borderRadius: BorderRadius.circular(8),
// //           border: Border.all(color: selected ? _accentCyan : _borderColor),
// //         ),
// //         child: Text(
// //           label,
// //           style: TextStyle(
// //             color: selected ? _accentCyan : Colors.white70,
// //             fontWeight: FontWeight.w600,
// //           ),
// //         ),
// //       ),
// //     );
// //   }

// //   Widget _buildHeroSummaryCard(CalculatorInput input, CalculatorResult result) {
// //     final areaFormatted =
// //         '${CleaningCalculatorEngine.formatNumber(input.areaSqFt)} sq ft '
// //         '(${CleaningCalculatorEngine.formatNumber(input.areaSqM)} m²)';
// //     final statusText = result.spareDays >= 0
// //         ? '${input.robotCount} robot(s) can clean the whole building within ${result.targetDays} working day(s), with ${result.spareDays.toStringAsFixed(1)} day(s) to spare.'
// //         : '${input.robotCount} robot(s) need ${result.workingDays.toStringAsFixed(1)} days. Use ${result.robotsNeeded} robot(s) to finish within ${result.targetDays} day(s).';

// //     return _buildCard(
// //       child: Column(
// //         crossAxisAlignment: CrossAxisAlignment.start,
// //         children: [
// //           const Text(
// //             'Time to clean the whole building once',
// //             style: TextStyle(color: _textMuted, fontSize: 13),
// //           ),
// //           const SizedBox(height: 4),
// //           Row(
// //             crossAxisAlignment: CrossAxisAlignment.baseline,
// //             textBaseline: TextBaseline.alphabetic,
// //             children: [
// //               Text(
// //                 result.workingDays.toStringAsFixed(1),
// //                 style: const TextStyle(
// //                   color: Colors.white,
// //                   fontSize: 40,
// //                   fontWeight: FontWeight.w800,
// //                 ),
// //               ),
// //               const SizedBox(width: 8),
// //               const Text(
// //                 'working days',
// //                 style: TextStyle(color: _textMuted, fontSize: 18),
// //               ),
// //             ],
// //           ),
// //           Text(
// //             '$areaFormatted with ${input.robotCount} robot(s), '
// //             '${input.netWorkingHoursPerDay.toStringAsFixed(1)} h net/day.',
// //             style: const TextStyle(color: _textMuted, fontSize: 12),
// //           ),
// //           const SizedBox(height: 16),
// //           Row(
// //             children: [
// //               Expanded(
// //                 child: _buildMetricTile(
// //                   value: CleaningCalculatorEngine.formatWater(
// //                       result.waterPerCleaningL),
// //                   label: 'Water per full cleaning',
// //                   highlight: true,
// //                 ),
// //               ),
// //               const SizedBox(width: 10),
// //               Expanded(
// //                 child: _buildMetricTile(
// //                   value: CleaningCalculatorEngine.formatDuration(
// //                       result.totalRunTimeMin),
// //                   label: 'Machine run time (cleaning + refills)',
// //                 ),
// //               ),
// //             ],
// //           ),
// //           const SizedBox(height: 10),
// //           Row(
// //             children: [
// //               Expanded(
// //                 child: _buildMetricTile(
// //                   value: '${result.tankFills}',
// //                   label:
// //                       'Tank fills (${_specs.tankCapacityL.toStringAsFixed(0)} L each)',
// //                 ),
// //               ),
// //               const SizedBox(width: 10),
// //               Expanded(
// //                 child: _buildMetricTile(
// //                   value: '${result.robotsNeeded}',
// //                   label:
// //                       'Robots needed to finish within ${result.targetDays} day(s)',
// //                 ),
// //               ),
// //             ],
// //           ),
// //           const SizedBox(height: 12),
// //           Container(
// //             width: double.infinity,
// //             padding: const EdgeInsets.all(10),
// //             decoration: BoxDecoration(
// //               color: _inputDark,
// //               borderRadius: BorderRadius.circular(8),
// //               border: Border.all(color: _borderColor),
// //             ),
// //             child: Text(
// //               statusText,
// //               style: const TextStyle(color: Colors.white70, fontSize: 12),
// //             ),
// //           ),
// //         ],
// //       ),
// //     );
// //   }

// //   Widget _buildMetricTile({
// //     required String value,
// //     required String label,
// //     bool highlight = false,
// //   }) {
// //     return Container(
// //       padding: const EdgeInsets.all(12),
// //       decoration: BoxDecoration(
// //         color: highlight ? _accentCyan : _inputDark,
// //         borderRadius: BorderRadius.circular(10),
// //         border: Border.all(color: highlight ? _accentCyan : _borderColor),
// //       ),
// //       child: Column(
// //         crossAxisAlignment: CrossAxisAlignment.start,
// //         children: [
// //           Text(
// //             value,
// //             style: TextStyle(
// //               color: highlight ? _bgDark : Colors.white,
// //               fontSize: 20,
// //               fontWeight: FontWeight.w800,
// //             ),
// //           ),
// //           const SizedBox(height: 2),
// //           Text(
// //             label,
// //             style: TextStyle(
// //               color: highlight ? _bgDark.withOpacity(0.8) : _textMuted,
// //               fontSize: 11,
// //             ),
// //           ),
// //         ],
// //       ),
// //     );
// //   }

// //   Widget _buildDayByDayCard(CalculatorInput input, CalculatorResult result) {
// //     final capDisplay = _unit == AreaUnit.sqFt
// //         ? '${CleaningCalculatorEngine.formatNumber(result.dailyAreaSqFt * input.robotCount)} sq ft'
// //         : '${CleaningCalculatorEngine.formatNumber(result.dailyAreaSqM * input.robotCount)} m²';

// //     return _buildCard(
// //       child: Column(
// //         crossAxisAlignment: CrossAxisAlignment.start,
// //         children: [
// //           const Text(
// //             'Day-by-day cleaning plan',
// //             style: TextStyle(
// //               color: Colors.white,
// //               fontSize: 17,
// //               fontWeight: FontWeight.w700,
// //             ),
// //           ),
// //           const SizedBox(height: 14),
// //           ...result.dayByDayPlan.take(14).map((item) {
// //             final areaLabel = _unit == AreaUnit.sqFt
// //                 ? '${CleaningCalculatorEngine.formatNumber(item.areaSqFt)} sq ft'
// //                 : '${CleaningCalculatorEngine.formatNumber(item.areaSqM)} m²';
// //             return Padding(
// //               padding: const EdgeInsets.only(bottom: 10),
// //               child: Row(
// //                 children: [
// //                   SizedBox(
// //                     width: 54,
// //                     child: Text(
// //                       'Day ${item.dayNumber}',
// //                       style:
// //                           const TextStyle(color: Colors.white70, fontSize: 13),
// //                     ),
// //                   ),
// //                   Expanded(
// //                     child: ClipRRect(
// //                       borderRadius: BorderRadius.circular(6),
// //                       child: LinearProgressIndicator(
// //                         value: item.fillFraction,
// //                         minHeight: 14,
// //                         backgroundColor: _inputDark,
// //                         valueColor:
// //                             const AlwaysStoppedAnimation<Color>(_accentCyan),
// //                       ),
// //                     ),
// //                   ),
// //                   const SizedBox(width: 10),
// //                   SizedBox(
// //                     width: 86,
// //                     child: Text(
// //                       areaLabel,
// //                       textAlign: TextAlign.right,
// //                       style:
// //                           const TextStyle(color: Colors.white70, fontSize: 12),
// //                     ),
// //                   ),
// //                 ],
// //               ),
// //             );
// //           }),
// //           if (result.dayByDayPlan.length > 14)
// //             Text(
// //               '+ ${result.dayByDayPlan.length - 14} more days...',
// //               style: const TextStyle(color: _textMuted, fontSize: 12),
// //             ),
// //           const SizedBox(height: 6),
// //           Text(
// //             'A full bar is one day at full capacity: $capDisplay with ${input.robotCount} robot(s).',
// //             style: const TextStyle(color: _textMuted, fontSize: 12),
// //           ),
// //         ],
// //       ),
// //     );
// //   }

// //   Widget _buildOverTimeAndDailyCard(CalculatorResult result) {
// //     return _buildCard(
// //       child: Column(
// //         crossAxisAlignment: CrossAxisAlignment.start,
// //         children: [
// //           const Text(
// //             'Water & time over time',
// //             style: TextStyle(
// //               color: Colors.white,
// //               fontSize: 17,
// //               fontWeight: FontWeight.w700,
// //             ),
// //           ),
// //           const SizedBox(height: 12),
// //           _buildTableHeader(),
// //           const Divider(color: _borderColor),
// //           ...result.overTime.map(
// //             (row) => Padding(
// //               padding: const EdgeInsets.symmetric(vertical: 6),
// //               child: Row(
// //                 children: [
// //                   Expanded(
// //                     flex: 3,
// //                     child: Text(row.label,
// //                         style: const TextStyle(color: Colors.white70)),
// //                   ),
// //                   Expanded(
// //                     flex: 2,
// //                     child: Text(
// //                       row.cleanings % 1 == 0
// //                           ? row.cleanings.toStringAsFixed(0)
// //                           : row.cleanings.toStringAsFixed(1),
// //                       textAlign: TextAlign.right,
// //                       style: const TextStyle(color: Colors.white),
// //                     ),
// //                   ),
// //                   Expanded(
// //                     flex: 2,
// //                     child: Text(
// //                       CleaningCalculatorEngine.formatWater(row.waterL),
// //                       textAlign: TextAlign.right,
// //                       style: const TextStyle(color: Colors.white),
// //                     ),
// //                   ),
// //                   Expanded(
// //                     flex: 2,
// //                     child: Text(
// //                       '${row.robotHours.toStringAsFixed(1)} h',
// //                       textAlign: TextAlign.right,
// //                       style: const TextStyle(color: Colors.white),
// //                     ),
// //                   ),
// //                 ],
// //               ),
// //             ),
// //           ),
// //           const SizedBox(height: 16),
// //           const Text(
// //             'One robot, one working day',
// //             style: TextStyle(
// //               color: Colors.white,
// //               fontSize: 16,
// //               fontWeight: FontWeight.w700,
// //             ),
// //           ),
// //           const SizedBox(height: 8),
// //           _buildKeyValueRow(
// //             'Cleaning time',
// //             CleaningCalculatorEngine.formatDuration(result.dailyCleaningMin),
// //           ),
// //           _buildKeyValueRow(
// //             'Refills',
// //             '${result.dailyRefillsCount.toStringAsFixed(1)} × ${_specs.refillTimeMin.toStringAsFixed(0)} min = '
// //                 '${CleaningCalculatorEngine.formatDuration(result.dailyRefillMin)}',
// //           ),
// //           _buildKeyValueRow(
// //             'Area cleaned',
// //             '${CleaningCalculatorEngine.formatNumber(result.dailyAreaSqFt)} sq ft · '
// //                 '${CleaningCalculatorEngine.formatNumber(result.dailyAreaSqM)} m²',
// //           ),
// //           _buildKeyValueRow(
// //             'Water used',
// //             CleaningCalculatorEngine.formatWater(result.dailyWaterL),
// //           ),
// //         ],
// //       ),
// //     );
// //   }

// //   Widget _buildTableHeader() {
// //     const style = TextStyle(color: _textMuted, fontSize: 12);
// //     return const Row(
// //       children: [
// //         Expanded(flex: 3, child: Text('Period', style: style)),
// //         Expanded(
// //             flex: 2,
// //             child: Text('Cleanings', textAlign: TextAlign.right, style: style)),
// //         Expanded(
// //             flex: 2,
// //             child: Text('Water', textAlign: TextAlign.right, style: style)),
// //         Expanded(
// //             flex: 2,
// //             child:
// //                 Text('Robot hours', textAlign: TextAlign.right, style: style)),
// //       ],
// //     );
// //   }

// //   Widget _buildSpecsCard() {
// //     return _buildCard(
// //       child: Column(
// //         crossAxisAlignment: CrossAxisAlignment.start,
// //         children: [
// //           const Text(
// //             'Wiperque specifications used',
// //             style: TextStyle(
// //               color: Colors.white,
// //               fontSize: 16,
// //               fontWeight: FontWeight.w700,
// //             ),
// //           ),
// //           const SizedBox(height: 10),
// //           _buildKeyValueRow(
// //             'Machine speed',
// //             '${_specs.machineSpeedMPerMin.toStringAsFixed(0)} m/min',
// //           ),
// //           _buildKeyValueRow(
// //             'Cleaning rate',
// //             '≈ ${_specs.cleaningRateSqFtPerMin.toStringAsFixed(1)} sq ft '
// //                 '(${_specs.cleaningRateSqMPerMin.toStringAsFixed(0)} m²) per min',
// //           ),
// //           _buildKeyValueRow(
// //             'Tank capacity / water use',
// //             '${_specs.tankCapacityL.toStringAsFixed(0)} L · '
// //                 '${(_specs.waterUseLPerMin * 1000).toStringAsFixed(0)} ml per min',
// //           ),
// //           _buildKeyValueRow(
// //             'Cleaning per tank',
// //             '${_specs.cleaningMinPerTank.toStringAsFixed(0)} min · '
// //                 '${CleaningCalculatorEngine.formatNumber(_specs.areaPerTankSqFt)} sq ft '
// //                 '(${_specs.areaPerTankSqM.toStringAsFixed(0)} m²)',
// //           ),
// //           _buildKeyValueRow(
// //             'Refill time per tank',
// //             '${_specs.refillTimeMin.toStringAsFixed(0)} min',
// //           ),
// //         ],
// //       ),
// //     );
// //   }

// //   Widget _buildKeyValueRow(String label, String value) {
// //     return Padding(
// //       padding: const EdgeInsets.symmetric(vertical: 5),
// //       child: Row(
// //         mainAxisAlignment: MainAxisAlignment.spaceBetween,
// //         children: [
// //           Text(label, style: const TextStyle(color: _textMuted, fontSize: 13)),
// //           Text(
// //             value,
// //             style: const TextStyle(
// //               color: Colors.white,
// //               fontSize: 13,
// //               fontWeight: FontWeight.w600,
// //             ),
// //           ),
// //         ],
// //       ),
// //     );
// //   }
// // }

