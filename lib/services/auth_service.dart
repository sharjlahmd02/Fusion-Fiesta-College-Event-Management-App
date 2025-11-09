import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fusion_fiesta_app/utils/exception_handler.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  get currentUser => null;
  // Register
  Future<void> createAccount({
    required String fullName,
    required String email,
    required String password,
    required String confirmPassword,
    required String role,
    String? department,
    String? studentId,
    String? yearOrSemester,
    String? designation,
  }) async {
    try {
      if (password != confirmPassword) {
        throw Exception('Passwords do not match');
      }

      // Create user account
      UserCredential userCredential = await _auth
          .createUserWithEmailAndPassword(email: email, password: password);

      // Send email verification
      await userCredential.user!.sendEmailVerification();

      String userId = userCredential.user!.uid;

      Map<String, dynamic> userData = {
        'id': userId,
        'fullName': fullName,
        'email': email,
        'role': role,
        'emailVerified': false, // Track verification status in database
        'createdAt': FieldValue.serverTimestamp(),
      };

      if (role == 'Student') {
        userData.addAll({
          'department': department,
          'studentId': studentId,
          'yearOrSemester': yearOrSemester,
        });
      } else if (role == 'Organizer') {
        userData.addAll({'designation': designation});
      }

      await _db.collection('users').doc(userId).set(userData);
    } on FirebaseException catch (e) {
      throw getMessageFromErrorCode(e.code);
    } catch (e) {
      rethrow;
    }
  }

  // Login
  Future<void> login(String email, String pw) async {
    try {
      UserCredential userCredential = await _auth.signInWithEmailAndPassword(
        email: email,
        password: pw,
      );

      // Check if email is verified
      if (!userCredential.user!.emailVerified) {
        // Sign out the user immediately if email is not verified
        await _auth.signOut();
        throw Exception(
          'Please verify your email before logging in. Check your inbox for the verification link.',
        );
      }

      // Update email verification status in database
      await _db.collection('users').doc(userCredential.user!.uid).update({
        'emailVerified': true,
      });

      print("Login success");
    } on FirebaseException catch (e) {
      throw getMessageFromErrorCode(e.code);
    }
  }

  // Resend verification email
  Future<void> resendVerificationEmail() async {
    try {
      User? user = _auth.currentUser;
      if (user != null) {
        await user.sendEmailVerification();
      } else {
        throw Exception('No user is currently signed in');
      }
    } on FirebaseException catch (e) {
      throw getMessageFromErrorCode(e.code);
    }
  }

  // Check email verification status
  Future<bool> isEmailVerified() async {
    // Reload user to get latest email verification status
    await _auth.currentUser?.reload();
    return _auth.currentUser?.emailVerified ?? false;
  }
  //log out

  Future<void> logout() async {
    try {
      await _auth.signOut();
    } on FirebaseException catch (e) {
      throw getMessageFromErrorCode(e.code);
    }
  }

  //forget pass

  Future<void> forgetPass(String email) async {
    try {
      // Check if email exists in Firestore users collection
      final query =
          await _db.collection('users').where('email', isEqualTo: email).get();

      if (query.docs.isEmpty) {
        throw "No account found with this email.";
      }

      // If exists, send reset email
      await _auth.sendPasswordResetEmail(email: email);
    } on FirebaseAuthException catch (e) {
      if (e.code == 'invalid-email') {
        throw "Invalid email format.";
      } else {
        throw getMessageFromErrorCode(e.code);
      }
    } catch (_) {
      throw "Something went wrong, try again.";
    }
  }

  //user details

  Future<Map<String, dynamic>?> getUserDetails() async {
    try {
      var userDoc =
          await _db.collection('users').doc(_auth.currentUser!.uid).get();
      return userDoc.data();
    } on FirebaseException catch (e) {
      throw e.message ?? "Something went wrong";
    }
  }

  Future<String?> getUserRole() async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) return null; // user not logged in

      final userDoc = await _db.collection('users').doc(userId).get();

      if (!userDoc.exists) return null;

      return userDoc.data()?['role'] as String?;
    } on FirebaseException catch (e) {
      throw e.message ?? "Error fetching role";
    }
  }
}
