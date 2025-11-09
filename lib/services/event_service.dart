import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:fusion_fiesta_app/models/event_model.dart';
import 'package:fusion_fiesta_app/utils/exception_handler.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class EventService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final SupabaseClient _supabase = Supabase.instance.client;

  CollectionReference get _events => _db.collection('events');
  CollectionReference get _registrations => _db.collection('registrations');
  CollectionReference get _bookmarks => _db.collection('bookmarks');

  /// Upload event banner to Supabase storage
  Future<String> _uploadBanner(Uint8List bytes, String fileName) async {
    try {
      final path = 'images/$fileName';

      await _supabase.storage
          .from('event')
          .uploadBinary(
            path,
            bytes,
            fileOptions: const FileOptions(upsert: true),
          );

      return _supabase.storage.from('event').getPublicUrl(path);
    } catch (e) {
      throw "Image upload failed: $e";
    }
  }

  /// Create new event
  Future<void> createEvent({
    required Event event,
    Uint8List? bannerBytes,
    String? bannerName,
  }) async {
    try {
      final user = _auth.currentUser;
      if (user == null) throw 'Not authenticated';

      final docRef = _events.doc();
      event.id = docRef.id;
      event.status = 'pending';
      event.createdBy = user.uid;
      event.createdAt = Timestamp.now();

      if (bannerBytes != null && bannerName != null) {
        final uniqueName =
            '${docRef.id}_${DateTime.now().millisecondsSinceEpoch}_$bannerName';
        event.bannerUrl = await _uploadBanner(bannerBytes, uniqueName);
      }

      await docRef.set(event.toMap());
    } on FirebaseException catch (e) {
      throw getMessageFromErrorCode(e.code);
    }
  }

  /// Fetch events with optional filters
  Future<List<Event>> getEvents({
    String? category,
    DateTime? from,
    DateTime? to,
    String? department,
    String sortBy = 'date',
    DocumentSnapshot? startAfterDoc,
    int limit = 20,
  }) async {
    try {
      Query q = _events.where('status', whereIn: ['approved']);

      if (category != null) q = q.where('category', isEqualTo: category);
      if (department != null) q = q.where('department', isEqualTo: department);
      if (from != null) {
        q = q.where(
          'startTime',
          isGreaterThanOrEqualTo: Timestamp.fromDate(from),
        );
      }
      if (to != null) {
        q = q.where('startTime', isLessThanOrEqualTo: Timestamp.fromDate(to));
      }

      if (sortBy == 'popularity') {
        q = q.orderBy('registeredCount', descending: true).orderBy('startTime');
      } else {
        q = q.orderBy('startTime');
      }

      if (startAfterDoc != null) q = q.startAfterDocument(startAfterDoc);
      q = q.limit(limit);

      final snap = await q.get();
      return snap.docs
          .map((d) => Event.fromMap(d.data() as Map<String, dynamic>))
          .toList();
    } on FirebaseException catch (e) {
      throw getMessageFromErrorCode(e.code);
    }
  }

  /// Fetch single event by ID
  Future<Event?> getEventById(String id) async {
    try {
      final doc = await _events.doc(id).get();
      if (!doc.exists) return null;
      return Event.fromMap(doc.data() as Map<String, dynamic>);
    } on FirebaseException catch (e) {
      throw getMessageFromErrorCode(e.code);
    }
  }

  /// Update event details
  Future<void> updateEvent({
    required Event event,
    Uint8List? bannerBytes,
    String? bannerName,
  }) async {
    try {
      final docRef = _events.doc(event.id);
      if (!(await docRef.get()).exists) throw 'Event not found';

      final updateData = event.toMap();

      if (bannerBytes != null && bannerName != null) {
        updateData['bannerUrl'] = await _uploadBanner(
          bannerBytes,
          "${event.id}_$bannerName",
        );
      }

      updateData['status'] = 'pending';
      updateData['lastEditedBy'] = _auth.currentUser?.uid;
      updateData['lastEditedAt'] = FieldValue.serverTimestamp();

      await docRef.update(updateData);
    } on FirebaseException catch (e) {
      throw getMessageFromErrorCode(e.code);
    }
  }

  /// Cancel event
  Future<void> cancelEvent(String eventId, {String? reason}) async {
    try {
      await _events.doc(eventId).update({
        'status': 'cancelled',
        'cancelledBy': _auth.currentUser?.uid,
        'cancelledAt': FieldValue.serverTimestamp(),
        'cancellationReason': reason,
      });
    } on FirebaseException catch (e) {
      throw getMessageFromErrorCode(e.code);
    }
  }

  /// Approve event
  Future<void> approveEvent(String eventId) async {
    try {
      final user = _auth.currentUser;
      if (user == null) throw 'Not authenticated';

      await _events.doc(eventId).update({
        'status': 'approved',
        'approvedBy': user.uid,
        'approvedAt': FieldValue.serverTimestamp(),
      });
    } on FirebaseException catch (e) {
      throw getMessageFromErrorCode(e.code);
    }
  }

  /// Reject event
  Future<void> rejectEvent(String eventId, {String? reason}) async {
    try {
      final user = _auth.currentUser;
      if (user == null) throw 'Not authenticated';

      await _events.doc(eventId).update({
        'status': 'rejected',
        'rejectedBy': user.uid,
        'rejectedAt': FieldValue.serverTimestamp(),
        'rejectionReason': reason,
      });
    } on FirebaseException catch (e) {
      throw getMessageFromErrorCode(e.code);
    }
  }

  /// Stream events (for realtime updates)
Stream<List<Event>> eventsStream({String? category}) {
  Query q = _events.where('status', isEqualTo: 'approved').orderBy('startTime');

  if (category != null) {
    q = q.where('category', isEqualTo: category);
  }

  return q.snapshots().map(
    (snap) => snap.docs
        .map((d) => Event.fromMap(d.data() as Map<String, dynamic>))
        .toList(),
  );
}


  /// Delete event + related registrations + banner
  Future<void> deleteEvent(String eventId) async {
    try {
      final eventDoc = await _events.doc(eventId).get();
      if (!eventDoc.exists) throw "Event not found";

      final eventData = eventDoc.data() as Map<String, dynamic>;
      final bannerUrl = eventData['bannerUrl'];

      // 1. Delete registrations
      final regsSnap =
          await _registrations.where('eventId', isEqualTo: eventId).get();
      for (var doc in regsSnap.docs) {
        await doc.reference.delete();
      }

      // 2. Delete banner from Supabase (if exists)
      if (bannerUrl != null && bannerUrl.toString().isNotEmpty) {
        try {
          final path = Uri.parse(bannerUrl).pathSegments.skip(2).join('/');
          await _supabase.storage.from('event').remove([path]);
        } catch (_) {
          // ignore banner deletion errors
        }
      }

      // 3. Delete event
      await _events.doc(eventId).delete();
    } on FirebaseException catch (e) {
      throw getMessageFromErrorCode(e.code);
    }
  }

  /// Check if current user is registered
  Future<bool> isUserRegistered(String eventId) async {
    final user = _auth.currentUser;
    if (user == null) return false;

    final regDoc = await _registrations.doc('${eventId}_${user.uid}').get();
    return regDoc.exists;
  }

  /// Fetch participants of a specific event
  Future<List<Map<String, dynamic>>> getParticipants(String eventId) async {
    try {
      final snapshot =
          await _registrations.where('eventId', isEqualTo: eventId).get();

      return snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        return {
          'id': doc.id,
          'name': data['name'] ?? '',
          'email': data['email'] ?? '',
          'phone': data['phone'] ?? '',
          'registeredAt': data['registeredAt'],
        };
      }).toList();
    } on FirebaseException catch (e) {
      throw getMessageFromErrorCode(e.code);
    }
  }

  /// Stream participants (realtime) for an event
  Stream<List<Map<String, dynamic>>> participantsStream(String eventId) {
    return _registrations
        .where('eventId', isEqualTo: eventId)
        .snapshots()
        .map(
          (snap) =>
              snap.docs.map((doc) {
                final data = doc.data() as Map<String, dynamic>;
                return {
                  'id': doc.id,
                  'name': data['name'] ?? '',
                  'email': data['email'] ?? '',
                  'phone': data['phone'] ?? '',
                  'registeredAt': data['registeredAt'],
                };
              }).toList(),
        );
  }

  /// Stream all participants across events created by current organizer
  Stream<List<Map<String, dynamic>>> allParticipantsForMyEvents() {
    final user = _auth.currentUser;
    if (user == null) {
      throw 'Not authenticated';
    }

    return _registrations.snapshots().asyncMap((snapshot) async {
      List<Map<String, dynamic>> participants = [];

      for (var doc in snapshot.docs) {
        final data = doc.data() as Map<String, dynamic>;
        final eventId = data['eventId'];

        final eventDoc = await _events.doc(eventId).get();
        if (!eventDoc.exists) continue;

        final eventData = eventDoc.data() as Map<String, dynamic>;
        if (eventData['createdBy'] == user.uid) {
          participants.add({
            'id': doc.id,
            'name': data['name'] ?? '',
            'email': data['email'] ?? '',
            'phone': data['phone'] ?? '',
            'registeredAt': data['registeredAt'],
            'event': {
              'id': eventId,
              'title': eventData['title'],
              'startTime': (eventData['startTime'] as Timestamp).toDate(),
              'venue': eventData['venue'],
            },
          });
        }
      }

      return participants;
    });
  }

  /// Register current user for an event
  Future<void> registerForEvent(String eventId, {bool paid = false}) async {
    final user = _auth.currentUser;
    if (user == null) throw 'Not authenticated';

    final regId = '${eventId}_${user.uid}';
    final regDoc = _registrations.doc(regId);
    final eventDoc = _events.doc(eventId);

    await _db.runTransaction((txn) async {
      final regSnapshot = await txn.get(regDoc);
      if (regSnapshot.exists) {
        throw 'Already registered for this event';
      }

      final eventSnapshot = await txn.get(eventDoc);
      if (!eventSnapshot.exists) throw 'Event not found';

      final eventData = eventSnapshot.data() as Map<String, dynamic>;
      final registeredCount = eventData['registeredCount'] ?? 0;
      final participantLimit = eventData['participantLimit'] ?? 0;
      final ticketPrice = (eventData['ticketPrice'] ?? 0).toDouble();

      if (participantLimit > 0 && registeredCount >= participantLimit) {
        throw 'Slots are full';
      }

      // If event requires payment but user hasn’t paid
      if (ticketPrice > 0 && !paid) {
        throw 'Payment required before registering';
      }

      txn.set(regDoc, {
        'eventId': eventId,
        'userId': user.uid,
        'name': user.displayName ?? '',
        'email': user.email ?? '',
        'registeredAt': FieldValue.serverTimestamp(),
        'paymentStatus': ticketPrice > 0 ? 'paid' : 'free',
      });

      txn.update(eventDoc, {'registeredCount': FieldValue.increment(1)});
    });
  }

  /// Toggle bookmark: add if missing, remove if exists
  Future<void> toggleBookmark(String eventId) async {
    final user = _auth.currentUser;
    if (user == null) throw 'Not authenticated';

    final bookmarkId = '${eventId}_${user.uid}';
    final bookmarkRef = _bookmarks.doc(bookmarkId);
    final snapshot = await bookmarkRef.get();

    if (snapshot.exists) {
      await bookmarkRef.delete();
    } else {
      await bookmarkRef.set({
        'eventId': eventId,
        'userId': user.uid,
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
  }

  /// Stream: whether current user bookmarked an event (use in StreamBuilder)
  Stream<bool> isBookmarked(String eventId) {
    final user = _auth.currentUser;
    if (user == null) return Stream.value(false);

    final bookmarkId = '${eventId}_${user.uid}';
    return _bookmarks.doc(bookmarkId).snapshots().map((snap) => snap.exists);
  }

  /// (Optional) one-time check if bookmarked
  Future<bool> isBookmarkedOnce(String eventId) async {
    final user = _auth.currentUser;
    if (user == null) return false;
    final doc = await _bookmarks.doc('${eventId}_${user.uid}').get();
    return doc.exists;
  }

  /// Stream of bookmarked events for current user
  Stream<List<Event>> bookmarkedEventsStream() {
    final user = _auth.currentUser;
    if (user == null) {
      throw 'Not authenticated';
    }

    return _bookmarks.where('userId', isEqualTo: user.uid).snapshots().asyncMap(
      (snapshot) async {
        List<Event> events = [];

        for (var doc in snapshot.docs) {
          final data = doc.data() as Map<String, dynamic>;
          final eventId = data['eventId'];

          final eventDoc = await _events.doc(eventId).get();
          if (eventDoc.exists) {
            events.add(Event.fromMap(eventDoc.data() as Map<String, dynamic>));
          }
        }

        return events;
      },
    );
  }

  Stream<List<Map<String, dynamic>>> getParticipantsForEvent(String eventId) {
  return FirebaseFirestore.instance
      .collection('registrations')
      .where('eventId', isEqualTo: eventId)
      .snapshots()
      .map((snapshot) =>
          snapshot.docs.map((doc) => doc.data() as Map<String, dynamic>).toList());
}

}


