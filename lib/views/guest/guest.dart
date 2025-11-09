import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fusion_fiesta_app/services/auth_service.dart';
import 'package:fusion_fiesta_app/services/event_service.dart';
import 'package:fusion_fiesta_app/utils/helper.dart';
import 'package:fusion_fiesta_app/views/auth/register.dart';
import 'package:fusion_fiesta_app/views/student/about_us.dart';
import 'package:fusion_fiesta_app/views/student/gallery_page.dart';
import 'package:fusion_fiesta_app/views/student/support.dart';
import '../../widgets/event_card.dart';
import '../../widgets/quick_action.dart';
import 'event/events_page.dart';
import 'event/guest_event_delail.dart';
import '../auth/login.dart';
import 'package:fusion_fiesta_app/models/event_model.dart';


const primaryPurple = Color(0xFF6A1B9A);

class Guest extends StatefulWidget {
  const Guest({super.key});

  @override
  State<Guest> createState() => _StdDashboardState();
}

final AuthService _authService = AuthService();

class _StdDashboardState extends State<Guest> {
  int _selectedIndex = 0;
  final EventService _eventService = EventService();

  final List<Widget> _pages = [
    SizedBox.shrink(),
    GuestEventsPage(),
    GalleryPage(),
    AboutPage(),
  ];

  void _onNavTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  DateTime _toDateTime(dynamic value) {
    if (value == null) return DateTime.fromMillisecondsSinceEpoch(0);
    if (value is DateTime) return value;
    if (value is Timestamp) return value.toDate();
    if (value is int) return DateTime.fromMillisecondsSinceEpoch(value);
    if (value is String)
      return DateTime.tryParse(value) ?? DateTime.fromMillisecondsSinceEpoch(0);
    return DateTime.tryParse(value.toString()) ??
        DateTime.fromMillisecondsSinceEpoch(0);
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
            "Welcome, Guest 👋",
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          );
        }
        final userName = snapshot.data!['fullName'] ?? "Guest";
        return Text(
          "Welcome, $userName 👋",
          style: const TextStyle(
            fontSize: 24,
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
            icon: Icons.bookmark_added_rounded,
            label: "Bookmarked",
            color: primaryPurple,
            onTap: () {
              gotoPage(GuestEventsPage(), context);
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
          return Container(
            height: 120,
            decoration: BoxDecoration(
              color: Colors.grey[50],
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.error_outline, color: Colors.grey[400], size: 40),
                const SizedBox(height: 8),
                Text(
                  "Failed to load events",
                  style: TextStyle(color: Colors.grey[600]),
                ),
              ],
            ),
          );
        }
        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return Container(
            height: 120,
            decoration: BoxDecoration(
              color: Colors.grey[50],
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.event_busy_rounded, color: Colors.grey[400], size: 40),
                const SizedBox(height: 8),
                Text(
                  "No upcoming events",
                  style: TextStyle(color: Colors.grey[600]),
                ),
              ],
            ),
          );
        }

        final now = DateTime.now();
        final upcoming = snapshot.data!
            .where((e) => _toDateTime(e.startTime).isAfter(now))
            .toList();

        if (upcoming.isEmpty) {
          return Container(
            height: 120,
            decoration: BoxDecoration(
              color: Colors.grey[50],
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.event_busy_rounded, color: Colors.grey[400], size: 40),
                const SizedBox(height: 8),
                Text(
                  "No upcoming events",
                  style: TextStyle(color: Colors.grey[600]),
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
              return GestureDetector(
                onTap: () {
                  setState(() {
                    _selectedIndex = 1;
                  });
                },
                child: Container(
                  margin: EdgeInsets.only(
                    right: 16,
                    left: index == 0 ? 0 : 0,
                  ),
                  child: EventCard(
                    title: event.title ?? '',
                    venue: event.venue ?? '',
                    registeredCount: event.registeredCount ?? null,
                    participantLimit: event.participantLimit ?? null,
                    date: "${start.day}/${start.month}/${start.year}",
                    category: event.category ?? '',
                    imageUrl: event.bannerUrl ?? "https://via.placeholder.com/300",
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
          // Header Section with Gradient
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
                                "Biggest Sports Fest!",
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 16,
                                  color: Colors.black87,
                                ),
                              ),
                              SizedBox(height: 4),
                              Text(
                                "Registration opens soon. Get ready to participate!",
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
          mainAxisAlignment: MainAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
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
                fontSize: 20,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        centerTitle: false,
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 8),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert, color: Colors.white),
              onSelected: (value) async {
                if (value == 'Login') {
                  gotoPage(LoginPage(), context);
                } else if (value == 'Register') {
                  gotoPage(RegisterPage(), context);
                }
              },
              itemBuilder: (ctx) => [
                const PopupMenuItem(
                  value: 'Login',
                  child: Row(
                    children: [
                      Icon(Icons.login_rounded, color: primaryPurple),
                      SizedBox(width: 8),
                      Text("Login"),
                    ],
                  ),
                ),
                const PopupMenuItem(
                  value: 'Register',
                  child: Row(
                    children: [
                      Icon(Icons.person_add_rounded, color: primaryPurple),
                      SizedBox(width: 8),
                      Text("Register"),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      body: IndexedStack(index: _selectedIndex, children: stackPages),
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
            topLeft: Radius.circular(20),
            topRight: Radius.circular(20),
          ),
          child: BottomNavigationBar(
            currentIndex: _selectedIndex,
            selectedItemColor: primaryPurple,
            unselectedItemColor: Colors.grey[600],
            selectedLabelStyle: const TextStyle(fontWeight: FontWeight.w600),
            type: BottomNavigationBarType.fixed,
            backgroundColor: Colors.white,
            elevation: 0,
            onTap: _onNavTapped,
            items: const [
              BottomNavigationBarItem(
                icon: Icon(Icons.home_rounded),
                activeIcon: Icon(Icons.home_filled),
                label: "Home",
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.event_rounded),
                activeIcon: Icon(Icons.event_available_rounded),
                label: "Events",
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.photo_library_rounded),
                activeIcon: Icon(Icons.photo_library_outlined),
                label: "Gallery",
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.info_rounded),
                activeIcon: Icon(Icons.info_outline_rounded),
                label: "About",
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Shimmer Loading Widget
class ShimmerLoader extends StatelessWidget {
  final Widget child;
  
  const ShimmerLoader({super.key, required this.child});
  
  @override
  Widget build(BuildContext context) {
    return child;
  }
}

// Event Card Shimmer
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