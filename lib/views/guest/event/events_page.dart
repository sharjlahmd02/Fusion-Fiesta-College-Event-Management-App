import 'package:flutter/material.dart';
import 'package:fusion_fiesta_app/services/event_service.dart';
import 'package:fusion_fiesta_app/models/event_model.dart';
import 'package:fusion_fiesta_app/utils/helper.dart';
import 'package:fusion_fiesta_app/views/guest/event/guest_register.dart';
import 'package:fusion_fiesta_app/views/guest/event/guest_event_delail.dart';
import 'package:fusion_fiesta_app/views/student/event/event_delail.dart';


const primaryPurple = Color(0xFF6A1B9A);

class GuestEventsPage extends StatefulWidget {
  const GuestEventsPage({super.key});

  @override
  State<GuestEventsPage> createState() => _EventsPageState();
}

class _EventsPageState extends State<GuestEventsPage> {
  final EventService _eventService = EventService();
  String? _selectedCategory;
  String? _selectedStatus;

  String _getEventStatus(Event e) {
    final now = DateTime.now();
    if (e.startTime.isAfter(now)) return "Upcoming";
    if (e.endTime != null && e.endTime!.isBefore(now)) return "Completed";
    return "Live";
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case "Upcoming":
        return Colors.blue;
      case "Live":
        return Colors.green;
      case "Completed":
        return const Color.fromARGB(255, 255, 0, 0);
      default:
        return Colors.black;
    }
  }

  List<Event> _applyFilters(List<Event> events) {
    var filtered = events;
    if (_selectedCategory != null) {
      filtered =
          filtered.where((e) => e.category == _selectedCategory).toList();
    }
    if (_selectedStatus != null) {
      filtered =
          filtered.where((e) => _getEventStatus(e) == _selectedStatus).toList();
    }
    return filtered;
  }

  void _openFilterDialog() {
    showDialog(
      context: context,
      builder: (ctx) {
        String? tempCategory = _selectedCategory;
        String? tempStatus = _selectedStatus;
        return AlertDialog(
          title: const Text("Filter Events"),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                value: tempCategory,
                decoration: const InputDecoration(labelText: "Category"),
                items:
                    ["All", "Technical", "Cultural", "Sports", "General"]
                        .map(
                          (c) => DropdownMenuItem(
                            value: c == "All" ? null : c,
                            child: Text(c),
                          ),
                        )
                        .toList(),
                onChanged: (v) => tempCategory = v,
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                value: tempStatus,
                decoration: const InputDecoration(labelText: "Status"),
                items:
                    ["All", "Upcoming", "Live", "Completed"]
                        .map(
                          (s) => DropdownMenuItem(
                            value: s == "All" ? null : s,
                            child: Text(s),
                          ),
                        )
                        .toList(),
                onChanged: (v) => tempStatus = v,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text("Cancel"),
            ),
            ElevatedButton(
              onPressed: () {
                setState(() {
                  _selectedCategory = tempCategory;
                  _selectedStatus = tempStatus;
                });
                Navigator.pop(ctx);
              },
              child: const Text("Apply"),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          "All Events",
          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.black),
        ),
        centerTitle: true,
        automaticallyImplyLeading: false,
        actions: [
          IconButton(
            icon: Icon(Icons.filter_list, color: Colors.grey.shade700),
            onPressed: _openFilterDialog,
          ),
        ],
      ),
      body: StreamBuilder<List<Event>>(
        stream: _eventService.eventsStream(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text("Error: ${snapshot.error}"));
          }
          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(child: Text("No events found"));
          }

          final events = _applyFilters(snapshot.data!);

          if (events.isEmpty) {
            return const Center(child: Text("No events found for this filter"));
          }

          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: events.length,
            itemBuilder: (context, index) {
              final event = events[index];
              final start = event.startTime;
              final end = event.endTime;
              final dateText =
                  "${start.day}/${start.month}/${start.year} ${start.hour}:${start.minute.toString().padLeft(2, '0')} "
                  "- ${end!.hour}:${end.minute.toString().padLeft(2, '0')}";
              final isFull = event.registeredCount >= event.participantLimit;
              final status = _getEventStatus(event);
              final statusColor = _getStatusColor(status);

              return GestureDetector(
                onTap: () {
                  gotoPage(GuestEventDetailPage(event: event), context);
                },
                child: Card(
                  margin: const EdgeInsets.symmetric(vertical: 10),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  elevation: 3,
                  child: Stack(
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (event.bannerUrl != null &&
                              event.bannerUrl!.isNotEmpty)
                            ClipRRect(
                              borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(16),
                              ),
                              child: Image.network(
                                event.bannerUrl!,
                                height: 180,
                                width: double.infinity,
                                fit: BoxFit.cover,
                              ),
                            )
                          else
                            Container(
                              height: 180,
                              decoration: BoxDecoration(
                                color: Colors.grey.shade200,
                                borderRadius: const BorderRadius.vertical(
                                  top: Radius.circular(16),
                                ),
                              ),
                              child: const Center(
                                child: Icon(
                                  Icons.image,
                                  size: 60,
                                  color: Colors.grey,
                                ),
                              ),
                            ),
                          Padding(
                            padding: const EdgeInsets.all(12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      child: Text(
                                        event.title,
                                        style: const TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                    StreamBuilder<bool>(
                                      stream: _eventService.isBookmarked(
                                        event.id!,
                                      ),
                                      builder: (context, snap) {
                                        final bookmarked = snap.data ?? false;
                                        return IconButton(
                                          icon: Icon(
                                            bookmarked
                                                ? Icons.bookmark
                                                : Icons.bookmark_border,
                                            color:
                                                bookmarked
                                                    ? primaryPurple
                                                    : Colors.grey,
                                          ),
                                          onPressed: () {
                                            _eventService.toggleBookmark(
                                              event.id!,
                                            );
                                          },
                                        );
                                      },
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  event.description,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(color: Colors.grey.shade700),
                                ),
                                const SizedBox(height: 10),
                                Row(
                                  children: [
                                    Chip(
                                      label: Text(event.category),
                                      backgroundColor: const Color.fromARGB(27, 105, 27, 154),
                                      labelStyle: const TextStyle(
                                        color: primaryPurple,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    if (event.department != null)
                                      Chip(
                                        label: Text(event.department!),
                                        backgroundColor: Colors.blue.shade50,
                                        labelStyle: const TextStyle(
                                          color: Colors.blueAccent,
                                        ),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                Row(
                                  children: [
                                    const Icon(Icons.access_time, size: 16),
                                    const SizedBox(width: 4),
                                    Expanded(
                                      child: Text(
                                        dateText,
                                        style: TextStyle(
                                          fontSize: 13,
                                          color: Colors.grey.shade600,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    const Icon(Icons.location_on, size: 16),
                                    const SizedBox(width: 4),
                                    Text(
                                      event.venue,
                                      style: TextStyle(
                                        color: Colors.grey.shade600,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    if (isFull)
                                      const Text(
                                        "Slots Full",
                                        style: TextStyle(
                                          color: Colors.red,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      )
                                    else
                                      Text(
                                        "Registered: ${event.registeredCount}/${event.participantLimit}",
                                        style: TextStyle(color: Colors.grey),
                                      ),
                                    if (event.ticketPrice != null &&
                                        event.ticketPrice! > 0)
                                      Row(
                                        children: [
                                          const Icon(
                                            Icons.monetization_on,
                                            size: 16,
                                            color: Colors.green,
                                          ),
                                          const SizedBox(width: 4),
                                          if (event.ticketPrice == 0)
                                            const Text(
                                              "Free",
                                              style: TextStyle(
                                                color: Colors.green,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            )
                                          else
                                            Text(
                                              "Rs. ${event.ticketPrice.toStringAsFixed(0)}",
                                              style: const TextStyle(
                                                color: Colors.green,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                        ],
                                      ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      Positioned(
                        top: 10,
                        right: 10,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: statusColor.withOpacity(0.9),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            status,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
