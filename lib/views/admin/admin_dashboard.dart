import 'package:flutter/material.dart';
import 'package:fusion_fiesta_app/services/auth_service.dart';
import 'package:fusion_fiesta_app/utils/helper.dart';
import 'package:fusion_fiesta_app/views/auth/login.dart';
import 'package:fusion_fiesta_app/views/auth/starter.dart';
import 'overview_page.dart';
import 'events_page.dart';
import 'users_page.dart';
import 'reports_page.dart';
import 'admin_support.dart';
import 'notifications_page.dart';

class AdminDashboardView extends StatefulWidget {
  const AdminDashboardView({super.key});

  @override
  State<AdminDashboardView> createState() => _AdminDashboardState();
}

AuthService _authService = AuthService();

class _AdminDashboardState extends State<AdminDashboardView> {
  int _currentIndex = 0;

  final List<Widget> _pages = [
    OverviewPage(),
    EventsPage(),
    UsersPage(),
    ReportsPage(),
    AdminSupportPage(),
  ];

  final List<String> _titles = [
    "Dashboard",
    "Events",
    "Users",
    "Reports",
    "Queries",
  ];

  AuthService _authService = AuthService();

  // --- Logout ---
  Future<void> _handleLogout(BuildContext context) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            const Text(
              "Confirm Logout",
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
          ],
        ),
        content: const Text("Are you sure you want to log out?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(
              "Cancel",
              style: TextStyle(color: Colors.grey.shade600),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text("Logout"),
          ),
        ],
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),
    );

    if (confirm == true) {
      await _authService.logout();
      if (!context.mounted) return;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (context) => const LoginPage()),
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: const Color(0xFF6A1B9A),
        elevation: 0,
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Image.asset(
                'assets/images/ff-logo.png',
                width: 32,
                height: 32,
              ),
            ),
            const SizedBox(width: 12),
            Text(
              "Fusion Fiesta",
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
                fontSize: 18,
              ),
            ),
          ],
        ),
        actions: [
          // Profile Menu
          Container(
            margin: const EdgeInsets.only(right: 12),
            child: PopupMenuButton<String>(
              icon: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.logout_rounded,
                  color: Colors.white,
                  size: 22,
                ),
              ),
              onSelected: (value) async {
                if (value == 'logout') {
                  await _handleLogout(context);
                }
              },
              itemBuilder: (ctx) => [
                PopupMenuItem(
                  value: 'logout',
                  child: Row(
                    children: [
                      Icon(Icons.logout_rounded, color: Colors.red.shade600, size: 20),
                      const SizedBox(width: 12),
                      const Text("Logout"),
                    ],
                  ),
                ),
              ],
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              elevation: 4,
            ),
          ),
        ],
      ),
      body: _pages[_currentIndex],
      
      // Improved Bottom Navigation Bar
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 10,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: ClipRRect(
          child: BottomNavigationBar(
            currentIndex: _currentIndex,
            selectedItemColor: const Color(0xFF6A1B9A),
            unselectedItemColor: Colors.grey.shade500,
            selectedLabelStyle: const TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 12,
            ),
            unselectedLabelStyle: const TextStyle(
              fontWeight: FontWeight.w500,
              fontSize: 12,
            ),
            type: BottomNavigationBarType.fixed,
            elevation: 0,
            backgroundColor: Colors.white,
            onTap: (index) {
              setState(() {
                _currentIndex = index;
              });
            },
            items: [
              BottomNavigationBarItem(
                icon: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    color: _currentIndex == 0 
                        ? const Color(0xFF6A1B9A).withOpacity(0.1) 
                        : Colors.transparent,
                  ),
                  child: Icon(
                    _currentIndex == 0 ? Icons.dashboard_rounded : Icons.dashboard_outlined,
                    size: 24,
                  ),
                ),
                label: "Overview",
              ),
              BottomNavigationBarItem(
                icon: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    color: _currentIndex == 1 
                        ? const Color(0xFF6A1B9A).withOpacity(0.1) 
                        : Colors.transparent,
                  ),
                  child: Icon(
                    _currentIndex == 1 ? Icons.event_available_rounded : Icons.event_available_outlined,
                    size: 24,
                  ),
                ),
                label: "Events",
              ),
              BottomNavigationBarItem(
                icon: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    color: _currentIndex == 2 
                        ? const Color(0xFF6A1B9A).withOpacity(0.1) 
                        : Colors.transparent,
                  ),
                  child: Icon(
                    _currentIndex == 2 ? Icons.people_rounded : Icons.people_outlined,
                    size: 24,
                  ),
                ),
                label: "Users",
              ),
              BottomNavigationBarItem(
                icon: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    color: _currentIndex == 3 
                        ? const Color(0xFF6A1B9A).withOpacity(0.1) 
                        : Colors.transparent,
                  ),
                  child: Icon(
                    _currentIndex == 3 ? Icons.bar_chart_rounded : Icons.bar_chart_outlined,
                    size: 24,
                  ),
                ),
                label: "Reports",
              ),
              BottomNavigationBarItem(
                icon: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    color: _currentIndex == 4 
                        ? const Color(0xFF6A1B9A).withOpacity(0.1) 
                        : Colors.transparent,
                  ),
                  child: Icon(
                    _currentIndex == 4 ? Icons.support_agent_rounded : Icons.support_agent_outlined,
                    size: 24,
                  ),
                ),
                label: "Support",
              ),
            ],
          ),
        ),
      ),
    );
  }
}