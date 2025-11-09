// lib/services/attendance_service.dart
import 'dart:convert';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fusion_fiesta_app/services/event_registeration_sevice.dart';
import 'package:fusion_fiesta_app/utils/exception_handler.dart';
import 'package:uuid/uuid.dart';
import 'package:crypto/crypto.dart';

class AttendanceService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final EventRegistrationService _er = EventRegistrationService();

  CollectionReference get _events => _db.collection('events');

  // ---------------- Helpers ----------------

  String _generateNumericCode({int digits = 6}) {
    final rnd = Random.secure();
    final min = pow(10, digits - 1).toInt();
    final max = pow(10, digits).toInt() - 1;
    return (min + rnd.nextInt(max - min)).toString();
  }

  String _hash(String input) {
    return sha256.convert(utf8.encode(input)).toString();
  }

  /// QR payload helpers: encode a small JSON and base64-url encode it.
  static String encodeQrPayload(String eventId, String sessionId, String code) {
    final json = jsonEncode({'e': eventId, 's': sessionId, 'c': code});
    return base64UrlEncode(utf8.encode(json));
  }

  static Map<String, String> decodeQrPayload(String payload) {
    final decoded = utf8.decode(base64Url.decode(payload));
    final map = jsonDecode(decoded) as Map<String, dynamic>;
    return {
      'eventId': map['e'] as String,
      'sessionId': map['s'] as String,
      'code': map['c'] as String,
    };
  }

  // ---------------- Create check-in session (organizer) ----------------
  Future<Map<String, String>> createCheckInSession(
    String eventId, {
    int validSeconds = 300,
  }) async {
    try {
      final user = _auth.currentUser;
      if (user == null) throw 'Not authenticated';

      final userDoc = await _db.collection('users').doc(user.uid).get();
      final role = userDoc.data()?['role'];
      if (role != 'Organizer' && role != 'Admin') {
        throw 'Permission denied: only organizers can start check-in sessions';
      }

      final sessionId = Uuid().v4();
      final code = _generateNumericCode(digits: 6);
      final codeHash = _hash(code);

      final now = DateTime.now();
      final expiresAt = Timestamp.fromDate(
        now.add(Duration(seconds: validSeconds)),
      );

      final sessionRef = _events
          .doc(eventId)
          .collection('checkin_sessions')
          .doc(sessionId);

      await sessionRef.set({
        'sessionId': sessionId,
        'codeHash': codeHash, // store hashed code
        'createdBy': user.uid,
        'createdAt': Timestamp.fromDate(now),
        'expiresAt': expiresAt,
        'active': true,
      });

      return {'sessionId': sessionId, 'code': code};
    } on FirebaseException catch (e) {
      throw getMessageFromErrorCode(e.code);
    } catch (e) {
      rethrow;
    }
  }

  // ---------------- End / deactivate a session ----------------
  Future<void> endCheckInSession(String eventId, String sessionId) async {
    try {
      final user = _auth.currentUser;
      if (user == null) throw 'Not authenticated';

      final userDoc = await _db.collection('users').doc(user.uid).get();
      final role = userDoc.data()?['role'];
      if (role != 'Organizer' && role != 'Admin') {
        throw 'Permission denied';
      }

      final sessionRef = _events
          .doc(eventId)
          .collection('checkin_sessions')
          .doc(sessionId);
      await sessionRef.update({'active': false});
    } on FirebaseException catch (e) {
      throw getMessageFromErrorCode(e.code);
    } catch (e) {
      rethrow;
    }
  }

  // ---------------- Mark attendance via QR (student scanning organizer's QR) ----------------
  Future<void> markAttendanceByQr({
    required String eventId,
    required String sessionId,
    required String code,
    bool requireRegistration = true,
  }) async {
    try {
      final user = _auth.currentUser;
      if (user == null) throw 'Not authenticated';

      final eventRef = _events.doc(eventId);
      final sessionRef = eventRef.collection('checkin_sessions').doc(sessionId);
      final attendanceRef = eventRef.collection('attendance').doc(user.uid);

      await _db.runTransaction((tx) async {
        final sessionSnap = await tx.get(sessionRef);
        if (!sessionSnap.exists) throw 'Invalid check-in session';

        final sessionData = sessionSnap.data() as Map<String, dynamic>;
        final active = sessionData['active'] as bool? ?? false;
        if (!active) throw 'Check-in session not active';

        final expiresAt = sessionData['expiresAt'] as Timestamp?;
        if (expiresAt != null && expiresAt.toDate().isBefore(DateTime.now())) {
          throw 'Check-in session expired';
        }

        final storedHash = sessionData['codeHash'] as String? ?? '';
        final incomingHash = _hash(code);
        if (storedHash != incomingHash) throw 'Invalid check-in code';

        if (requireRegistration) {
          final regDoc = await tx.get(
            _db.collection('registrations').doc('${eventId}_${user.uid}'),
          );
          if (!regDoc.exists) {
            throw 'Not registered for this event';
          }
        }

        final attendanceSnap = await tx.get(attendanceRef);
        if (attendanceSnap.exists) throw 'Already checked in';

        tx.set(attendanceRef, {
          'userId': user.uid,
          'checkInAt': FieldValue.serverTimestamp(),
          'method': 'qr',
          'sessionId': sessionId,
          'markedBy': user.uid,
        });

        _er.cancelRegistration(eventId);

        tx.update(eventRef, {'attendanceCount': FieldValue.increment(1)});
      });
    } on FirebaseException catch (e) {
      throw getMessageFromErrorCode(e.code);
    } catch (e) {
      rethrow;
    }
  }

  // ---------------- NEW: Mark attendance by scanning student's registration QR (organizer scans student) ----------------
  /// qrCode: this expects the registration's qrCode value (for now your app stores `${eventId}_${userId}`).
  Future<void> markAttendanceByRegistrationQr({required String qrCode}) async {
    try {
      final user = _auth.currentUser;
      if (user == null) throw 'Not authenticated';

      // role check (organizer/admin)
      final userDoc = await _db.collection('users').doc(user.uid).get();
      final role = userDoc.data()?['role'];
      if (role != 'Organizer' && role != 'Admin') {
        throw 'Permission denied: only organizers can mark attendance for others';
      }

      // parse qrCode. supports either base64(json) or "eventId_userId" fallback
      final parsed = _parseRegistrationQr(qrCode);
      final eventId = parsed['eventId']!;
      final attendeeUid = parsed['userId']!;

      final eventRef = _events.doc(eventId);
      final attendanceRef = eventRef.collection('attendance').doc(attendeeUid);

      await _db.runTransaction((tx) async {
        // optional: ensure registration exists
        final regDoc = await tx.get(
          _db.collection('registrations').doc('${eventId}_$attendeeUid'),
        );
        if (!regDoc.exists) throw 'Registration not found for this QR';

        final attendanceSnap = await tx.get(attendanceRef);
        if (attendanceSnap.exists) throw 'User already checked in';

        tx.set(attendanceRef, {
          'userId': attendeeUid,
          'checkInAt': FieldValue.serverTimestamp(),
          'method': 'qr_scanned_by_organizer',
          'sessionId': null,
          'markedBy': user.uid,
        });

        tx.update(eventRef, {'attendanceCount': FieldValue.increment(1)});
      });
    } on FirebaseException catch (e) {
      throw getMessageFromErrorCode(e.code);
    } catch (e) {
      rethrow;
    }
  }

  // --------------- helper to parse registration qr ---------------
  /// Supports two forms:
  /// 1) base64Url(JSON) e.g. base64UrlEncode(jsonEncode({'e':eventId,'u':userId}))
  /// 2) legacy "eventId_userId" (fall back — splits at last '_' to avoid trimming eventId underscores)
  Map<String, String> _parseRegistrationQr(String qr) {
    // try base64 json decode
    try {
      final decoded = utf8.decode(base64Url.decode(qr));
      final map = jsonDecode(decoded) as Map<String, dynamic>;
      final e = map['e'] ?? map['eventId'];
      final u = map['u'] ?? map['userId'] ?? map['uid'];
      if (e != null && u != null) {
        return {'eventId': e as String, 'userId': u as String};
      }
    } catch (_) {
      // ignore and fallback
    }

    // fallback: split at last underscore
    final idx = qr.lastIndexOf('_');
    if (idx <= 0) throw 'Invalid registration QR format';
    final eventId = qr.substring(0, idx);
    final userId = qr.substring(idx + 1);
    return {'eventId': eventId, 'userId': userId};
  }

  // ---------------- Manual check-in (organizer/admin) ----------------
  Future<void> markAttendanceManual({
    required String eventId,
    required String userIdToMark,
  }) async {
    try {
      final user = _auth.currentUser;
      if (user == null) throw 'Not authenticated';

      final userDoc = await _db.collection('users').doc(user.uid).get();
      final role = userDoc.data()?['role'];
      if (role != 'Organizer' && role != 'Admin') {
        throw 'Permission denied';
      }

      final eventRef = _events.doc(eventId);
      final attendanceRef = eventRef.collection('attendance').doc(userIdToMark);

      await _db.runTransaction((tx) async {
        final attendanceSnap = await tx.get(attendanceRef);
        if (attendanceSnap.exists) throw 'User already checked in';

        tx.set(attendanceRef, {
          'userId': userIdToMark,
          'checkInAt': FieldValue.serverTimestamp(),
          'method': 'manual',
          'sessionId': null,
          'markedBy': user.uid,
        });

        tx.update(eventRef, {'attendanceCount': FieldValue.increment(1)});
      });
    } on FirebaseException catch (e) {
      throw getMessageFromErrorCode(e.code);
    } catch (e) {
      rethrow;
    }
  }

  // ---------------- Get attendance list (stream) ----------------
  Stream<List<Map<String, dynamic>>> attendanceStream(String eventId) {
    final attendanceCol = _events.doc(eventId).collection('attendance');
    return attendanceCol.snapshots().asyncMap((snap) async {
      final docs = snap.docs;
      final futures =
          docs.map((d) async {
            final data = d.data() as Map<String, dynamic>;
            final userId = data['userId'] as String?;
            Map<String, dynamic>? userData;
            if (userId != null) {
              final userDoc = await _db.collection('users').doc(userId).get();
              userData = userDoc.data();
            }
            return {
              'id': userId,
              'checkInAt': data['checkInAt'],
              'method': data['method'],
              'markedBy': data['markedBy'],
              'fullName': userData?['fullName'],
              'email': userData?['email'],
            };
          }).toList();

      return await Future.wait(futures);
    });
  }

  // ---------------- Check if a user is already checked in ----------------
  Future<bool> isUserCheckedIn(String eventId, {String? userId}) async {
    try {
      final current = _auth.currentUser;
      if (current == null) return false;
      final uid = userId ?? current.uid;
      final doc =
          await _db
              .collection('events')
              .doc(eventId)
              .collection('attendance')
              .doc(uid)
              .get();
      return doc.exists;
    } catch (e) {
      return false;
    }
  }
}
