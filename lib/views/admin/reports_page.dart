import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fusion_fiesta_app/views/admin/export_pdf.dart';
import 'widgets/stat_card.dart';

class ReportsPage extends StatelessWidget {
  const ReportsPage({super.key});

  Stream<Map<String, int>> _departmentWiseEvents() {
    return FirebaseFirestore.instance.collection("events").snapshots().map((
      snap,
    ) {
      final Map<String, int> deptCount = {};
      for (var doc in snap.docs) {
        final data = doc.data();
        final dept = (data['department'] ?? "Unknown") as String;
        deptCount[dept] = (deptCount[dept] ?? 0) + 1;
      }
      return deptCount;
    });
  }

  Stream<int> _monthlyRegistrations() {
    final startOfMonth = DateTime(DateTime.now().year, DateTime.now().month, 1);
    return FirebaseFirestore.instance
        .collection("registrations")
        .where(
          "registeredAt",
          isGreaterThanOrEqualTo: Timestamp.fromDate(startOfMonth),
        )
        .snapshots()
        .map((snap) => snap.docs.length);
  }

  Stream<double> _avgFeedback() {
    return FirebaseFirestore.instance.collection("events").snapshots().map((
      snap,
    ) {
      int ratingSum = 0;
      int ratingCount = 0;
      for (var doc in snap.docs) {
        final data = doc.data();
        ratingSum += (data['ratingSum'] ?? 0) as int;
        ratingCount += (data['ratingCount'] ?? 0) as int;
      }
      if (ratingCount == 0) return 0.0;
      return ratingSum / ratingCount;
    });
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          const Row(
            children: [
              Icon(Icons.bar_chart, color: Color(0xFF6A1B9A)),
              SizedBox(width: 8),
              Text(
                "Reports & Analytics",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
              ),
            ],
          ),
          const SizedBox(height: 12),
          GridView.count(
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 2,
            shrinkWrap: true,
            crossAxisSpacing: 8,
            mainAxisSpacing: 12,
            children: [
              StreamBuilder<int>(
                stream: _monthlyRegistrations(),
                builder: (context, snap) {
                  final val = snap.data ?? 0;
                  return StatCard(
                    title: "This Month Registrations",
                    value: "$val",
                    icon: Icons.how_to_reg,
                  );
                },
              ),
              StreamBuilder<double>(
                stream: _avgFeedback(),
                builder: (context, snap) {
                  final val = (snap.data ?? 0).toStringAsFixed(1);
                  return StatCard(
                    title: "Avg Feedback",
                    value: "$val / 5",
                    icon: Icons.star,
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: 20),
          StreamBuilder<Map<String, int>>(
            stream: _departmentWiseEvents(),
            builder: (context, snap) {
              if (!snap.hasData) {
                return const Center(child: CircularProgressIndicator());
              }

              final deptData = snap.data!;
              if (deptData.isEmpty) {
                return const Text("No department data available");
              }

              final maxVal = deptData.values.fold<int>(
                0,
                (p, n) => n > p ? n : p,
              );

              return Card(
                elevation: 2,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    children: [
                      const Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          "Department-wise Events",
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                      const SizedBox(height: 12),
                      ...deptData.entries.map((e) {
                        final widthFactor = e.value / maxVal;
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Row(
                            children: [
                              SizedBox(width: 70, child: Text(e.key)),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Stack(
                                  children: [
                                    Container(
                                      height: 18,
                                      decoration: BoxDecoration(
                                        color: Colors.grey[200],
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                    ),
                                    FractionallySizedBox(
                                      widthFactor: widthFactor,
                                      child: Container(
                                        height: 18,
                                        decoration: BoxDecoration(
                                          color: const Color(0xFF9C27B0),
                                          borderRadius: BorderRadius.circular(
                                            8,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              SizedBox(width: 40, child: Text("${e.value}")),
                            ],
                          ),
                        );
                      }).toList(),
                    ],
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 12),
        ],
      ),
    );
  }
}
