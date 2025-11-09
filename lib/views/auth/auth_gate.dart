import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:fusion_fiesta_app/views/auth/starter.dart';
import 'package:fusion_fiesta_app/views/student/std_dashboard.dart';
import 'package:fusion_fiesta_app/views/organizer/org_dashboard.dart';
import 'package:fusion_fiesta_app/views/admin/admin_dashboard.dart';

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  Future<Widget> _getDashboard(User user) async {
    try {
      final snapshot =
          await FirebaseFirestore.instance
              .collection('users')
              .doc(user.uid)
              .get();

      if (!snapshot.exists) {
        return const StarterView();
      }

      final role = snapshot.data()?['role'] ?? '';

      if (role == "Student") {
        return const StdDashboard();
      } else if (role == "Organizer") {
        return const OrgDashboard();
      } else if (role == "Admin") {
        return AdminDashboardView();
      } else {
        return const StarterView(); // fallback
      }
    } catch (e) {
      return const StarterView();
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (snapshot.hasData && snapshot.data != null) {
          return FutureBuilder<Widget>(
            future: _getDashboard(snapshot.data!),
            builder: (context, futureSnapshot) {
              if (futureSnapshot.connectionState == ConnectionState.waiting) {
                return const Scaffold(
                  body: Center(child: CircularProgressIndicator()),
                );
              }
              if (futureSnapshot.hasData) {
                return futureSnapshot.data!;
              }
              return const StarterView();
            },
          );
        } else {
          return const StarterView();
        }
      },
    );
  }
}
