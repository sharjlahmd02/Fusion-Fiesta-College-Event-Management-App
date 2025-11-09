// lib/services/generate_certificate_service.dart
import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:pdf/pdf.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'dart:ui' as ui;

class GenerateCertificateService {
  final _supabase = Supabase.instance.client;
  final _firestore = FirebaseFirestore.instance;

  Future<String> generateAndUploadCertificate({
    required String eventId,
    required String eventTitle,
    required String participantName,
    required String participantId,
  }) async {
    final certId = const Uuid().v4();
    final fileName = "$certId.pdf";

    // 🔹 1. Generate PDF
    final Uint8List pdfBytes = await _createCertificatePdf(
      participantName,
      eventId,
      eventTitle,
      certId,
    );

    // 🔹 2. Upload to Supabase
    await _supabase.storage
        .from("certificates")
        .uploadBinary(
          fileName,
          pdfBytes,
          fileOptions: const FileOptions(contentType: "application/pdf"),
        );

    final certUrl = _supabase.storage
        .from("certificates")
        .getPublicUrl(fileName);

    // 🔹 3. Save metadata in Firestore
    await _firestore.collection("certificates").doc(certId).set({
      "certificateId": certId,
      "studentName": participantName,
      "studentId": participantId,
      "eventId": eventId,
      "eventTitle": eventTitle,
      "certificateUrl": certUrl,
      "issuedAt": FieldValue.serverTimestamp(),
    });

    return certUrl;
  }

  // 🔹 Generate certificate PDF with QR code
  Future<Uint8List> _createCertificatePdf(
    String participantName,
    String eventId,
    String eventTitle,
    String certId,
  ) async {
    final pdf = pw.Document();

    // QR Code for verification
    final qrValidationUrl =
        "https://sharjlahmd02.github.io/Certificate-Confirmation/";
    final qrPainter = QrPainter(
      data: qrValidationUrl,
      version: QrVersions.auto,
      gapless: true,
    );
    final uiImage = await qrPainter.toImage(200);
    final byteData = await uiImage.toByteData(format: ui.ImageByteFormat.png);
    final qrBytes = byteData!.buffer.asUint8List();

    // Load certified badge
    final certifiedImage = await rootBundle.load("assets/images/badge.png");
    final certifiedBytes = certifiedImage.buffer.asUint8List();

    // Current date
    final issuedDate =
        DateTime.now().toLocal().toString().split(" ")[0]; // yyyy-MM-dd

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        build: (pw.Context context) {
          return pw.Container(
            padding: const pw.EdgeInsets.all(40),
            decoration: pw.BoxDecoration(
              border: pw.Border.all(color: PdfColors.grey600, width: 2),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.center,
              children: [
                // Top Banner
                pw.Container(
                  width: double.infinity,
                  color: PdfColors.blue900,
                  padding: const pw.EdgeInsets.all(14),
                  child: pw.Text(
                    "CERTIFICATE OF PARTICIPATION",
                    style: pw.TextStyle(
                      color: PdfColors.white,
                      fontSize: 24,
                      fontWeight: pw.FontWeight.bold,
                    ),
                    textAlign: pw.TextAlign.center,
                  ),
                ),
                pw.SizedBox(height: 30),

                pw.Text(
                  "This certificate is proudly presented to",
                  style: pw.TextStyle(fontSize: 14, color: PdfColors.grey700),
                ),
                pw.SizedBox(height: 10),

                // Participant Name
                pw.Text(
                  participantName,
                  style: pw.TextStyle(
                    fontSize: 28,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.black,
                  ),
                  textAlign: pw.TextAlign.center,
                ),
                pw.SizedBox(height: 10),

                pw.Text(
                  "for successfully participating in",
                  style: pw.TextStyle(fontSize: 14, color: PdfColors.grey700),
                ),
                pw.SizedBox(height: 10),

                // Event Title
                pw.Text(
                  eventTitle,
                  style: pw.TextStyle(
                    fontSize: 20,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.deepPurple,
                  ),
                  textAlign: pw.TextAlign.center,
                ),
                pw.SizedBox(height: 25),

                // Certified Badge
                pw.Image(
                  pw.MemoryImage(certifiedBytes),
                  width: 120,
                  height: 120,
                ),
                pw.SizedBox(height: 20),

                // Date + QR row
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          "Issued Date:",
                          style: pw.TextStyle(
                            fontSize: 12,
                            color: PdfColors.grey700,
                          ),
                        ),
                        pw.Text(
                          issuedDate,
                          style: pw.TextStyle(
                            fontSize: 14,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    pw.Column(
                      children: [
                        pw.Image(
                          pw.MemoryImage(qrBytes),
                          width: 80,
                          height: 80,
                        ),
                        pw.Text(
                          "Verified by Fusion Fiesta",
                          style: pw.TextStyle(
                            fontSize: 10,
                            color: PdfColors.grey700,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );

    return pdf.save();
  }
}
