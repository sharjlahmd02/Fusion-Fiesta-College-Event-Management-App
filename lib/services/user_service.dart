// lib/services/user_service.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb_auth;

class UserService {
  final fb_auth.FirebaseAuth _auth = fb_auth.FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  CollectionReference get _users => _db.collection('users');

  // ----------------- GET USER PROFILE -----------------
  Future<Map<String, dynamic>?> getUserProfile() async {
    final fb_auth.User? user = _auth.currentUser;
    if (user == null) throw "Not authenticated";

    final doc = await _users.doc(user.uid).get();
    return doc.exists ? doc.data() as Map<String, dynamic> : null;
  }

  // ----------------- UPDATE USER PROFILE -----------------
  Future<void> updateUserProfile(Map<String, dynamic> updatedData) async {
    try {
      final fb_auth.User? user = _auth.currentUser;
      if (user == null) throw "Not authenticated";

      // Block restricted fields
      updatedData.remove('email');
      updatedData.remove('password');
      updatedData.remove('uid');

      await _users.doc(user.uid).update(updatedData);
    } catch (e) {
      throw "Failed to update profile: $e";
    }
  }

  // ----------------- UPDATE PASSWORD -----------------
  Future<void> updatePassword({
    required String newPassword,
    required String currentPassword,
  }) async {
    try {
      final fb_auth.User? user = _auth.currentUser;
      if (user == null) throw "Not authenticated";

      final cred = fb_auth.EmailAuthProvider.credential(
        email: user.email!,
        password: currentPassword,
      );
      await user.reauthenticateWithCredential(cred);

      await user.updatePassword(newPassword);
    } on fb_auth.FirebaseAuthException catch (e) {
      throw "Failed to update password: ${e.message}";
    } catch (e) {
      throw "Unexpected error while updating password: $e";
    }
  }

  // ----------------- DEACTIVATE ACCOUNT -----------------
  Future<void> deactivateAccount() async {
    try {
      final fb_auth.User? user = _auth.currentUser;
      if (user == null) throw "Not authenticated";

      await _users.doc(user.uid).update({'active': false});
    } catch (e) {
      throw "Failed to deactivate account: $e";
    }
  }

  // ----------------- DELETE ACCOUNT -----------------
  Future<void> deleteAccount(String currentPassword) async {
    try {
      final fb_auth.User? user = _auth.currentUser;
      if (user == null) throw "Not authenticated";

      final cred = fb_auth.EmailAuthProvider.credential(
        email: user.email!,
        password: currentPassword,
      );
      await user.reauthenticateWithCredential(cred);

      await _users.doc(user.uid).delete();
      await user.delete();
    } on fb_auth.FirebaseAuthException catch (e) {
      throw "Failed to delete account: ${e.message}";
    } catch (e) {
      throw "Unexpected error while deleting account: $e";
    }
  }
}
