const double kMinBodyWeightKg = 20.0;
const double kMaxBodyWeightKg = 500.0;
final DateTime kEarliestBodyWeightDate = DateTime(2000);

DateTime bodyWeightMinDate([DateTime? initialDate]) {
  if (initialDate != null && initialDate.isBefore(kEarliestBodyWeightDate)) {
    return DateTime(initialDate.year, initialDate.month, initialDate.day);
  }
  return kEarliestBodyWeightDate;
}

DateTime bodyWeightMaxDate([DateTime? reference]) {
  final now = reference ?? DateTime.now();
  return DateTime(now.year, now.month, now.day);
}

class BodyWeightEntry {
  const BodyWeightEntry({
    required this.id,
    required this.weightKg,
    required this.recordedDate,
    this.note,
  });

  final int id;
  final double weightKg;
  final DateTime recordedDate;
  final String? note;

  factory BodyWeightEntry.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final weight = json['weight_kg'];
    final rawDate = json['recorded_date'];
    final note = json['note'];

    if (id is! int ||
        weight is! num ||
        !weight.isFinite ||
        weight <= 0 ||
        rawDate is! String ||
        (note != null && note is! String)) {
      throw const FormatException('Invalid body weight entry.');
    }

    final parsedDate = DateTime.tryParse(rawDate.trim());
    if (parsedDate == null) {
      throw const FormatException('Invalid body weight date.');
    }

    return BodyWeightEntry(
      id: id,
      weightKg: weight.toDouble(),
      recordedDate: DateTime(parsedDate.year, parsedDate.month, parsedDate.day),
      note: note is String && note.trim().isNotEmpty ? note.trim() : null,
    );
  }
}

class BodyWeightSummary {
  const BodyWeightSummary({
    required this.count,
    this.latestWeightKg,
    this.previousWeightKg,
    this.changeFromPreviousKg,
    this.totalChangeKg,
  });

  final int count;
  final double? latestWeightKg;
  final double? previousWeightKg;
  final double? changeFromPreviousKg;
  final double? totalChangeKg;

  factory BodyWeightSummary.fromJson(Map<String, dynamic> json) {
    final count = json['count'];
    if (count is! int || count < 0) {
      throw const FormatException('Invalid body weight summary.');
    }

    double? optNum(String key) {
      final value = json[key];
      if (value == null) return null;
      if (value is num && value.isFinite) return value.toDouble();
      throw const FormatException('Invalid body weight summary value.');
    }

    return BodyWeightSummary(
      count: count,
      latestWeightKg: optNum('latest_weight_kg'),
      previousWeightKg: optNum('previous_weight_kg'),
      changeFromPreviousKg: optNum('change_from_previous_kg'),
      totalChangeKg: optNum('total_change_kg'),
    );
  }
}

class BodyWeightHistoryData {
  const BodyWeightHistoryData({required this.records, required this.summary});

  final List<BodyWeightEntry> records;
  final BodyWeightSummary summary;
}
