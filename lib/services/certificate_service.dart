import 'dart:typed_data';
import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';
import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';

class CertificateService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final SupabaseClient _supabase = Supabase.instance.client;

  CollectionReference get _certs => _db.collection('certificates');

  // 🔹 Helper: generate token (hash for QR verification)
  String _generateCertificateToken(String certificateId) {
    const secret = "fusion_fiesta_cert_secret";
    final bytes = utf8.encode("$certificateId|$secret");
    return sha256.convert(bytes).toString();
  }

  // 🔹 Upload certificate (PDF) for a student
  Future<void> uploadCertificate({
    required String eventId,
    required String studentId,
    required Uint8List pdfBytes,
    required String fileName,
    required String eventTitle,
  }) async {
    try {
      var uuid = Uuid();
      String certificateId = uuid.v1();

      final token = _generateCertificateToken(certificateId);

      // Upload to Supabase
      await _supabase.storage
          .from('certificates')
          .uploadBinary('pdfs/$certificateId-$fileName', pdfBytes);

      // Get public URL
      String certUrl = _supabase.storage
          .from('certificates')
          .getPublicUrl('pdfs/$certificateId-$fileName');

      final certData = {
        'id': certificateId,
        'eventId': eventId,
        "eventTitle": eventTitle,
        'studentId': studentId,
        'certificateUrl': certUrl,
        'issuedBy': _auth.currentUser?.uid,
        'issuedAt': FieldValue.serverTimestamp(),
        'token': token,
      };

      // Store in top-level "certificates"
      await _certs.doc(certificateId).set(certData);

      // Store in user's subcollection
      await _db
          .collection('users')
          .doc(studentId)
          .collection('certificates')
          .doc(certificateId)
          .set(certData);

      print(" Certificate uploaded successfully");
    } catch (e) {
      throw "Failed to upload certificate: $e";
    }
  }

  // 🔹 Get certificates for a user
  Future<List<Map<String, dynamic>>> getUserCertificates(
    String studentId,
  ) async {
    try {
      final snapshot =
          await _db
              .collection('users')
              .doc(studentId)
              .collection('certificates')
              .orderBy('issuedAt', descending: true)
              .get();

      return snapshot.docs
          .map((doc) => doc.data() as Map<String, dynamic>)
          .toList();
    } catch (e) {
      throw "Failed to fetch user certificates: $e";
    }
  }

  // 🔹 Delete certificate (Firestore + Supabase)
  Future<void> deleteCertificate(String studentId, String certificateId) async {
    try {
      // Delete from Firestore
      await _certs.doc(certificateId).delete();
      await _db
          .collection('users')
          .doc(studentId)
          .collection('certificates')
          .doc(certificateId)
          .delete();

      // Remove from Supabase storage
      final files = await _supabase.storage
          .from('certificates')
          .list(path: 'pdfs');
      for (var file in files) {
        if (file.name.startsWith(certificateId)) {
          await _supabase.storage.from('certificates').remove([
            'pdfs/${file.name}',
          ]);
        }
      }

      print("🗑️ Certificate deleted successfully");
    } catch (e) {
      throw "Failed to delete certificate: $e";
    }
  }

  // 🔹 Stream all certified users (with student + event info)
  Stream<List<Map<String, dynamic>>> certifiedUsersStream() {
    return _db.collection('certificates').snapshots().asyncMap((snap) async {
      final futures =
          snap.docs.map((doc) async {
            final data = doc.data();
            final userDoc =
                await _db.collection('users').doc(data['studentId']).get();
            final eventDoc =
                await _db.collection('events').doc(data['eventId']).get();

            return {
              'id': doc.id,
              'certificateUrl': data['certificateUrl'],
              'issuedAt': data['issuedAt'],
              'issuedBy': data['issuedBy'],
              'studentId': data['studentId'],
              'eventId': data['eventId'],
              'studentName': userDoc.data()?['fullName'] ?? 'Unknown',
              'studentEmail': userDoc.data()?['email'] ?? '',
              'eventTitle': eventDoc.data()?['title'] ?? 'Unknown Event',
            };
          }).toList();

      return await Future.wait(futures);
    });
  }

  // 🔹 Delete a user certificate (from user subcollection + top-level + Supabase storage)
  Future<void> removeUserCertificate({
    required String studentId,
    required String certificateId,
  }) async {
    try {
      // 1. Delete from user's subcollection
      await _db
          .collection('users')
          .doc(studentId)
          .collection('certificates')
          .doc(certificateId)
          .delete();

      // 2. Delete from top-level certificates
      await _certs.doc(certificateId).delete();

      // 3. Delete from Supabase storage
      final files = await _supabase.storage
          .from('certificates')
          .list(path: 'pdfs');
      for (var file in files) {
        if (file.name.startsWith(certificateId)) {
          await _supabase.storage.from('certificates').remove([
            'pdfs/${file.name}',
          ]);
        }
      }

      print(" Certificate $certificateId removed successfully for $studentId");
    } catch (e) {
      throw "Failed to remove certificate: $e";
    }
  }

  // Stream user certificates
  Stream<List<Map<String, dynamic>>> streamUserCertificates(String studentId) {
    return _db
        .collection('users')
        .doc(studentId)
        .collection('certificates')
        .orderBy('issuedAt', descending: true)
        .snapshots()
        .map(
          (snapshot) =>
              snapshot.docs
                  .map((doc) => doc.data() as Map<String, dynamic>)
                  .toList(),
        );
  }

  // 🔹 IMPROVED: Download certificate with better file handling and permissions
  Future<void> downloadCertificate({
    required BuildContext context,
    required String url,
    required String fileName,
    required String eventTitle,
    Function(int received, int total)? onProgress,
  }) async {
    try {
      final dio = Dio();

      // Request storage permission
      final status = await Permission.storage.request();
      if (!status.isGranted) {
        throw "Storage permission denied. Please allow storage access to download certificates.";
      }

      // Get the best available directory for saving
      Directory dir;
      if (Platform.isAndroid) {
        // Try to get downloads directory first
        dir = await getDownloadsDirectory() ?? await getApplicationDocumentsDirectory();
      } else {
        // For iOS, use documents directory
        dir = await getApplicationDocumentsDirectory();
      }

      // Create safe file name
      final safeFileName = _createSafeFileName("${eventTitle}_Certificate_${DateTime.now().millisecondsSinceEpoch}");
      final filePath = "${dir.path}/$safeFileName.pdf";

      // Show progress dialog if callback provided
      if (onProgress != null) {
        await dio.download(
          url,
          filePath,
          onReceiveProgress: onProgress,
        );
      } else {
        await dio.download(url, filePath);
      }

      // Show success message
      if (context.mounted) {
        _showDownloadSuccess(context, filePath, eventTitle);
      }

    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Download failed: ${e.toString()}"),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
      rethrow;
    }
  }

  // 🔹 NEW: Download with progress dialog
  Future<void> downloadCertificateWithProgress({
    required BuildContext context,
    required String url,
    required String fileName,
    required String eventTitle,
  }) async {
    int? totalBytes;
    int receivedBytes = 0;

    _showLoader(context, message: "Preparing download...");

    try {
      await downloadCertificate(
        context: context,
        url: url,
        fileName: fileName,
        eventTitle: eventTitle,
        onProgress: (received, total) {
          receivedBytes = received;
          totalBytes = total;
          
          // Update loader with progress
          if (total != -1) {
            double progress = (received / total) * 100;
            if (context.mounted) {
              _updateLoader(context, 
                message: "Downloading... ${progress.toStringAsFixed(0)}%",
                progress: progress / 100
              );
            }
          }
        },
      );

      _hideLoader(context);

    } catch (e) {
      _hideLoader(context);
      rethrow;
    }
  }

  // 🔹 NEW: Create safe file name
  String _createSafeFileName(String name) {
    return name
        .replaceAll(RegExp(r'[^a-zA-Z0-9_\-\s]'), '_')
        .replaceAll(RegExp(r'_+'), '_')
        .replaceAll(RegExp(r'\s+'), '_')
        .trim();
  }

  // 🔹 NEW: Show download success dialog
  void _showDownloadSuccess(BuildContext context, String filePath, String eventTitle) {
    final fileName = filePath.split('/').last;
    
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Icon(Icons.check_circle_rounded, color: Colors.green),
            SizedBox(width: 8),
            Text("Download Complete"),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "Certificate for '$eventTitle' has been downloaded successfully!",
              style: TextStyle(color: Colors.grey.shade700),
            ),
            SizedBox(height: 12),
            Container(
              padding: EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Icon(Icons.insert_drive_file_rounded, size: 16, color: Colors.grey.shade600),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      fileName,
                      style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text("OK", style: TextStyle(color: Color(0xFF6A1B9A))),
          ),
        ],
      ),
    );
  }

  // 🔹 NEW: Loader functions
  void _showLoader(BuildContext context, {required String message}) {
    showDialog(
      barrierDismissible: false,
      context: context,
      builder: (BuildContext context) {
        return Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16.0),
          ),
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF6A1B9A)),
                  strokeWidth: 3.0,
                ),
                const SizedBox(width: 16.0),
                Expanded(
                  child: Text(
                    message,
                    style: TextStyle(
                      fontSize: 16.0,
                      color: Colors.grey.shade700,
                      fontWeight: FontWeight.w500,
                    ),
                    softWrap: true,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _updateLoader(BuildContext context, {required String message, double? progress}) {
    Navigator.of(context, rootNavigator: true).pop();
    _showLoader(context, message: message);
    // Note: For a proper progress dialog, you might want to create a custom StatefulDialog
    // This is a simplified version that updates the message
  }

  void _hideLoader(BuildContext context) {
    Navigator.of(context, rootNavigator: true).pop();
  }

  Stream<List<Map<String, dynamic>>> streamMyCertificates(String userId) {
    return _db
        .collection("certificates")
        .where("studentId", isEqualTo: userId) 
        .snapshots()
        .map(
          (snapshot) =>
              snapshot.docs.map((doc) {
                final data = doc.data();
                return {"id": doc.id, ...data};
              }).toList(),
        );
  }
}