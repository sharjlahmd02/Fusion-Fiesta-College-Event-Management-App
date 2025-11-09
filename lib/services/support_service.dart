import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class SupportService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  CollectionReference get _support => _db.collection('support');
  CollectionReference get _users => _db.collection('users');

  // ---------------- SUBMIT SUPPORT QUERY (user) ----------------
  Future<void> submitQuery({
    required String subject,
    required String message,
  }) async {
    try {
      final user = _auth.currentUser;
      if (user == null) throw "Not authenticated";

      final docRef = _support.doc();

      await docRef.set({
        'id': docRef.id,
        'userId': user.uid,
        'subject': subject,
        'message': message,
        'status': 'open', // open | resolved
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw "Failed to submit support query: $e";
    }
  }

  // ---------------- GET USER'S OWN QUERIES ----------------
  Stream<List<Map<String, dynamic>>> myQueries() {
    final user = _auth.currentUser;
    if (user == null) {
      throw "Not authenticated";
    }

    return _support
        .where('userId', isEqualTo: user.uid)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snap) =>
              snap.docs
                  .map(
                    (doc) => Map<String, dynamic>.from(
                      doc.data() as Map<String, dynamic>,
                    ),
                  )
                  .toList(),
        );
  }

  // ---------------- GET ALL QUERIES (admin only) ----------------
  Stream<List<Map<String, dynamic>>> allQueries() {
    return _support
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snap) =>
              snap.docs
                  .map(
                    (doc) => Map<String, dynamic>.from(
                      doc.data() as Map<String, dynamic>,
                    ),
                  )
                  .toList(),
        );
  }

  // ---------------- RESOLVE QUERY (admin) ----------------
  Future<void> resolveQuery(String queryId) async {
    try {
      final user = _auth.currentUser;
      if (user == null) throw "Not authenticated";

      final userDoc = await _users.doc(user.uid).get();
      final data = userDoc.data() as Map<String, dynamic>?;
      final role = data?['role'] as String? ?? '';

      if (role != 'Admin' && role != 'Organizer') {
        throw "Permission denied";
      }

      await _support.doc(queryId).update({
        'status': 'resolved',
        'resolvedAt': FieldValue.serverTimestamp(),
        'resolvedBy': user.uid,
      });
    } catch (e) {
      throw "Failed to resolve support query: $e";
    }
  }
}
