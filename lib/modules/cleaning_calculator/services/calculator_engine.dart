import 'dart:math';
import '../models/calculator_models.dart';
import 'package:vivid_mapping_sandbox/ui/app_theme.dart';

class CleaningCalculatorEngine {
  static CalculatorResult calculate(
    CalculatorInput input, {
    WiperqueSpecs specs = const WiperqueSpecs(),
  }) {
    final safeAreaSqM = max(0.0, input.areaSqM);
    final safeRobots = max(1, input.robotCount);
    final safeDaysPerWeek = input.workingDaysPerWeek.clamp(1, 7);
    final netMinPerDay = input.netWorkingHoursPerDay * 60.0;

    // Total cleaning & water for the whole building
    final pureCleaningMin = safeAreaSqM / specs.cleaningRateSqMPerMin;
    final waterPerCleaningL = pureCleaningMin * specs.waterUseLPerMin;
    final tankFills =
        waterPerCleaningL <= 0 ? 0 : (waterPerCleaningL / specs.tankCapacityL).ceil();
    final totalRefillMin = tankFills * specs.refillTimeMin;
    final totalRunTimeMin = pureCleaningMin + totalRefillMin;

    // One robot, one working day
    final cyclesPerDay = netMinPerDay / specs.cycleTimeMin;
    final dailyCleaningMin = cyclesPerDay * specs.cleaningMinPerTank;
    final dailyRefillMin = cyclesPerDay * specs.refillTimeMin;
    final dailyAreaSqM = dailyCleaningMin * specs.cleaningRateSqMPerMin;
    final dailyAreaSqFt = dailyAreaSqM * WiperqueSpecs.sqFtPerSqM;
    final dailyWaterL = dailyCleaningMin * specs.waterUseLPerMin;

    // Multi-robot working days
    final workingDays = totalRunTimeMin / (netMinPerDay * safeRobots);
    final targetDays =
        input.frequency == CleaningFrequency.daily ? 1 : safeDaysPerWeek;
    final robotsNeeded = totalRunTimeMin <= 0
        ? 1
        : (totalRunTimeMin / (netMinPerDay * targetDays)).ceil();
    final spareDays = targetDays - workingDays;

    // Day-by-day plan
    final dailyFleetCapacitySqM = dailyAreaSqM * safeRobots;
    final List<DayPlanItem> dayByDayPlan = [];
    double remainingSqM = safeAreaSqM;
    int day = 1;

    while (remainingSqM > 0.01 && day <= 365) {
      final todaySqM = min(remainingSqM, dailyFleetCapacitySqM);
      dayByDayPlan.add(
        DayPlanItem(
          dayNumber: day,
          areaSqM: todaySqM,
          areaSqFt: todaySqM * WiperqueSpecs.sqFtPerSqM,
          fillFraction: (todaySqM / dailyFleetCapacitySqM).clamp(0.0, 1.0),
        ),
      );
      remainingSqM -= todaySqM;
      day++;
    }

    // Water & time over time
    final cleaningsPerWeek = input.frequency == CleaningFrequency.daily
        ? safeDaysPerWeek.toDouble()
        : 1.0;
    final cleaningsPerMonth = cleaningsPerWeek * (52.0 / 12.0);
    final cleaningsPerYear = cleaningsPerWeek * 52.0;
    final runHoursPerCleaning = totalRunTimeMin / 60.0;

    final overTime = [
      PeriodSummary(
        label: 'Per cleaning',
        cleanings: 1,
        waterL: waterPerCleaningL,
        robotHours: runHoursPerCleaning,
      ),
      PeriodSummary(
        label: 'Per week',
        cleanings: cleaningsPerWeek,
        waterL: waterPerCleaningL * cleaningsPerWeek,
        robotHours: runHoursPerCleaning * cleaningsPerWeek,
      ),
      PeriodSummary(
        label: 'Per month',
        cleanings: cleaningsPerMonth,
        waterL: waterPerCleaningL * cleaningsPerMonth,
        robotHours: runHoursPerCleaning * cleaningsPerMonth,
      ),
      PeriodSummary(
        label: 'Per year',
        cleanings: cleaningsPerYear,
        waterL: waterPerCleaningL * cleaningsPerYear,
        robotHours: runHoursPerCleaning * cleaningsPerYear,
      ),
    ];

    return CalculatorResult(
      workingDays: workingDays,
      waterPerCleaningL: waterPerCleaningL,
      totalRunTimeMin: totalRunTimeMin,
      tankFills: tankFills,
      robotsNeeded: robotsNeeded,
      targetDays: targetDays,
      spareDays: spareDays,
      dailyCleaningMin: dailyCleaningMin,
      dailyRefillMin: dailyRefillMin,
      dailyRefillsCount: cyclesPerDay,
      dailyAreaSqM: dailyAreaSqM,
      dailyAreaSqFt: dailyAreaSqFt,
      dailyWaterL: dailyWaterL,
      dayByDayPlan: dayByDayPlan,
      overTime: overTime,
    );
  }

  static String formatDuration(double totalMinutes) {
    final rounded = totalMinutes.round();
    final hours = rounded ~/ 60;
    final mins = rounded % 60;
    if (hours == 0) return '$mins min';
    if (mins == 0) return '$hours h';
    return '$hours h $mins min';
  }

  static String formatWater(double liters) {
    if (liters >= 1000) {
      return '${(liters / 1000).toStringAsFixed(2)} kL';
    }
    return '${liters.toStringAsFixed(1)} L';
  }

  static String formatNumber(double value, {int decimals = 0}) {
    final fixed = value.toStringAsFixed(decimals);
    final parts = fixed.split('.');
    final intPart = parts[0].replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (m) => '${m[1]},',
    );
    return parts.length > 1 ? 'intPart.{parts[1]}' : intPart;
  }
}

