import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:uuid/uuid.dart';

class FeedbackService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  CollectionReference get _feedback => _db.collection('feedback');
  CollectionReference get _events => _db.collection('events');

  // handy for UI ownership checks
  String? get currentUserId => _auth.currentUser?.uid;

  // -------------- ADD FEEDBACK --------------
  Future<void> addFeedback({
    required String eventId,
    required String comment,
    required double rating,
  }) async {
    try {
      final user = _auth.currentUser;
      if (user == null) throw "Not authenticated";

      final feedbackId = const Uuid().v1();

      final feedbackData = {
        'id': feedbackId,
        'eventId': eventId,
        'userId': user.uid,
        'comment': comment,
        'rating': rating,
        'createdAt': FieldValue.serverTimestamp(),
      };

      // Save feedback
      await _feedback.doc(feedbackId).set(feedbackData);

      // Safely update event rating summary
      final evRef = _events.doc(eventId);
      final evSnap = await evRef.get();

      int ratingCount = 0;
      double ratingSum = 0;

      if (evSnap.exists) {
        final data = evSnap.data() as Map<String, dynamic>;
        ratingCount = (data['ratingCount'] ?? 0) as int;
        ratingSum = (data['ratingSum'] ?? 0).toDouble();
      }

      await evRef.set({
        'ratingCount': ratingCount + 1,
        'ratingSum': ratingSum + rating,
      }, SetOptions(merge: true));
    } catch (e) {
      throw "Failed to add feedback: $e";
    }
  }

  // -------------- GET FEEDBACK FOR EVENT --------------
  Stream<List<Map<String, dynamic>>> getFeedbackForEvent(String eventId) {
    return _feedback
        .where('eventId', isEqualTo: eventId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) {
          return snap.docs
              .map((doc) => Map<String, dynamic>.from(doc.data() as Map))
              .toList();
        });
  }

  // -------------- GET AVERAGE RATING FOR EVENT --------------
  Future<double> getAverageRating(String eventId) async {
    try {
      final evDoc = await _events.doc(eventId).get();
      if (evDoc.exists) {
        final data = Map<String, dynamic>.from(
          evDoc.data() as Map<String, dynamic>,
        );
        final ratingCount = (data['ratingCount'] ?? 0) as num;
        final ratingSum = (data['ratingSum'] ?? 0) as num;
        if (ratingCount == 0) return 0.0;
        return (ratingSum / ratingCount).toDouble();
      }
      return 0.0;
    } catch (e) {
      throw "Failed to fetch rating: $e";
    }
  }

  // -------------- UPDATE FEEDBACK --------------
  Future<void> updateFeedback({
    required String feedbackId,
    String? comment,
    double? newRating,
  }) async {
    try {
      final user = _auth.currentUser;
      if (user == null) throw "Not authenticated";

      final feedbackDoc = await _feedback.doc(feedbackId).get();
      if (!feedbackDoc.exists) throw "Feedback not found";

      final fbData = feedbackDoc.data() as Map<String, dynamic>;
      if (fbData['userId'] != user.uid) {
        throw "You can only edit your feedback";
      }

      final eventId = fbData['eventId'] as String;
      final oldRating = (fbData['rating'] ?? 0).toDouble();

      // Update feedback doc (merge)
      final updates = <String, dynamic>{};
      if (comment != null) updates['comment'] = comment;
      if (newRating != null) updates['rating'] = newRating;

      if (updates.isNotEmpty) {
        await _feedback.doc(feedbackId).set(updates, SetOptions(merge: true));
      }

      // If rating changed adjust ratingSum on event (keep count same)
      if (newRating != null) {
        final evRef = _events.doc(eventId);
        final evDoc = await evRef.get();
        if (!evDoc.exists) throw "Event not found";

        final evData = Map<String, dynamic>.from(
          evDoc.data() as Map<String, dynamic>? ?? {},
        );
        final ratingSum = (evData['ratingSum'] ?? 0).toDouble();

        await evRef.set({
          'ratingSum': ratingSum - oldRating + newRating,
        }, SetOptions(merge: true));
      }
    } catch (e) {
      throw "Failed to update feedback: $e";
    }
  }

  // -------------- DELETE FEEDBACK --------------
  Future<void> deleteFeedback(String feedbackId) async {
    try {
      final user = _auth.currentUser;
      if (user == null) throw "Not authenticated";

      final feedbackDoc = await _feedback.doc(feedbackId).get();
      if (!feedbackDoc.exists) throw "Feedback not found";

      final fbData = feedbackDoc.data() as Map<String, dynamic>;
      if (fbData['userId'] != user.uid) {
        throw "You can only delete your feedback";
      }

      final eventId = fbData['eventId'] as String;
      final oldRating = (fbData['rating'] ?? 0).toDouble();

      // Delete feedback doc
      await _feedback.doc(feedbackId).delete();

      // Adjust event aggregated rating fields (merge)
      final evRef = _events.doc(eventId);
      final evDoc = await evRef.get();
      if (!evDoc.exists) return;

      final evData = Map<String, dynamic>.from(
        evDoc.data() as Map<String, dynamic>? ?? {},
      );
      final ratingCount = (evData['ratingCount'] ?? 0) as num;
      final ratingSum = (evData['ratingSum'] ?? 0) as num;

      await evRef.set({
        'ratingCount': ratingCount > 0 ? ratingCount - 1 : 0,
        'ratingSum': ratingSum - oldRating,
      }, SetOptions(merge: true));
    } catch (e) {
      throw "Failed to delete feedback: $e";
    }
  }
}
