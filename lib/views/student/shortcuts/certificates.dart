import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:fusion_fiesta_app/services/certificate_service.dart';
import 'package:flutter_cached_pdfview/flutter_cached_pdfview.dart';
import 'package:intl/intl.dart';

class Certificates extends StatelessWidget {
  Certificates({super.key});

  final CertificateService _cs = CertificateService();
  final dateFormat = DateFormat("dd MMM yyyy");
  final fb.User? currentUser = fb.FirebaseAuth.instance.currentUser;
  final primaryPurple = Color(0xFF6A1B9A);

  void _viewCertificate(BuildContext context, String url, String eventTitle) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => Scaffold(
          appBar: AppBar(
            title: Text("Certificate - $eventTitle"),
            backgroundColor: primaryPurple,
            foregroundColor: Colors.white,
          ),
          body: PDF().cachedFromUrl(
            url,
            placeholder: (progress) => Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(value: progress / 100),
                  SizedBox(height: 16),
                  Text(
                    "Loading Certificate... ${progress?.round()}%",
                    style: TextStyle(color: Colors.grey.shade600),
                  ),
                ],
              ),
            ),
            errorWidget: (error) => Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.error_outline_rounded, size: 64, color: Colors.red),
                  SizedBox(height: 16),
                  Text(
                    "Failed to load certificate",
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                  ),
                  SizedBox(height: 8),
                  Text(
                    error.toString(),
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.grey.shade600),
                  ),
                  SizedBox(height: 20),
                  ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: primaryPurple,
                      foregroundColor: Colors.white,
                    ),
                    child: Text("Go Back"),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _showLoader(BuildContext context, {String message = "Processing..."}) {
    showDialog(
      barrierDismissible: false,
      context: context,
      builder: (_) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(color: primaryPurple),
              SizedBox(height: 16),
              Text(
                message,
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _downloadCertificate(
    BuildContext context,
    String url,
    String fileName,
    String eventTitle,
  ) async {
    try {
      _showLoader(context, message: "Downloading certificate...");

      final dio = Dio();
      final dir = await getApplicationDocumentsDirectory();
      final safeFileName = fileName.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '_');
      final filePath = "${dir.path}/$safeFileName.pdf";

      await dio.download(url, filePath);

      Navigator.pop(context); // Close loader

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Certificate saved to Documents"),
          backgroundColor: Colors.green,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          action: SnackBarAction(
            label: "",
            textColor: Colors.white,
            onPressed: () {
              // You could add functionality to open the file here
            },
          ),
        ),
      );
    } catch (e) {
      Navigator.pop(context); // Close loader
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Download failed: ${e.toString()}"),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
    }
  }

  Future<void> _confirmDelete(
    BuildContext context,
    String certId,
    String studentId,
    String eventTitle,
  ) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Text("Delete Certificate", style: TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "This will permanently delete your certificate for:",
              style: TextStyle(color: Colors.grey.shade700),
            ),
            SizedBox(height: 3),
            Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                eventTitle,
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
              ),
            ),
            SizedBox(height: 6),
            Text(
              "This action cannot be undone.",
              style: TextStyle(color: Colors.red.shade600, fontSize: 12),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text("Keep Certificate", style: TextStyle(color: Colors.grey.shade600)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: Text("Delete Permanently"),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        await _cs.removeUserCertificate(
          studentId: studentId,
          certificateId: certId,
        );

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Certificate deleted successfully"),
            backgroundColor: Colors.green,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Failed to delete certificate: $e"),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
      }
    }
  }

  Widget _buildCertificateCard(BuildContext context, Map<String, dynamic> cert, String studentId) {
    final issuedDate = cert['issuedAt'] != null ? cert['issuedAt'].toDate() : DateTime.now();
    
    return Container(
      margin: EdgeInsets.symmetric(vertical: 8, horizontal: 16),
      child: Material(
        elevation: 4,
        borderRadius: BorderRadius.circular(20),
        shadowColor: primaryPurple.withOpacity(0.2),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Colors.white,
                  Colors.grey.shade50,
                ],
              ),
            ),
            child: Stack(
              children: [
                // Background decorative elements 
                Column(
                  children: [
                    // Certificate Content
                    Padding(
                      padding: const EdgeInsets.all(20),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Certificate Icon
                          Container(
                            padding: EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [
                                  Colors.orange.shade100,
                                  Colors.amber.shade100,
                                ],
                              ),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              Icons.workspace_premium_rounded,
                              color: Colors.orange.shade700,
                              size: 32,
                            ),
                          ),
                          
                          SizedBox(width: 16),
                          
                          // Certificate Details
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Event Title
                                Text(
                                  cert['eventTitle'] ?? 'Certificate',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.black87,
                                  ),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                
                                SizedBox(height: 8),
                                
                                // Issued Date
                                Row(
                                  children: [
                                    Icon(Icons.calendar_today_rounded, size: 16, color: Colors.grey.shade600),
                                    SizedBox(width: 6),
                                    Text(
                                      "Issued on ${dateFormat.format(issuedDate)}",
                                      style: TextStyle(
                                        color: Colors.grey.shade600,
                                        fontSize: 14,
                                      ),
                                    ),
                                  ],
                                ),
                                
                                SizedBox(height: 8),
                                
                                // Status Badge
                                Container(
                                  padding: EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: Colors.green.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(color: Colors.green.withOpacity(0.3)),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.verified_rounded, size: 14, color: Colors.green),
                                      SizedBox(width: 4),
                                      Text(
                                        "Certificate Verified",
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: Colors.green.shade700,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    
                    // Action Buttons
                    Container(
                      height: 1,
                      color: Colors.grey.shade200,
                    ),
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          // View Button
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: () => _viewCertificate(
                                context, 
                                cert['certificateUrl'], 
                                cert['eventTitle'] ?? 'Certificate'
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: primaryPurple.withOpacity(0.1),
                                foregroundColor: primaryPurple,
                                elevation: 0,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                padding: EdgeInsets.symmetric(vertical: 12),
                              ),
                              icon: Icon(Icons.visibility_rounded, size: 20),
                              label: Text("View", style: TextStyle(fontWeight: FontWeight.w500)),
                            ),
                          ),
                          
                          SizedBox(width: 12),
                          
                          // Download Button
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: () => _downloadCertificate(
                                context,
                                cert['certificateUrl'],
                                "Certificate_${cert['eventTitle']}",
                                cert['eventTitle'] ?? 'Certificate',
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.green.withOpacity(0.1),
                                foregroundColor: Colors.green.shade700,
                                elevation: 0,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                padding: EdgeInsets.symmetric(vertical: 12),
                              ),
                              icon: Icon(Icons.download_rounded, size: 20),
                              label: Text("Download", style: TextStyle(fontWeight: FontWeight.w500)),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                
                // Delete Button (Top Right)
                Positioned(
                  top: 12,
                  right: 12,
                  child: GestureDetector(
                    onTap: () => _confirmDelete(
                      context, 
                      cert['id'], 
                      studentId,
                      cert['eventTitle'] ?? 'Certificate'
                    ),
                    child: Container(
                      padding: EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: Colors.red.withOpacity(0.1),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.delete_outline_rounded,
                        color: Colors.red,
                        size: 18,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (currentUser == null) {
      return Scaffold(
        backgroundColor: Colors.grey.shade50,
        appBar: AppBar(
          backgroundColor: primaryPurple,
          foregroundColor: Colors.white,
          title: Text("My Certificates"),
        ),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.error_outline_rounded, size: 64, color: Colors.grey.shade400),
              SizedBox(height: 16),
              Text(
                "Authentication Required",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 8),
              Text(
                "Please log in to view your certificates",
                style: TextStyle(color: Colors.grey.shade600),
              ),
            ],
          ),
        ),
      );
    }

    return FutureBuilder<DocumentSnapshot>(
      future: FirebaseFirestore.instance
          .collection("users")
          .doc(currentUser!.uid)
          .get(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Scaffold(
            backgroundColor: Colors.grey.shade50,
            appBar: AppBar(
              backgroundColor: primaryPurple,
              foregroundColor: Colors.white,
              title: Text("My Certificates"),
            ),
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(color: primaryPurple),
                  SizedBox(height: 16),
                  Text(
                    "Loading your profile...",
                    style: TextStyle(color: Colors.grey.shade600),
                  ),
                ],
              ),
            ),
          );
        }
        
        if (!snapshot.hasData || !snapshot.data!.exists) {
          return Scaffold(
            backgroundColor: Colors.grey.shade50,
            appBar: AppBar(
              backgroundColor: primaryPurple,
              foregroundColor: Colors.white,
              title: Text("My Certificates"),
            ),
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.person_off_rounded, size: 64, color: Colors.grey.shade400),
                  SizedBox(height: 16),
                  Text(
                    "Profile Not Found",
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  SizedBox(height: 8),
                  Text(
                    "Unable to load your user data",
                    style: TextStyle(color: Colors.grey.shade600),
                  ),
                ],
              ),
            ),
          );
        }

        final userData = snapshot.data!.data() as Map<String, dynamic>;
        final studentId = userData['id'];

        return Scaffold(
          backgroundColor: Colors.grey.shade50,
          appBar: AppBar(
            iconTheme: IconThemeData(color: Colors.white),
            backgroundColor: primaryPurple,
            elevation: 0,
            title: Text(
              "My Certificates",
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            centerTitle: true,
          ),
          body: StreamBuilder<List<Map<String, dynamic>>>(
            stream: _cs.streamMyCertificates(studentId),
            builder: (context, certSnapshot) {
              if (certSnapshot.connectionState == ConnectionState.waiting) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      CircularProgressIndicator(color: primaryPurple),
                      SizedBox(height: 16),
                      Text(
                        "Loading your certificates...",
                        style: TextStyle(color: Colors.grey.shade600),
                      ),
                    ],
                  ),
                );
              }

              if (certSnapshot.hasError) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.error_outline_rounded, size: 64, color: Colors.grey.shade400),
                      SizedBox(height: 16),
                      Text(
                        "Unable to load certificates",
                        style: TextStyle(fontSize: 16, color: Colors.grey.shade600),
                      ),
                      SizedBox(height: 8),
                      Text(
                        "Please check your connection",
                        style: TextStyle(color: Colors.grey.shade500),
                      ),
                    ],
                  ),
                );
              }

              if (!certSnapshot.hasData || certSnapshot.data!.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        padding: EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: primaryPurple.withOpacity(0.1),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.workspace_premium_rounded,
                          size: 64,
                          color: primaryPurple,
                        ),
                      ),
                      SizedBox(height: 24),
                      Text(
                        "No Certificates Yet",
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Colors.grey.shade700,
                        ),
                      ),
                      SizedBox(height: 12),
                      Text(
                        "Your certificates will appear here once\n you complete events and they're issued",
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                );
              }

              final certs = certSnapshot.data!;

              return Column(
                children: [
                  // Header with count
                  Container(
                    margin: EdgeInsets.all(16),
                    padding: EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          primaryPurple.withOpacity(0.1),
                          primaryPurple.withOpacity(0.05),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.workspace_premium_rounded, color: primaryPurple, size: 28),
                        SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "Your Achievement Wall",
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.black87,
                                ),
                              ),
                              SizedBox(height: 4),
                              Text(
                                "${certs.length} certificate${certs.length == 1 ? '' : 's'} earned",
                                style: TextStyle(
                                  color: Colors.grey.shade600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  
                  // Certificates List
                  Expanded(
                    child: ListView.builder(
                      physics: BouncingScrollPhysics(),
                      itemCount: certs.length,
                      itemBuilder: (context, index) {
                        return _buildCertificateCard(context, certs[index], studentId);
                      },
                    ),
                  ),
                ],
              );
            },
          ),
        );
      },
    );
  }
}