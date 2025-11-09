import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fusion_fiesta_app/services/auth_service.dart';
import 'package:fusion_fiesta_app/services/event_service.dart';
import 'package:fusion_fiesta_app/utils/helper.dart';
import 'package:fusion_fiesta_app/views/student/about_us.dart';
import 'package:fusion_fiesta_app/views/student/notification.dart';
import 'package:fusion_fiesta_app/views/student/shortcuts/book_marked.dart';
import 'package:fusion_fiesta_app/views/student/shortcuts/certificates.dart';
import 'package:fusion_fiesta_app/views/student/shortcuts/feedback.dart';
import 'package:fusion_fiesta_app/views/student/shortcuts/my_events.dart';
import 'package:fusion_fiesta_app/views/student/support.dart';
import '../../widgets/event_card.dart';
import '../../widgets/quick_action.dart';
import 'event/events_page.dart';
import 'event/event_delail.dart';
import 'gallery_page.dart';
import 'profile_page.dart';
import '../auth/login.dart';
import 'package:fusion_fiesta_app/models/event_model.dart';

var primaryPurple = Color(0xFF6A1B9A);

class StdDashboard extends StatefulWidget {
  const StdDashboard({super.key});

  @override
  State<StdDashboard> createState() => _StdDashboardState();
}

final AuthService _authService = AuthService();

class _StdDashboardState extends State<StdDashboard> {
  int _selectedIndex = 0;

  final EventService _eventService = EventService();

  final List<Widget> _pages = [
    SizedBox.shrink(),
    EventsPage(),
    GalleryPage(),
    AboutPage(),
  ];

  void _onNavTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  DateTime _toDateTime(dynamic value) {
    if (value == null) {
      return DateTime.fromMillisecondsSinceEpoch(0);
    }
    if (value is DateTime) {
      return value;
    }
    if (value is Timestamp) {
      return value.toDate();
    }
    if (value is int) {
      return DateTime.fromMillisecondsSinceEpoch(value);
    }
    if (value is String) {
      final parsed = DateTime.tryParse(value);
      return parsed ?? DateTime.fromMillisecondsSinceEpoch(0);
    }
    final parsed = DateTime.tryParse(value.toString());
    return parsed ?? DateTime.fromMillisecondsSinceEpoch(0);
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
            "Welcome, User 👋",
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          );
        }
        final userName = snapshot.data!['fullName'] ?? "User";
        return Text(
          "Welcome, $userName ",
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        );
      },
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
            icon: Icons.event_available_rounded,
            label: "All Events",
            color: primaryPurple,
            onTap: () {
              setState(() {
                _selectedIndex = 1;
              });
            },
          ),
          QuickAction(
            icon: Icons.check_circle_outline_rounded,
            label: "My Events",
            color: primaryPurple,
            onTap: () {
              gotoPage(MyEventsPage(), context);
            },
          ),
          QuickAction(
            icon: Icons.workspace_premium_rounded,
            label: "Certificates",
            color: primaryPurple,
            onTap: () {
              gotoPage(Certificates(), context);
            },
          ),
          QuickAction(
            icon: Icons.bookmark_added_rounded,
            label: "Bookmarks",
            color: primaryPurple,
            onTap: () {
              gotoPage(BookmarkedEventsPage(), context);
            },
          ),
          QuickAction(
            icon: Icons.photo_library_rounded,
            label: "Gallery",
            color: primaryPurple,
            onTap: () {
              setState(() {
                _selectedIndex = 2;
              });
            },
          ),
          QuickAction(
            icon: Icons.support_agent_rounded,
            label: "Support",
            color: primaryPurple,
            onTap: () {
              gotoPage(SupportPage(), context);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildUpcomingEvents() {
    return StreamBuilder<List<Event>>(
      stream: _eventService.eventsStream(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return SizedBox(
            height: 220,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: 3,
              itemBuilder: (context, index) => const EventCardShimmer(),
            ),
          );
        }
        if (snapshot.hasError) {
          print(snapshot.error);
          return Container(
            height: 150,
            decoration: BoxDecoration(
              color: Colors.grey.shade50,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.error_outline_rounded,
                  color: Colors.grey.shade400,
                  size: 48,
                ),
                const SizedBox(height: 8),
                Text(
                  "Unable to load events",
                  style: TextStyle(color: Colors.grey.shade600),
                ),
              ],
            ),
          );
        }
        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return Container(
            height: 150,
            decoration: BoxDecoration(
              color: Colors.grey.shade50,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.event_busy_rounded,
                  color: Colors.grey.shade400,
                  size: 48,
                ),
                const SizedBox(height: 8),
                Text(
                  "No upcoming events",
                  style: TextStyle(color: Colors.grey.shade600),
                ),
              ],
            ),
          );
        }

        final now = DateTime.now();
        final upcoming = snapshot.data!.where((e) {
          final start = _toDateTime(e.startTime);
          return start.isAfter(now);
        }).toList();

        if (upcoming.isEmpty) {
          return Container(
            height: 150,
            decoration: BoxDecoration(
              color: Colors.grey.shade50,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.event_busy_rounded,
                  color: Colors.grey.shade400,
                  size: 48,
                ),
                const SizedBox(height: 8),
                Text(
                  "No upcoming events",
                  style: TextStyle(color: Colors.grey.shade600),
                ),
              ],
            ),
          );
        }

        return SizedBox(
          height: 240,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: upcoming.length,
            itemBuilder: (context, index) {
              final event = upcoming[index];
              final start = _toDateTime(event.startTime);
              return Container(
                margin: EdgeInsets.only(right: 16, left: index == 0 ? 0 : 0),
                child: GestureDetector(
                  onTap: () {
                    gotoPage(EventDetailPage(event: event), context);
                  },
                  child: EventCard(
                    title: event.title ?? '',
                    venue: event.venue ?? '',
                    registeredCount: event.registeredCount ?? null,
                    participantLimit: event.participantLimit ?? null,
                    date: "${start.day}/${start.month}/${start.year}",
                    category: event.category ?? '',
                    imageUrl:
                        event.bannerUrl ?? "https://via.placeholder.com/300",
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildHomeBody() {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.all(0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Section with Gradient (Same as Guest page)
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
                const SizedBox(height: 4),
                const Text(
                  "Stay connected with every college event!",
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
                  _buildQuickActions(),
                  const SizedBox(height: 32),
                  
                  // Upcoming Events Header
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        "Upcoming Events",
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: Colors.black87,
                        ),
                      ),
                      GestureDetector(
                        onTap: () {
                          setState(() {
                            _selectedIndex = 1;
                          });
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: primaryPurple.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            children: [
                              Text(
                                "See all",
                                style: TextStyle(
                                  color: primaryPurple,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(width: 4),
                              Icon(
                                Icons.arrow_forward_ios_rounded,
                                color: primaryPurple,
                                size: 12,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  _buildUpcomingEvents(),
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
                            Icons.campaign_rounded,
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
                                "Sports Fest Alert!",
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 16,
                                  color: Colors.black87,
                                ),
                              ),
                              SizedBox(height: 4),
                              Text(
                                "Biggest Sports Fest coming soon! Register now!",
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

  Future<void> _handleLogout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            const Text(
              "Sign Out",
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
          ],
        ),
        content: const Text("Are you sure you want to sign out?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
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
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text("Sign Out"),
          ),
        ],
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),
    );

    if (confirm == true) {
      try {
        await _authService.logout();
        if (!context.mounted) return;

        // Navigate to login page and remove all routes
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (context) => LoginPage()),
          (route) => false,
        );
      } catch (e) {
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Error signing out: $e"),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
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
        leadingWidth: 80,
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
        centerTitle: false,
        actions: [
          // Notification Icon with improved badge
          StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection("notifications")
                .where("isRead", isEqualTo: false)
                .snapshots(),
            builder: (context, snapshot) {
              int unreadCount = 0;
              if (snapshot.hasData) {
                unreadCount = snapshot.data!.docs.length;
              }

              return Container(
                margin: const EdgeInsets.only(right: 8),
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.1),
                        shape: BoxShape.circle,
                      ),
                      child: IconButton(
                        onPressed: () {
                          gotoPage(const NotificationPage(), context);
                        },
                        icon: Icon(
                          Icons.notifications_outlined,
                          color: Colors.white,
                          size: 22,
                        ),
                        padding: EdgeInsets.zero,
                      ),
                    ),
                    if (unreadCount > 0)
                      Positioned(
                        right: 2,
                        top: 2,
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: const BoxDecoration(
                            color: Colors.red,
                            shape: BoxShape.circle,
                          ),
                          constraints: const BoxConstraints(
                            minWidth: 18,
                            minHeight: 18,
                          ),
                          child: Text(
                            unreadCount > 9 ? "9+" : "$unreadCount",
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 9,
                              fontWeight: FontWeight.bold,
                              height: 1,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                  ],
                ),
              );
            },
          ),

          // Improved Profile Menu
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
                  Icons.person_outlined,
                  color: Colors.white,
                  size: 22,
                ),
              ),
              onSelected: (value) async {
                if (value == 'profile') {
                  gotoPage(ProfilePage(), context);
                } else if (value == 'logout') {
                  await _handleLogout();
                }
              },
              itemBuilder: (ctx) => [
                PopupMenuItem(
                  value: 'profile',
                  child: Row(
                    children: [
                      Icon(
                        Icons.person_rounded,
                        color: primaryPurple,
                        size: 20,
                      ),
                      const SizedBox(width: 12),
                      const Text("Profile"),
                    ],
                  ),
                ),
                const PopupMenuDivider(),
                PopupMenuItem(
                  value: 'logout',
                  child: Row(
                    children: [
                      Icon(
                        Icons.logout_rounded,
                        color: Colors.red.shade600,
                        size: 20,
                      ),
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
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(0),
            topRight: Radius.circular(0),
          ),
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
                    _selectedIndex == 0
                        ? Icons.home_rounded
                        : Icons.home_outlined,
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
                    _selectedIndex == 1
                        ? Icons.event_available_rounded
                        : Icons.event_available_outlined,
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
                    _selectedIndex == 2
                        ? Icons.photo_library_rounded
                        : Icons.photo_library_outlined,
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
                    _selectedIndex == 3
                        ? Icons.info_rounded
                        : Icons.info_outline_rounded,
                    size: 24,
                  ),
                ),
                label: "About",
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Shimmer Loading Widget (from Guest page)
class ShimmerLoader extends StatelessWidget {
  final Widget child;
  
  const ShimmerLoader({super.key, required this.child});
  
  @override
  Widget build(BuildContext context) {
    return child;
  }
}

// Event Card Shimmer (from Guest page)
class EventCardShimmer extends StatelessWidget {
  const EventCardShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 280,
      margin: const EdgeInsets.only(right: 16),
      decoration: BoxDecoration(
        color: Colors.grey[200],
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 140,
            decoration: BoxDecoration(
              color: Colors.grey[300],
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(16),
                topRight: Radius.circular(16),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  height: 16,
                  width: 120,
                  color: Colors.grey[300],
                ),
                const SizedBox(height: 8),
                Container(
                  height: 14,
                  width: 80,
                  color: Colors.grey[300],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}