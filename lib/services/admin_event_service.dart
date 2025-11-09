import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fusion_fiesta_app/models/event_model.dart';
import 'package:fusion_fiesta_app/utils/exception_handler.dart';

class AdminEventService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  CollectionReference get _events => _db.collection('events');

  
  Future<List<Event>> getAllEvents({String? status}) async {
    try {
      Query q = _events;
      if (status != null) {
        q = q.where('status', isEqualTo: status);
      }
      q = q.orderBy('startTime', descending: false);

      final snap = await q.get();
      return snap.docs
          .map((d) => Event.fromMap(d.data() as Map<String, dynamic>))
          .toList();
    } on FirebaseException catch (e) {
      throw getMessageFromErrorCode(e.code);
    }
  }

  /// ✅ Stream all events for realtime updates
  Stream<List<Event>> allEventsStream({String? status}) {
    Query q = _events.orderBy('startTime', descending: false);
    if (status != null) {
      q = q.where('status', isEqualTo: status);
    }
    return q.snapshots().map(
      (snap) =>
          snap.docs
              .map((d) => Event.fromMap(d.data() as Map<String, dynamic>))
              .toList(),
    );
  }

  /// ✅ Approve event
  Future<void> approveEvent(String eventId, String adminId) async {
    try {
      await _events.doc(eventId).update({
        'status': 'approved',
        'approvedBy': adminId,
        'approvedAt': FieldValue.serverTimestamp(),
      });
    } on FirebaseException catch (e) {
      throw getMessageFromErrorCode(e.code);
    }
  }

  /// ✅ Approve event
  Future<void> setPending(String eventId, String adminId) async {
    try {
      await _events.doc(eventId).update({
        'status': 'pending',
        'approvedBy': adminId,
        'approvedAt': FieldValue.serverTimestamp(),
      });
    } on FirebaseException catch (e) {
      throw getMessageFromErrorCode(e.code);
    }
  }

  /// ✅ Reject event
  Future<void> rejectEvent(
    String eventId,
    String adminId, {
    String? reason,
  }) async {
    try {
      await _events.doc(eventId).update({
        'status': 'rejected',
        'rejectedBy': adminId,
        'rejectedAt': FieldValue.serverTimestamp(),
        'rejectionReason': reason,
      });
    } on FirebaseException catch (e) {
      throw getMessageFromErrorCode(e.code);
    }
  }

  /// ✅ Cancel event (forcefully by admin)
  Future<void> cancelEvent(
    String eventId,
    String adminId, {
    String? reason,
  }) async {
    try {
      await _events.doc(eventId).update({
        'status': 'cancelled',
        'cancelledBy': adminId,
        'cancelledAt': FieldValue.serverTimestamp(),
        'cancellationReason': reason,
      });
    } on FirebaseException catch (e) {
      throw getMessageFromErrorCode(e.code);
    }
  }
}
