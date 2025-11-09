import 'package:flutter/material.dart';
import 'package:fusion_fiesta_app/services/certificate_service.dart';
import 'package:flutter_cached_pdfview/flutter_cached_pdfview.dart';
import 'package:intl/intl.dart';

class CertifiedUsersPage extends StatelessWidget {
  final CertificateService _cs = CertificateService();
  final dateFormat = DateFormat("dd MMM yyyy, hh:mm a");

  CertifiedUsersPage({super.key});

  void _viewCertificate(BuildContext context, String url) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder:
            (_) => Scaffold(
              appBar: AppBar(title: const Text("Certificate")),
              body: const PDF().cachedFromUrl(
                url,
                placeholder: (progress) => Center(child: Text("$progress %")),
                errorWidget: (error) => Center(child: Text(error.toString())),
              ),
            ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Certified Students"),
        centerTitle: true,
      ),
      body: StreamBuilder<List<Map<String, dynamic>>>(
        stream: _cs.certifiedUsersStream(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(child: Text("No certified students yet"));
          }

          final certs = snapshot.data!;

          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: certs.length,
            itemBuilder: (context, i) {
              final c = certs[i];

              return Card(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                elevation: 4,
                margin: const EdgeInsets.symmetric(vertical: 8),
                child: ExpansionTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  leading: const Icon(Icons.verified, color: Colors.green),
                  title: Text(
                    c['studentName'] ?? "Unknown",
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  subtitle: Text(
                    c['studentEmail'] ?? "",
                    style: TextStyle(color: Colors.grey[600]),
                  ),
                  childrenPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.event, size: 20, color: Colors.purple),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            "Event: ${c['eventTitle'] ?? "Unknown"}",
                            style: const TextStyle(fontSize: 14),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Icon(
                          Icons.schedule,
                          size: 20,
                          color: Colors.orange,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            "Issued: ${c['issuedAt'] != null ? dateFormat.format(c['issuedAt'].toDate()) : "Unknown"}",
                            style: const TextStyle(fontSize: 14),
                          ),
                        ),
                      ],
                    ),
                    const Divider(height: 24),
                    Align(
                      alignment: Alignment.centerRight,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          backgroundColor: Colors.blue,
                          foregroundColor: Colors.white,
                        ),
                        onPressed:
                            () =>
                                _viewCertificate(context, c['certificateUrl']),
                        icon: const Icon(Icons.picture_as_pdf),
                        label: const Text("View Certificate"),
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}
