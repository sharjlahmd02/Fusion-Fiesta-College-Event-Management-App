import 'package:flutter/material.dart';
import 'package:fusion_fiesta_app/services/auth_service.dart';
import 'package:fusion_fiesta_app/utils/helper.dart';
import 'package:fusion_fiesta_app/views/auth/login.dart';
import 'package:fusion_fiesta_app/views/organizer/add_event.dart';
import 'package:fusion_fiesta_app/views/organizer/certified_user.dart';
import 'package:fusion_fiesta_app/views/organizer/event_participants.dart';
import 'package:fusion_fiesta_app/views/organizer/events.dart';
import 'package:fusion_fiesta_app/views/organizer/org_attendance.dart';
import 'package:fusion_fiesta_app/views/organizer/org_edit_profile.dart';
import 'package:fusion_fiesta_app/views/organizer/org_event_gallery.dart';
import 'package:fusion_fiesta_app/views/organizer/org_event_gallery_category.dart';
import 'package:fusion_fiesta_app/views/organizer/org_profile.dart';
import 'package:fusion_fiesta_app/views/organizer/org_support.dart';
import 'package:fusion_fiesta_app/views/organizer/participants.dart';
import 'package:fusion_fiesta_app/views/student/gallery_page.dart';
import 'package:fusion_fiesta_app/widgets/quick_action.dart';

const primaryPurple = Color(0xFF6A1B9A);

class OrgDashboard extends StatefulWidget {
  const OrgDashboard({super.key});

  @override
  State<OrgDashboard> createState() => _OrgDashboardState();
}

final AuthService _authService = AuthService();

class _OrgDashboardState extends State<OrgDashboard> {
  int _selectedIndex = 0;

  late final List<Widget> _pages;

  @override
  void initState() {
    super.initState();
    _pages = [
      _buildHomeBody(), // Home Dashboard
      const EventsPage(), // Events Page
     EventGalleryCategoryPage(), // Gallery
      const OrganizerProfilePage(), // Profile Page
    ];
  }

  void _onNavTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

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

  Widget _buildUserName() {
    return FutureBuilder<Map<String, dynamic>?>(
      future: _authService.getUserDetails(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return ShimmerLoader(
            child: Container(
              height: 28,
              width: 200,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          );
        }
        if (!snapshot.hasData || snapshot.data == null) {
          return const Text(
            "Welcome, Organizer",
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          );
        }
        final userName = snapshot.data!['fullName'] ?? "Organizer";
        return Text(
          "Welcome, $userName",
          style: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        );
      },
    );
  }

  // --- Home Body ---
  Widget _buildHomeBody() {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.all(0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Section with Gradient (Same as Student page)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(24, 40, 24, 40),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  primaryPurple,
                  Color.fromARGB(146, 105, 27, 154),
                ],
              ),
              borderRadius: const BorderRadius.only(
                bottomLeft: Radius.circular(30),
                bottomRight: Radius.circular(30),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildUserName(),
                const SizedBox(height: 8),
                const Text(
                  "Manage events, participants, and reports efficiently!",
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 16,
                  ),
                ),
              ],
            ),
          ),
          
          // Content Section
          Transform.translate(
            offset: const Offset(0, -20),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Quick Actions
                  _buildQuickActions(),
                  const SizedBox(height: 32),

                  // Recent Activities
                  const Text(
                    "Recent Activities",
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.05),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        _activityItem(
                          "Your event 'TechFest 2025' was approved by Admin",
                          Icons.check_circle_rounded,
                          Colors.green,
                        ),
                        const SizedBox(height: 12),
                        _activityItem(
                          "15 new participants registered for Hackathon",
                          Icons.person_add_alt_rounded,
                          Colors.blue,
                        ),
                        const SizedBox(height: 12),
                        _activityItem(
                          "Certificate generation completed for Workshop",
                          Icons.verified_rounded,
                          primaryPurple,
                        ),
                        const SizedBox(height: 12),
                        _activityItem(
                          "New support query received from participant",
                          Icons.support_agent_rounded,
                          Colors.orange,
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 32),

                  // Announcement Card
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          const Color.fromARGB(53, 105, 27, 154),
                          const Color.fromARGB(30, 105, 27, 154),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.05),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: primaryPurple.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            Icons.trending_up_rounded,
                            color: primaryPurple,
                            size: 28,
                          ),
                        ),
                        const SizedBox(width: 16),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "Organizer Pro Tips",
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 16,
                                  color: Colors.black87,
                                ),
                              ),
                              SizedBox(height: 4),
                              Text(
                                "Use QR codes for quick attendance, upload event photos regularly, and generate certificates promptly!",
                                style: TextStyle(
                                  color: Colors.black54,
                                  fontSize: 14,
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
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActions() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: GridView.count(
        crossAxisCount: 3,
        shrinkWrap: true,
        crossAxisSpacing: 16,
        mainAxisSpacing: 16,
        physics: const NeverScrollableScrollPhysics(),
        children: [
          QuickAction(
            icon: Icons.add_box_rounded,
            label: " Event",
            color: primaryPurple,
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const AddEventPage()),
              );
            },
          ),
          QuickAction(
            icon: Icons.people_alt_rounded,
            label: "Participants",
            color: primaryPurple,
            onTap: () {
              gotoPage(OrganizerEventsPage(), context);
            },
          ),
          QuickAction(
            icon: Icons.qr_code_scanner_rounded,
            label: "Attendance",
            color: primaryPurple,
            onTap: () {
              gotoPage(AttendancePage(), context);
            },
          ),
          QuickAction(
            icon: Icons.workspace_premium_rounded,
            label: "Certificates",
            color: primaryPurple,
            onTap: () {
              gotoPage(CertifiedUsersPage(), context);
            },
          ),
          QuickAction(
            icon: Icons.support_agent_rounded,
            label: "Queries",
            color: primaryPurple,
            onTap: () {
              gotoPage(AdminSupportPage(), context);
            },
          ),
          QuickAction(
            icon: Icons.photo_library_rounded,
            label: "Gallery",
            color: primaryPurple,
            onTap: () {
              setState(() => _selectedIndex = 2);
            },
          ),
        ],
      ),
    );
  }

  Widget _activityItem(String text, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withOpacity(0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: color.withOpacity(0.1),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
              color: color,
              size: 18,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey.shade700,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    List<Widget> stackPages = [_buildHomeBody(), ..._pages.sublist(1)];

    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: primaryPurple,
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
                  Icons.more_vert_outlined,
                  color: Colors.white,
                  size: 22,
                ),
              ),
              onSelected: (value) async {
                if (value == 'profile') {
                  gotoPage(const OrganizerProfilePage(), context);
                } else if (value == 'logout') {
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
      body: IndexedStack(index: _selectedIndex, children: stackPages),
      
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
            currentIndex: _selectedIndex,
            selectedItemColor: primaryPurple,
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
            onTap: _onNavTapped,
            items: [
              BottomNavigationBarItem(
                icon: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    color: _selectedIndex == 0 
                        ? primaryPurple.withOpacity(0.1) 
                        : Colors.transparent,
                  ),
                  child: Icon(
                    _selectedIndex == 0 ? Icons.home_rounded : Icons.home_outlined,
                    size: 24,
                  ),
                ),
                label: "Home",
              ),
              BottomNavigationBarItem(
                icon: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    color: _selectedIndex == 1 
                        ? primaryPurple.withOpacity(0.1) 
                        : Colors.transparent,
                  ),
                  child: Icon(
                    _selectedIndex == 1 ? Icons.event_available_rounded : Icons.event_available_outlined,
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
                    color: _selectedIndex == 2 
                        ? primaryPurple.withOpacity(0.1) 
                        : Colors.transparent,
                  ),
                  child: Icon(
                    _selectedIndex == 2 ? Icons.photo_library_rounded : Icons.photo_library_outlined,
                    size: 24,
                  ),
                ),
                label: "Gallery",
              ),
              BottomNavigationBarItem(
                icon: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    color: _selectedIndex == 3 
                        ? primaryPurple.withOpacity(0.1) 
                        : Colors.transparent,
                  ),
                  child: Icon(
                    _selectedIndex == 3 ? Icons.person_rounded : Icons.person_outline_rounded,
                    size: 24,
                  ),
                ),
                label: "Profile",
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Shimmer Loading Widget (from Student page)
class ShimmerLoader extends StatelessWidget {
  final Widget child;
  
  const ShimmerLoader({super.key, required this.child});
  
  @override
  Widget build(BuildContext context) {
    return child;
  }
}