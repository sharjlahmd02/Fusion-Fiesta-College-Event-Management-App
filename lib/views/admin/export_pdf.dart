import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:printing/printing.dart';

Future<void> exportReportsPDF(BuildContext context) async {
  final pdf = pw.Document();

  //  Fetch department-wise data
  final snap = await FirebaseFirestore.instance.collection("events").get();
  final deptCount = <String, int>{};
  for (var doc in snap.docs) {
    final data = doc.data();
    final dept = (data['department'] ?? "Unknown") as String;
    deptCount[dept] = (deptCount[dept] ?? 0) + 1;
  }

  pdf.addPage(
    pw.Page(
      build: (pw.Context context) {
        return pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text("Reports & Analytics",
                style: pw.TextStyle(fontSize: 22, fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 20),
            pw.Text("📊 Department-wise Events"),
            pw.Table.fromTextArray(
              headers: ["Department", "Events"],
              data: deptCount.entries.map((e) => [e.key, e.value.toString()]).toList(),
            ),
          ],
        );
      },
    ),
  );

  //  Show print / save dialog
  await Printing.layoutPdf(
    onLayout: (PdfPageFormat format) async => pdf.save(),
  );
}
