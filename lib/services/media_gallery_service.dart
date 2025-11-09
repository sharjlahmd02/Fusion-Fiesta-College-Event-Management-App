import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

class MediaGalleryService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final SupabaseClient _supabase = Supabase.instance.client;

  CollectionReference get _media => _db.collection('media');
  CollectionReference get _users => _db.collection('users');

  // -------------- UPLOAD MEDIA --------------
  Future<void> uploadMedia({
    required String eventId,
    required Uint8List fileBytes,
    required String fileName,
    required String type, // image / video
  }) async {
    try {
      final user = _auth.currentUser;
      if (user == null) throw 'Not authenticated';

      final mediaId = const Uuid().v1();

      // Upload to Supabase storage
      await _supabase.storage
          .from('media')
          .uploadBinary('uploads/$mediaId-$fileName', fileBytes);

      // Get public URL
      final mediaUrl = _supabase.storage
          .from('media')
          .getPublicUrl('uploads/$mediaId-$fileName');

      // Save metadata in Firestore
      await _media.doc(mediaId).set({
        'id': mediaId,
        'eventId': eventId,
        'url': mediaUrl,
        'type': type,
        'uploadedBy': user.uid,
        'uploadedAt': FieldValue.serverTimestamp(),
        'flagged': false,
      });
    } catch (e) {
      throw 'Failed to upload media: $e';
    }
  }

  // -------------- FLAG MEDIA (Admin only) --------------
  Future<void> flagMedia(String mediaId, String reason) async {
    try {
      final user = _auth.currentUser;
      if (user == null) throw 'Not authenticated';

      // Fetch role
      final userDoc = await _users.doc(user.uid).get();
      final data = userDoc.data() as Map<String, dynamic>?;
      final role = data?['role'];
      if (role != 'Admin') {
        throw 'Permission denied: Only Admins can flag media';
      }

      final mediaRef = _media.doc(mediaId);
      await mediaRef.update({
        'flagged': true,
        'flagReason': reason,
        'flaggedBy': user.uid,
        'flaggedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw 'Failed to flag media: $e';
    }
  }

  // -------------- DELETE MEDIA (Admin only) --------------
  Future<void> deleteMedia(String mediaId) async {
    try {
      final user = _auth.currentUser;
      if (user == null) throw 'Not authenticated';

      // Fetch role
      final userDoc = await _users.doc(user.uid).get();
      final data = userDoc.data() as Map<String, dynamic>?;
      final role = data?['role'];
      if (role != 'Admin') {
        throw 'Permission denied: Only Admins can delete media';
      }

      final mediaDoc = await _media.doc(mediaId).get();
      if (!mediaDoc.exists) throw 'Media not found';

      final mediaData = mediaDoc.data() as Map<String, dynamic>;
      final url = mediaData['url'] as String?;

      // Delete from Supabase storage (optional)
      if (url != null) {
        final path = Uri.parse(url).pathSegments.last;
        await _supabase.storage.from('media').remove(['uploads/$path']);
      }

      // Delete Firestore doc
      await _media.doc(mediaId).delete();
    } catch (e) {
      throw 'Failed to delete media: $e';
    }
  }

  // -------------- GET MEDIA BY EVENT --------------
  Stream<List<Map<String, dynamic>>> getMediaByEvent(String eventId) {
    return _media.where('eventId', isEqualTo: eventId).snapshots().map((snap) {
      return snap.docs
          .map(
            (doc) =>
                Map<String, dynamic>.from(doc.data() as Map<String, dynamic>),
          )
          .toList();
    });
  }

  // -------------- GET ALL MEDIA --------------
  Stream<List<Map<String, dynamic>>> getAllMedia() {
    return _media.orderBy('uploadedAt', descending: true).snapshots().map((
      snap,
    ) {
      return snap.docs
          .map(
            (doc) =>
                Map<String, dynamic>.from(doc.data() as Map<String, dynamic>),
          )
          .toList();
    });
  }

  // -------------- GET FLAGGED MEDIA (Admin only) --------------
  Stream<List<Map<String, dynamic>>> getFlaggedMedia() {
    return _media.where('flagged', isEqualTo: true).snapshots().map((snap) {
      return snap.docs
          .map(
            (doc) =>
                Map<String, dynamic>.from(doc.data() as Map<String, dynamic>),
          )
          .toList();
    });
  }
}
