/// Keeps legacy notifications readable without exposing database identifiers.
String notificationText(String value) => value
    .replaceAll(
      'Your room is ready for your group project discussion.',
      'Your booking is approved. Check the scheduled time in your booking details.',
    )
    .replaceAll(RegExp(r'\b[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}\b', caseSensitive: false), '')
    .replaceAll(RegExp(r'\s{2,}'), ' ')
    .trim();
