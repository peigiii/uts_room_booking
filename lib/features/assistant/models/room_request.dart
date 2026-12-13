import 'package:equatable/equatable.dart';

DateTime malaysiaNow([DateTime? instant]) => (instant ?? DateTime.now()).toUtc().add(const Duration(hours: 8));

String calendarDate(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

String clockTime(int minute) => minute < 0 || minute > 1440
    ? '?'
    : '${(minute ~/ 60).toString().padLeft(2, '0')}:${(minute % 60).toString().padLeft(2, '0')}';

class RoomRequest extends Equatable {
  const RoomRequest({
    this.date,
    this.startMinute,
    this.endMinute,
    this.attendees,
    this.facilities = const [],
    this.building,
    this.purpose,
  });

  final String? date;
  final int? startMinute, endMinute, attendees;
  final List<String> facilities;
  final String? building, purpose;

  DateTime? get day {
    final value = date;
    if (value == null || !RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(value)) return null;
    final parsed = DateTime.tryParse(value);
    return parsed != null && calendarDate(parsed) == value ? parsed : null;
  }

  bool get complete => day != null && startMinute != null && endMinute != null && attendees != null;

  // The UI uses Malaysia wall time; repositories always receive real UTC instants.
  DateTime? _instant(int? minute) {
    final date = day;
    if (date == null || minute == null) return null;
    return DateTime.utc(date.year, date.month, date.day).add(Duration(minutes: minute - 480));
  }

  DateTime? get start => _instant(startMinute);
  DateTime? get end => _instant(endMinute);

  RoomRequest copyWith({
    String? date,
    int? startMinute,
    int? endMinute,
    int? attendees,
    List<String>? facilities,
    String? building,
    String? purpose,
    bool clearTime = false,
    bool clearBuilding = false,
  }) => RoomRequest(
    date: date ?? this.date,
    startMinute: clearTime ? startMinute : startMinute ?? this.startMinute,
    endMinute: clearTime ? endMinute : endMinute ?? this.endMinute,
    attendees: attendees ?? this.attendees,
    facilities: List.unmodifiable(facilities ?? this.facilities),
    building: clearBuilding ? null : building ?? this.building,
    purpose: purpose ?? this.purpose,
  );

  Map<String, Object?> toJson() => {
    'date': date,
    'start_minute': startMinute,
    'end_minute': endMinute,
    'attendees': attendees,
    'facilities': facilities,
    'building': building,
    'purpose': purpose,
  };

  factory RoomRequest.fromJson(Map<String, dynamic> json) {
    int? number(String key, int min, int max) {
      final value = json[key];
      if (value == null) return null;
      if (value is! int || value < min || value > max) throw const FormatException('Invalid request number');
      return value;
    }

    String? text(String key, int max) {
      final value = json[key];
      if (value == null) return null;
      if (value is! String || value.length > max) throw const FormatException('Invalid request text');
      return value.trim().isEmpty ? null : value.trim();
    }

    final facilities = json['facilities'];
    if (facilities is! List || facilities.length > 12 || facilities.any((f) => f is! String || f.length > 80)) {
      throw const FormatException('Invalid facilities');
    }
    final result = RoomRequest(
      date: text('date', 10),
      startMinute: number('start_minute', 0, 1439),
      endMinute: number('end_minute', 1, 1440),
      attendees: number('attendees', 1, 10000),
      facilities: List<String>.unmodifiable(facilities),
      building: text('building', 160),
      purpose: text('purpose', 500),
    );
    if (result.date != null && result.day == null) throw const FormatException('Invalid date');
    return result;
  }

  String? missingQuestion(bool chinese) {
    if (day == null) {
      return 'Which date? For example, tomorrow or 2026-12-05.';
    }
    if (startMinute == null || endMinute == null) {
      return 'What start and end time? For example, 14:00-16:00 or 2pm-4pm.';
    }
    if (attendees == null) return 'How many people will use the room?';
    return null;
  }

  String? inputError(bool chinese) {
    if (attendees != null && (attendees! < 1 || attendees! > 10000)) {
      return 'Enter a whole number of people between 1 and 10000.';
    }
    if ((startMinute != null && (startMinute! < 0 || startMinute! >= 1440)) ||
        (endMinute != null && (endMinute! < 1 || endMinute! > 1440))) {
      return 'Enter valid times, for example 14:00-16:00.';
    }
    if (startMinute != null && endMinute != null && endMinute! <= startMinute!) {
      return 'End time must be after start time on the same day.';
    }
    return null;
  }

  @override
  List<Object?> get props => [date, startMinute, endMinute, attendees, facilities, building, purpose];
}

class RequestInterpretation {
  const RequestInterpretation(this.request, {this.question});
  final RoomRequest request;
  final String? question;
}
