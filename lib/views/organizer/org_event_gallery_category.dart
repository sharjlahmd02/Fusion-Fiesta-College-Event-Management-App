import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fusion_fiesta_app/views/organizer/org_event_gallery.dart';
import 'package:intl/intl.dart';

class EventGalleryCategoryPage extends StatelessWidget {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  EventGalleryCategoryPage({super.key});

  // TEMPORARY: Get ALL events for testing
  Stream<List<Map<String, dynamic>>> _getOrganizerEvents() {
    final user = _auth.currentUser;

    return _db
        .collection('events')
        .snapshots() // Remove the where clause to get ALL events
        .map((snap) {
          print('Found ${snap.docs.length} total events in database');

          // Debug: Print all events and their createdBy fields
          for (var doc in snap.docs) {
            final data = doc.data() as Map<String, dynamic>;
            print(
              'Event: "${data['title']}" - createdBy: "${data['createdBy']}" - ID: ${doc.id}',
            );
          }

          return snap.docs.map((doc) {
            final data = doc.data() as Map<String, dynamic>;
            return {
              ...data,
              'id': doc.id, // Use the document ID
            };
          }).toList();
        });
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = _auth.currentUser;

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text(
          "Event Galleries",
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        foregroundColor: Colors.black,
      ),
      body: StreamBuilder<List<Map<String, dynamic>>>(
        stream: _getOrganizerEvents(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.error_outline_rounded,
                    size: 64,
                    color: Colors.grey.shade400,
                  ),
                  SizedBox(height: 16),
                  Text(
                    "Error loading events",
                    style: TextStyle(fontSize: 16, color: Colors.grey.shade600),
                  ),
                ],
              ),
            );
          }

          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.event_busy_rounded,
                    size: 64,
                    color: Colors.grey.shade400,
                  ),
                  SizedBox(height: 16),
                  Text(
                    "No events found in database",
                    style: TextStyle(fontSize: 16, color: Colors.grey.shade600),
                  ),
                  SizedBox(height: 8),
                  Text(
                    "Your UID: ${currentUser?.uid ?? 'Not logged in'}",
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
                  ),
                ],
              ),
            );
          }

          final events = snapshot.data!;
          print('=== DISPLAYING ${events.length} EVENTS ===');

          return Column(
            children: [
              // Events list
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: events.length,
                  itemBuilder: (context, index) {
                    final event = events[index];
                    final eventId = event['id'];
                    final title = event['title'] ?? "Untitled";
                    final category = event['category'] ?? "General";
                    final date = (event['startTime'] as Timestamp?)?.toDate();
                    final createdBy = event['createdBy'] ?? "Unknown";

                    return Card(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      elevation: 4,
                      margin: const EdgeInsets.symmetric(vertical: 8),
                      child: ListTile(
                        leading: Container(
                          padding: EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Color(0xFF6A1B9A).withOpacity(0.1),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.photo_library_rounded,
                            color: Color(0xFF6A1B9A),
                          ),
                        ),
                        title: Text(
                          title,
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "$category • ${date != null ? DateFormat('MMM dd, yyyy').format(date) : 'No date'}",
                            ),
                            Text(
                              "Created by: ${createdBy.length > 8 ? createdBy.substring(0, 8) + '...' : createdBy}",
                              style: TextStyle(
                                fontSize: 10,
                                color: Colors.grey,
                              ),
                            ),
                          ],
                        ),
                        trailing: Icon(
                          Icons.arrow_forward_ios_rounded,
                          size: 16,
                        ),
                        onTap: () {
                          if (date != null) {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder:
                                    (_) => EventGalleryPage(
                                      eventId: eventId,
                                      eventTitle: title,
                                      category: category,
                                      eventDate: date,
                                    ),
                              ),
                            );
                          }
                        },
                      ),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
