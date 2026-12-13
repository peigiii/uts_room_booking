import '../models/booking.dart';

class BookingFile {
  const BookingFile({required this.path, required this.name, required this.size});
  final String path, name;
  final int size;
}

abstract class BookingRepository {
  Stream<List<Booking>> watchMyBookings();
  Future<BookingRules> getRules();
  Future<Booking> createBooking({
    required String roomId,
    required DateTime start,
    required DateTime end,
    required String purpose,
    required int attendees,
  });
  Future<List<Booking>> listMyBookings();
  Future<Booking?> getBooking(String id);
  Future<void> cancel(String id);
  Future<List<Booking>> history();
  Future<Booking> checkIn(String id);
  Future<Booking> checkOut(String id);
  Future<BookingDocument> uploadDocument(Booking booking, BookingFile file);
  Future<String> documentUrl(BookingDocument document);
}
