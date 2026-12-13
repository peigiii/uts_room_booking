import '../models/room_request.dart';

class LocalRequestParser {
  const LocalRequestParser();

  static const facilityAliases = <String, List<String>>{
    'Projector': ['projector', '投影机', '投影仪', '投影'],
    'Air Conditioning': ['air conditioning', 'aircon', 'air-con', '冷气', '空调'],
    'Whiteboard': ['whiteboard', '白板'],
    'Wi-Fi': ['wi-fi', 'wifi', '无线网络'],
    'Computers': ['computers', 'computer', '电脑'],
    'Microphone': ['microphone', '麦克风', '话筒'],
    'Display Screen': ['display screen', '显示屏', '电视'],
    'Power Outlets': ['power outlets', 'power socket', '插座'],
  };

  RequestInterpretation parse(String message, RoomRequest previous, DateTime now, {bool chinese = false}) {
    final text = _normalise(message.toLowerCase());
    var request = previous;
    String? question;
    final today = DateTime.utc(now.year, now.month, now.day);
    String? date;
    final iso = RegExp(r'\b(\d{4})-(\d{1,2})-(\d{1,2})\b').firstMatch(text);
    final short = RegExp(r'(?:(\d{4})年)?(\d{1,2})月(\d{1,2})[日号]?').firstMatch(text);
    final slash = RegExp(r'\b(\d{1,2})/(\d{1,2})(?:/(\d{4}))?\b').firstMatch(text);
    final english = RegExp(
      r'\b(\d{1,2})\s+(jan(?:uary)?|feb(?:ruary)?|mar(?:ch)?|apr(?:il)?|may|jun(?:e)?|jul(?:y)?|aug(?:ust)?|sep(?:tember)?|oct(?:ober)?|nov(?:ember)?|dec(?:ember)?)(?:\s+(\d{4}))?\b',
    ).firstMatch(text);
    if (iso != null) {
      date = _date(iso[1]!, iso[2]!, iso[3]!);
    } else if (short != null) {
      date = _date(short[1] ?? '${now.year}', short[2]!, short[3]!);
    } else if (slash != null) {
      date = _date(slash[3] ?? '${now.year}', slash[2]!, slash[1]!);
    } else if (english != null) {
      const months = ['jan', 'feb', 'mar', 'apr', 'may', 'jun', 'jul', 'aug', 'sep', 'oct', 'nov', 'dec'];
      date = _date(english[3] ?? '${now.year}', '${months.indexOf(english[2]!.substring(0, 3)) + 1}', english[1]!);
    } else if (text.contains('后天') || text.contains('day after tomorrow')) {
      date = calendarDate(today.add(const Duration(days: 2)));
    } else if (text.contains('明天') || text.contains('tomorrow')) {
      date = calendarDate(today.add(const Duration(days: 1)));
    } else if (text.contains('今天') || RegExp(r'\btoday\b').hasMatch(text)) {
      date = calendarDate(today);
    } else {
      const weekdays = ['monday', 'tuesday', 'wednesday', 'thursday', 'friday', 'saturday', 'sunday'];
      final cn = RegExp(r'(下|本|这)?(?:星期|周|礼拜)([一二三四五六日天])').firstMatch(text);
      final en = RegExp('\\b(?:(next|this)\\s+)?(${weekdays.join('|')})\\b').firstMatch(text);
      if (cn != null || en != null) {
        final target = cn != null ? '一二三四五六日天'.indexOf(cn[2]!) + 1 : weekdays.indexOf(en![2]!) + 1;
        final weekday = target == 8 ? 7 : target;
        final nextWeek = cn?[1] == '下' || en?[1] == 'next';
        final thisWeek = cn?[1] == '本' || cn?[1] == '这' || en?[1] == 'this';
        var offset = weekday - today.weekday;
        if (nextWeek) {
          offset += 7;
        } else if (offset < 0 && !thisWeek) {
          offset += 7;
        }
        date = calendarDate(today.add(Duration(days: offset)));
      }
    }
    if (date != null) {
      if (RoomRequest(date: date).day == null) {
        return RequestInterpretation(previous, question: 'That calendar date does not exist. Please enter it again.');
      }
      request = request.copyWith(date: date);
    }

    final people = RegExp(r'(-?\d+(?:\.\d+)?)\s*(?:个?人|位|people\b|persons?\b|pax\b|participants?\b|students?\b)')
        .firstMatch(text);
    if (people != null) request = request.copyWith(attendees: int.tryParse(people[1]!) ?? 0);
    if (people == null &&
        previous.date != null &&
        previous.startMinute != null &&
        previous.attendees == null &&
        RegExp(r'^\d+$').hasMatch(text.trim())) {
      request = request.copyWith(attendees: int.tryParse(text.trim()));
    }

    final facilities = request.facilities.toSet();
    if (RegExp(r'(?:any|no) (?:equipment|facilities)|设备不限|不需要任何设备').hasMatch(text)) facilities.clear();
    for (final entry in facilityAliases.entries) {
      for (final alias in entry.value) {
        final index = text.indexOf(alias);
        if (index < 0) continue;
        final prefix = text.substring(index > 16 ? index - 16 : 0, index);
        final negated = RegExp(r'(?:不要|不需要|不用|without|no|remove|don.t need)\s*$').hasMatch(prefix);
        if (negated) {
          facilities.remove(entry.key);
        } else {
          facilities.add(entry.key);
        }
        break;
      }
    }
    request = request.copyWith(facilities: facilities.toList());

    for (final requirement in RegExp(r'(?:\bwith\b|需要|要)\s*([^,，。]+)').allMatches(text)) {
      var remaining = requirement[1]!;
      final aliases = facilityAliases.values.expand((values) => values).toList()
        ..sort((a, b) => b.length.compareTo(a.length));
      for (final alias in aliases) {
        remaining = remaining.replaceAll(alias, '');
      }
      remaining = remaining.replaceAll(
        RegExp(r'\b(?:a|an|and|also|room|classroom|equipment|please)\b|课室|教室|房间|设备|一间|一个|带有|有|和|及|还有|不|任何|[\s、&+]+'),
        '',
      );
      if (remaining.isNotEmpty) {
        question = 'Basic mode could not fully understand the equipment or other requirements. Please confirm them in Edit details.';
      }
    }

    final purpose = RegExp(r'(?:purpose\s*[:：]|用途\s*[:：]?)(.+)').firstMatch(text);
    if (purpose != null) request = request.copyWith(purpose: purpose[1]!.trim());
    if (purpose == null && RegExp(r'group discussion|小组讨论').hasMatch(text)) {
      request = request.copyWith(purpose: 'Group discussion');
    }
    if (text.contains('any building') || text.contains('楼栋不限')) request = request.copyWith(clearBuilding: true);
    final building = RegExp(r'(?:building|楼栋)\s*[:：]\s*([^,，\n]+)').firstMatch(text);
    if (building != null) request = request.copyWith(building: building[1]!.trim());

    // Remove date tokens before looking for a time range such as 14-16.
    var timeText = text;
    for (final match in [iso, short, slash, english]) {
      if (match != null) timeText = timeText.replaceFirst(match[0]!, ' ');
    }
    const token = r'(?:(?:上午|早上|下午|傍晚|晚上|中午)\s*)?\d{1,2}(?::\d{1,2}|[点时](?:半|\d{1,2}分?)?)?\s*(?:am|pm)?';
    final range = RegExp('(?<![\\d:])($token)\\s*(?:到|至|[-–—~])\\s*($token)(?!\\d)').firstMatch(timeText);
    final duration = RegExp(r'(?:用|使用|for\s*)?(\d+(?:\.\d+)?)\s*(?:个?小时|hours?|hrs?)').firstMatch(timeText);
    if (range != null) {
      final a = range[1]!, b = range[2]!;
      final periodA = _period(a), periodB = _period(b);
      final start = _time(a, periodA ?? periodB);
      final end = _time(b, periodB ?? periodA);
      request = request.copyWith(startMinute: start, endMinute: end, clearTime: true);
      if (start == null || end == null) {
        question = 'Please specify AM/PM, or use 24-hour times such as 14:00-16:00.';
      }
    } else {
      final single = RegExp(
        r'(?:上午|早上|下午|傍晚|晚上|中午)\s*\d{1,2}(?:[点时](?:半|\d{1,2}分?)?)?|\b\d{1,2}:\d{2}\s*(?:am|pm)?|\b\d{1,2}\s*(?:am|pm)\b',
      ).firstMatch(timeText);
      if (single != null) {
        request = request.copyWith(startMinute: _time(single[0]!, _period(single[0]!)), clearTime: true);
      }
      if (duration != null && request.startMinute != null) {
        final minutes = (double.parse(duration[1]!) * 60).round();
        request = request.copyWith(endMinute: request.startMinute! + minutes);
      }
    }
    if (RegExp(r'\d{1,2}\s*(?:号|日)\s*(?:到|至|[-~])\s*\d{1,2}\s*(?:号|日)|every day|每天|每天都|recurring').hasMatch(text)) {
      question = 'I can find a room for one date at a time. Please choose one specific date.';
    }
    if (date == null && RegExp(r'\d{1,2}[号日]').hasMatch(text)) {
      question = 'Please include the month as well as the day.';
    }
    return RequestInterpretation(request, question: question);
  }

  String _date(String year, String month, String day) =>
      '${year.padLeft(4, '0')}-${month.padLeft(2, '0')}-${day.padLeft(2, '0')}';

  String? _period(String value) {
    if (RegExp(r'下午|傍晚|晚上|中午|pm').hasMatch(value)) return 'pm';
    if (RegExp(r'上午|早上|am').hasMatch(value)) return 'am';
    return null;
  }

  int? _time(String raw, String? period) {
    final match = RegExp(r'(\d{1,2})(?::(\d{1,2})|[点时](半|\d{1,2}分?)?)?').firstMatch(raw);
    if (match == null) return null;
    var hour = int.parse(match[1]!);
    final chineseMinute = match[3];
    final minute = chineseMinute == '半' ? 30 : int.tryParse(match[2] ?? chineseMinute?.replaceAll('分', '') ?? '0') ?? 0;
    if (hour == 24 && minute == 0 && period == null && raw.contains(':')) return 1440;
    if (minute > 59 || hour > 23) return -1;
    if (period != null) {
      if (hour < 1 || hour > 12) return -1;
      hour = hour % 12 + (period == 'pm' ? 12 : 0);
    } else if (!raw.contains(':') && hour >= 1 && hour <= 12) {
      return null;
    }
    return hour * 60 + minute;
  }

  String _normalise(String text) {
    final normal = text.replaceAll('：', ':').replaceAll('ａｍ', 'am').replaceAll('ｐｍ', 'pm');
    return normal.replaceAllMapped(RegExp(r'([一二两三四五六七八九十]+)(?=个?人|点|时|月|号|日|个?小时)'), (match) {
      const digits = {'一': 1, '二': 2, '两': 2, '三': 3, '四': 4, '五': 5, '六': 6, '七': 7, '八': 8, '九': 9};
      final value = match[1]!;
      if (value.contains('十')) {
        final parts = value.split('十');
        return '${(digits[parts[0]] ?? 1) * 10 + (digits[parts[1]] ?? 0)}';
      }
      return '${digits[value] ?? value}';
    });
  }
}
