import 'package:cloud_firestore/cloud_firestore.dart';

class AnalyticsService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  CollectionReference get _events => _db.collection('events');
  CollectionReference get _registrations => _db.collection('registrations');
  CollectionReference get _certificates => _db.collection('certificates');
  CollectionReference get _feedback => _db.collection('feedback');

  // -------------- GET EVENT STATS --------------
  /// Returns aggregated statistics for a given event:
  /// - registrationsCount
  /// - attendanceCount
  /// - certificatesIssued
  /// - averageRating
  Future<Map<String, dynamic>> getEventStats(String eventId) async {
    try {
      // Fetch event doc
      final eventDoc = await _events.doc(eventId).get();
      if (!eventDoc.exists) throw "Event not found";

      final eventData = eventDoc.data() as Map<String, dynamic>? ?? {};

      // Registrations count
      final regSnap = await _registrations
          .where('eventId', isEqualTo: eventId)
          .get();
      final registrationsCount = regSnap.size;

      // Attendance count
      final attSnap = await _events
          .doc(eventId)
          .collection('attendance')
          .get();
      final attendanceCount = attSnap.size;

      // Certificates issued
      final certSnap = await _certificates
          .where('eventId', isEqualTo: eventId)
          .get();
      final certificatesCount = certSnap.size;

      // Average rating
      final fbSnap = await _feedback
          .where('eventId', isEqualTo: eventId)
          .get();
      double avgRating = 0.0;
      if (fbSnap.docs.isNotEmpty) {
        final ratings = fbSnap.docs
            .map((d) => (d.data() as Map<String, dynamic>)['rating'] as num? ?? 0)
            .toList();
        avgRating = ratings.reduce((a, b) => a + b) / ratings.length;
      }

      return {
        'eventId': eventId,
        'eventName': eventData['title'] ?? '',
        'registrations': registrationsCount,
        'attendance': attendanceCount,
        'certificates': certificatesCount,
        'averageRating': avgRating,
      };
    } catch (e) {
      throw "Failed to fetch event stats: $e";
    }
  }

  // -------------- GET ALL EVENTS STATS (ADMIN DASHBOARD) --------------
  /// Returns stats for all events (admins overview).
  Future<List<Map<String, dynamic>>> getAllEventsStats() async {
    try {
      final eventSnap = await _events.get();
      final futures = eventSnap.docs.map((doc) async {
        final eventId = doc.id;
        return await getEventStats(eventId);
      }).toList();

      return await Future.wait(futures);
    } catch (e) {
      throw "Failed to fetch all events stats: $e";
    }
  }

  // -------------- GET USER EVENT PARTICIPATION STATS --------------
  /// Returns how many events a user registered, attended, and certificates received.
  Future<Map<String, dynamic>> getUserParticipationStats(String userId) async {
    try {
      // Registrations by user
      final regSnap = await _registrations
          .where('userId', isEqualTo: userId)
          .get();

      // Attendance by user
      final attSnap = await _events
          .get();
      int attendedCount = 0;
      for (var ev in attSnap.docs) {
        final check = await _events
            .doc(ev.id)
            .collection('attendance')
            .doc(userId)
            .get();
        if (check.exists) attendedCount++;
      }

      // Certificates received
      final certSnap = await _certificates
          .where('studentId', isEqualTo: userId)
          .get();

      return {
        'userId': userId,
        'eventsRegistered': regSnap.size,
        'eventsAttended': attendedCount,
        'certificatesReceived': certSnap.size,
      };
    } catch (e) {
      throw "Failed to fetch user participation stats: $e";
    }
  }
}


// Use Cases in your app:

// Student Dashboard → "You registered for 6 events, attended 5, got 4 certificates".

// Organizer Dashboard → "Tech Fest: 52 registered, 40 attended, 38 certificates issued, avg rating 4.5".

// Admin Dashboard → Overview of all events with performance comparison.




// more analytics functions (like trending events, top-rated events, department-wise stats),