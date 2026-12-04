enum AnalyticsPeriodType {
  day,
  week,
  month,
  year,
  custom,
}

class AnalyticsPeriod {
  final AnalyticsPeriodType type;
  final DateTime startDate;
  final DateTime endDate;

  const AnalyticsPeriod({
    required this.type,
    required this.startDate,
    required this.endDate,
  });

  factory AnalyticsPeriod.forMonth(DateTime date) {
    final start = DateTime(date.year, date.month, 1);
    final lastDay = DateTime(date.year, date.month + 1, 0).day;
    final end = DateTime(date.year, date.month, lastDay, 23, 59, 59);
    return AnalyticsPeriod(
      type: AnalyticsPeriodType.month,
      startDate: start,
      endDate: end,
    );
  }

  factory AnalyticsPeriod.forWeek(DateTime date) {
    // Week starting Monday
    final monday = date.subtract(Duration(days: date.weekday - 1));
    final start = DateTime(monday.year, monday.month, monday.day);
    final sunday = start.add(const Duration(days: 6));
    final end = DateTime(sunday.year, sunday.month, sunday.day, 23, 59, 59);
    return AnalyticsPeriod(
      type: AnalyticsPeriodType.week,
      startDate: start,
      endDate: end,
    );
  }

  factory AnalyticsPeriod.forDay(DateTime date) {
    final start = DateTime(date.year, date.month, date.day);
    final end = DateTime(date.year, date.month, date.day, 23, 59, 59);
    return AnalyticsPeriod(
      type: AnalyticsPeriodType.day,
      startDate: start,
      endDate: end,
    );
  }

  factory AnalyticsPeriod.forYear(DateTime date) {
    final start = DateTime(date.year, 1, 1);
    final end = DateTime(date.year, 12, 31, 23, 59, 59);
    return AnalyticsPeriod(
      type: AnalyticsPeriodType.year,
      startDate: start,
      endDate: end,
    );
  }

  factory AnalyticsPeriod.custom(DateTime start, DateTime end) {
    return AnalyticsPeriod(
      type: AnalyticsPeriodType.custom,
      startDate: DateTime(start.year, start.month, start.day),
      endDate: DateTime(end.year, end.month, end.day, 23, 59, 59),
    );
  }

  AnalyticsPeriod previousPeriod() {
    switch (type) {
      case AnalyticsPeriodType.day:
        final prev = startDate.subtract(const Duration(days: 1));
        return AnalyticsPeriod.forDay(prev);
      case AnalyticsPeriodType.week:
        final prev = startDate.subtract(const Duration(days: 7));
        return AnalyticsPeriod.forWeek(prev);
      case AnalyticsPeriodType.month:
        final prev = DateTime(startDate.year, startDate.month - 1, 1);
        return AnalyticsPeriod.forMonth(prev);
      case AnalyticsPeriodType.year:
        final prev = DateTime(startDate.year - 1, 1, 1);
        return AnalyticsPeriod.forYear(prev);
      case AnalyticsPeriodType.custom:
        final duration = endDate.difference(startDate);
        final prevEnd = startDate.subtract(const Duration(seconds: 1));
        final prevStart = prevEnd.subtract(duration);
        return AnalyticsPeriod.custom(prevStart, prevEnd);
    }
  }

  AnalyticsPeriod nextPeriod() {
    switch (type) {
      case AnalyticsPeriodType.day:
        final next = startDate.add(const Duration(days: 1));
        return AnalyticsPeriod.forDay(next);
      case AnalyticsPeriodType.week:
        final next = startDate.add(const Duration(days: 7));
        return AnalyticsPeriod.forWeek(next);
      case AnalyticsPeriodType.month:
        final next = DateTime(startDate.year, startDate.month + 1, 1);
        return AnalyticsPeriod.forMonth(next);
      case AnalyticsPeriodType.year:
        final next = DateTime(startDate.year + 1, 1, 1);
        return AnalyticsPeriod.forYear(next);
      case AnalyticsPeriodType.custom:
        final duration = endDate.difference(startDate);
        final nextStart = endDate.add(const Duration(seconds: 1));
        final nextEnd = nextStart.add(duration);
        return AnalyticsPeriod.custom(nextStart, nextEnd);
    }
  }

  AnalyticsPeriod copyWith({
    AnalyticsPeriodType? type,
    DateTime? startDate,
    DateTime? endDate,
  }) {
    return AnalyticsPeriod(
      type: type ?? this.type,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
    );
  }
}
