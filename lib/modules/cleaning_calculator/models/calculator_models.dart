enum AreaUnit { sqFt, sqM }

enum CleaningFrequency { daily, weekly }

class WiperqueSpecs {
  final double machineSpeedMPerMin;
  final double cleaningRateSqMPerMin;
  final double tankCapacityL;
  final double waterUseLPerMin;
  final double refillTimeMin;

  const WiperqueSpecs({
    this.machineSpeedMPerMin = 8.0,
    this.cleaningRateSqMPerMin = 6.0,
    this.tankCapacityL = 6.0, // Corrected from 7.5 L
    this.waterUseLPerMin = 0.3, // 300 ml/min
    this.refillTimeMin = 5.0,
  });

  static const double sqFtPerSqM = 10.7639104;

  double get cleaningRateSqFtPerMin => cleaningRateSqMPerMin * sqFtPerSqM;
  double get cleaningMinPerTank => tankCapacityL / waterUseLPerMin; // 20 min
  double get areaPerTankSqM => cleaningMinPerTank * cleaningRateSqMPerMin; // 120 m²
  double get areaPerTankSqFt => areaPerTankSqM * sqFtPerSqM; // ~1,292 sq ft
  double get cycleTimeMin => cleaningMinPerTank + refillTimeMin; // 25 min
}

class CalculatorInput {
  final double area;
  final AreaUnit unit;
  final CleaningFrequency frequency;
  final double workingHoursPerDay;
  final double breakHoursPerDay;
  final int workingDaysPerWeek;
  final int robotCount;

  const CalculatorInput({
    this.area = 50000,
    this.unit = AreaUnit.sqFt,
    this.frequency = CleaningFrequency.weekly,
    this.workingHoursPerDay = 8,
    this.breakHoursPerDay = 1,
    this.workingDaysPerWeek = 6,
    this.robotCount = 1,
  });

  double get netWorkingHoursPerDay =>
      (workingHoursPerDay - breakHoursPerDay).clamp(0.5, 24.0);

  double get areaSqM =>
      unit == AreaUnit.sqM ? area : area / WiperqueSpecs.sqFtPerSqM;

  double get areaSqFt =>
      unit == AreaUnit.sqFt ? area : area * WiperqueSpecs.sqFtPerSqM;
}

class DayPlanItem {
  final int dayNumber;
  final double areaSqM;
  final double areaSqFt;
  final double fillFraction; // 0.0 to 1.0

  const DayPlanItem({
    required this.dayNumber,
    required this.areaSqM,
    required this.areaSqFt,
    required this.fillFraction,
  });
}

class PeriodSummary {
  final String label;
  final double cleanings;
  final double waterL;
  final double robotHours;

  const PeriodSummary({
    required this.label,
    required this.cleanings,
    required this.waterL,
    required this.robotHours,
  });
}

class CalculatorResult {
  final double workingDays;
  final double waterPerCleaningL;
  final double totalRunTimeMin;
  final int tankFills;
  final int robotsNeeded;
  final int targetDays;
  final double spareDays;

  // One robot, one working day
  final double dailyCleaningMin;
  final double dailyRefillMin;
  final double dailyRefillsCount;
  final double dailyAreaSqM;
  final double dailyAreaSqFt;
  final double dailyWaterL;

  // Breakdowns
  final List<DayPlanItem> dayByDayPlan;
  final List<PeriodSummary> overTime;

  const CalculatorResult({
    required this.workingDays,
    required this.waterPerCleaningL,
    required this.totalRunTimeMin,
    required this.tankFills,
    required this.robotsNeeded,
    required this.targetDays,
    required this.spareDays,
    required this.dailyCleaningMin,
    required this.dailyRefillMin,
    required this.dailyRefillsCount,
    required this.dailyAreaSqM,
    required this.dailyAreaSqFt,
    required this.dailyWaterL,
    required this.dayByDayPlan,
    required this.overTime,
  });
}

