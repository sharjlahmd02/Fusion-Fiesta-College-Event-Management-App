import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ProfileService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final SupabaseClient _supabase = Supabase.instance.client;

  CollectionReference get _users => _db.collection('users');
  CollectionReference get _events => _db.collection('events');
  CollectionReference get _certs => _db.collection('certificates');
  CollectionReference get _regs => _db.collection('registrations');

  // -------------- UPDATE PROFILE --------------
  Future<void> updateProfile({
    required String fullName,
    required String department,
    Uint8List? profileImgBytes,
    String? imgName,
  }) async {
    try {
      final user = _auth.currentUser;
      if (user == null) throw "Not authenticated";

      String? photoUrl;

      // Upload profile picture if provided
      if (profileImgBytes != null && imgName != null) {
        await _supabase.storage
            .from('profile_pictures')
            .uploadBinary('images/${user.uid}-$imgName', profileImgBytes);

        photoUrl = _supabase.storage
            .from('profile_pictures')
            .getPublicUrl('images/${user.uid}-$imgName');
      }

      final updateData = {
        'fullName': fullName,
        'department': department,
        'updatedAt': FieldValue.serverTimestamp(),
      };

      if (photoUrl != null) updateData['photoUrl'] = photoUrl;

      await _users.doc(user.uid).update(updateData);
    } catch (e) {
      throw "Failed to update profile: $e";
    }
  }

  // -------------- GET PROFILE --------------
  Future<Map<String, dynamic>?> getProfile([String? userId]) async {
    try {
      final uid = userId ?? _auth.currentUser?.uid;
      if (uid == null) throw "Not authenticated";

      final doc = await _users.doc(uid).get();
      if (!doc.exists) return null;
      return Map<String, dynamic>.from(doc.data() as Map);
    } catch (e) {
      throw "Failed to fetch profile: $e";
    }
  }

  // -------------- GET STUDENT DASHBOARD DATA --------------
  Future<Map<String, dynamic>> getStudentDashboard() async {
    try {
      final user = _auth.currentUser;
      if (user == null) throw "Not authenticated";

      final regsSnap = await _regs.where('userId', isEqualTo: user.uid).get();
      final certsSnap = await _certs.where('studentId', isEqualTo: user.uid).get();

      return {
        'registeredEvents': regsSnap.docs.length,
        'certificates': certsSnap.docs.length,
      };
    } catch (e) {
      throw "Failed to fetch student dashboard: $e";
    }
  }

  // -------------- GET ORGANIZER DASHBOARD DATA --------------
  Future<Map<String, dynamic>> getOrganizerDashboard() async {
    try {
      final user = _auth.currentUser;
      if (user == null) throw "Not authenticated";

      final eventsSnap = await _events.where('createdBy', isEqualTo: user.uid).get();

      return {
        'createdEvents': eventsSnap.docs.length,
      };
    } catch (e) {
      throw "Failed to fetch organizer dashboard: $e";
    }
  }

  // -------------- ADMIN: UPDATE USER ROLE --------------
  Future<void> updateUserRole({
    required String userId,
    required String newRole,
  }) async {
    try {
      final current = _auth.currentUser;
      if (current == null) throw "Not authenticated";

      // Check if current user is Admin
      final adminDoc = await _users.doc(current.uid).get();
      final role = (adminDoc.data() as Map<String, dynamic>?)?['role'];
      if (role != 'Admin') throw "Permission denied";

      await _users.doc(userId).update({'role': newRole});
    } catch (e) {
      throw "Failed to update role: $e";
    }
  }

  // -------------- ADMIN: LIST ALL USERS --------------
  Future<List<Map<String, dynamic>>> listAllUsers() async {
    try {
      final snap = await _users.get();
      return snap.docs.map((d) => Map<String, dynamic>.from(d.data() as Map)).toList();
    } catch (e) {
      throw "Failed to fetch users: $e";
    }
  }
}
