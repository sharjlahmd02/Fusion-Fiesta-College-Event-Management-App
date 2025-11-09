import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AdminService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  CollectionReference get _users => _db.collection('users');
  CollectionReference get _events => _db.collection('events');

  // -------------- APPROVE STAFF USER --------------
  Future<void> approveStaffUser(String userId) async {
    final userRef = _users.doc(userId);
    await userRef.update({'approved': true});
  }

  // -------------- REJECT STAFF USER --------------
  Future<void> rejectStaffUser(String userId) async {
    final userRef = _users.doc(userId);
    await userRef.delete();
  }

  // -------------- DELETE EVENT (with subcollections) --------------
  Future<void> deleteEvent(String eventId) async {
    try {
      final eventRef = _events.doc(eventId);

      // Subcollections you want to delete manually
      final subCollections = [
        'registrations',
        'attendance',
        'feedback',
        'checkin_sessions',
        'certificates',
      ];

      // Loop through subcollections
      for (final sub in subCollections) {
        final colRef = eventRef.collection(sub);
        final snap = await colRef.get();

        for (final doc in snap.docs) {
          await doc.reference.delete();
        }
      }

      // Finally delete the main event doc
      await eventRef.delete();
    } catch (e) {
      throw "Failed to delete event and subcollections: $e";
    }
  }

  // -------------- FLAG EVENT --------------
  Future<void> flagEvent(String eventId, String reason) async {
    final eventRef = _events.doc(eventId);
    await eventRef.update({
      'flagged': true,
      'flagReason': reason,
      'flaggedAt': FieldValue.serverTimestamp(),
    });
  }

  // -------------- GET PENDING APPROVAL USERS --------------
  Stream<List<Map<String, dynamic>>> getPendingStaffApprovals() {
    return _users
        .where('role', isEqualTo: 'Organizer')
        .where('approved', isEqualTo: false)
        .snapshots()
        .map((snap) {
      return snap.docs
          .map((doc) => Map<String, dynamic>.from(doc.data() as Map))
          .toList();
    });
  }

  // -------------- GET FLAGGED EVENTS --------------
  Stream<List<Map<String, dynamic>>> getFlaggedEvents() {
    return _events
        .where('flagged', isEqualTo: true)
        .snapshots()
        .map((snap) {
      return snap.docs
          .map((doc) => Map<String, dynamic>.from(doc.data() as Map))
          .toList();
    });
  }
}
