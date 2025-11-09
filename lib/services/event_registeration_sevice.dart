import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fusion_fiesta_app/utils/exception_handler.dart';

class EventRegistrationService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  CollectionReference get _registrations => _db.collection('registrations');
  CollectionReference get _events => _db.collection('events');

  /// ---------------- REGISTER FOR EVENT ----------------
  Future<void> registerForEvent(
    String eventId, {
    required String name,
    required String phone,
  }) async {
    final user = _auth.currentUser;
    if (user == null) throw 'Not authenticated';

    try {
      final regDoc = _registrations.doc('${eventId}_${user.uid}');
      final snapshot = await regDoc.get();

      if (snapshot.exists) {
        throw 'Already registered for this event';
      }

      await _db.runTransaction((tx) async {
        final eventDoc = await tx.get(_events.doc(eventId));
        if (!eventDoc.exists) throw 'Event not found';

        final eventData = eventDoc.data() as Map<String, dynamic>;
        final participantLimit = eventData['participantLimit'] ?? 0;
        final registeredCount = eventData['registeredCount'] ?? 0;

        if (participantLimit > 0 && registeredCount >= participantLimit) {
          throw 'Event registration is full';
        }

        // Unique QR value = registrationId
        final qrCodeValue = '${eventId}_${user.uid}';

        // Save registration
        tx.set(regDoc, {
          'eventId': eventId,
          'userId': user.uid,
          'name': name,
          'email': user.email,
          'phone': phone,
          'registeredAt': FieldValue.serverTimestamp(),
          'qrCode': qrCodeValue,
        });

        // Update registered count
        tx.update(eventDoc.reference, {
          'registeredCount': FieldValue.increment(1),
        });
      });
    } on FirebaseException catch (e) {
      throw getMessageFromErrorCode(e.code);
    } catch (e) {
      rethrow;
    }
  }

  /// ---------------- CANCEL REGISTRATION ----------------
  Future<void> cancelRegistration(String eventId) async {
    final user = _auth.currentUser;
    if (user == null) throw 'Not authenticated';

    try {
      final regDoc = _registrations.doc('${eventId}_${user.uid}');
      final snapshot = await regDoc.get();

      if (!snapshot.exists) {
        throw 'You are not registered for this event';
      }

      // Delete the registration
      await regDoc.delete();

      // Decrement registered count directly
      await _events.doc(eventId).update({
        'registeredCount': FieldValue.increment(-1),
      });
    } on FirebaseException catch (e) {
      throw getMessageFromErrorCode(e.code);
    } catch (e) {
      rethrow;
    }
  }

  /// ---------------- GET USER'S REGISTERED EVENTS ----------------
  Stream<List<Map<String, dynamic>>> getMyEvents() {
    final user = _auth.currentUser;
    if (user == null) return const Stream.empty();

    return _registrations
        .where('userId', isEqualTo: user.uid)
        .snapshots()
        .asyncMap((snapshot) async {
          List<Map<String, dynamic>> events = [];

          for (var doc in snapshot.docs) {
            final data = doc.data() as Map<String, dynamic>;
            final eventDoc = await _events.doc(data['eventId']).get();
            if (eventDoc.exists) {
              events.add({
                'registrationId': doc.id,
                ...data,
                'event': {
                  'id': eventDoc.id,
                  ...(eventDoc.data() as Map<String, dynamic>),
                },
              });
            }
          }
          return events;
        });
  }

  /// ---------------- CHECK IF USER IS REGISTERED ----------------
  Future<bool> isUserRegistered(String eventId) async {
    final user = _auth.currentUser;
    if (user == null) return false;

    final regDoc = await _registrations.doc('${eventId}_${user.uid}').get();
    return regDoc.exists;
  }

  /// ---------------- GET ALL PARTICIPANTS FOR MY EVENTS (Organizer) ----------------
  Stream<List<Map<String, dynamic>>> allParticipantsForMyEvents() {
    final user = _auth.currentUser;
    if (user == null) return const Stream.empty();

    // Step 1: get events created by this organizer
    return _events
        .where('organizerId', isEqualTo: user.uid)
        .snapshots()
        .asyncMap((eventSnapshot) async {
          final events = {
            for (var doc in eventSnapshot.docs)
              doc.id: {'id': doc.id, ...(doc.data() as Map<String, dynamic>)},
          };

          if (events.isEmpty) return [];

          final eventIds = events.keys.toList();

          // Step 2: get registrations for these events
          final registrationsSnap =
              await _registrations.where('eventId', whereIn: eventIds).get();

          // Step 3: group by participant
          final Map<String, Map<String, dynamic>> participants = {};

          for (var reg in registrationsSnap.docs) {
            final data = reg.data() as Map<String, dynamic>;
            final event = events[data['eventId']];

            if (event == null) continue;

            if (!participants.containsKey(data['userId'])) {
              participants[data['userId']] = {
                'name': data['name'],
                'phone': data['phone'],
                'email': data['email'],
                'events': [],
              };
            }

            participants[data['userId']]!['events'].add({
              'id': event['id'],
              'title': event['title'],
              'bannerUrl': event['bannerUrl'],
              'venue': event['venue'],
              'startTime': (event['startTime'] as Timestamp).toDate(),
              'endTime': (event['endTime'] as Timestamp).toDate(),
              'category': event['category'],
              'description': event['description'],
              'ticketPrice': event['ticketPrice'],
            });
          }

          return participants.values.toList();
        });
  }
}
