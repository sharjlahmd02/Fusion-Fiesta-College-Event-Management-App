import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fusion_fiesta_app/models/event_model.dart';
import 'package:fusion_fiesta_app/services/auth_service.dart';
import 'package:fusion_fiesta_app/utils/helper.dart';
import 'package:fusion_fiesta_app/views/guest/event/guest_register.dart';
import 'package:fusion_fiesta_app/views/student/event/event_register.dart';
import 'package:fusion_fiesta_app/services/feedback_service.dart';


const primaryPurple = Color(0xFF6A1B9A);

class GuestEventDetailPage extends StatefulWidget {
  final Event event;
  const GuestEventDetailPage({super.key, required this.event});

  @override
  State<GuestEventDetailPage> createState() => _EventDetailPageState();
}

class _EventDetailPageState extends State<GuestEventDetailPage> {
  final FeedbackService _feedbackService = FeedbackService();
  double? avgRating;
  String? get currentUserId => AuthService().currentUser?.uid;


  @override
  Widget build(BuildContext context) {
    final event = widget.event;
    final start = event.startTime;
    final end = event.endTime;

    final dateText =
        "${start.day}/${start.month}/${start.year} ${start.hour}:${start.minute.toString().padLeft(2, '0')} "
        "- ${end!.hour}:${end.minute.toString().padLeft(2, '0')}";

    final bool isFull = event.registeredCount >= event.participantLimit;

    return Scaffold(
      appBar: AppBar(
          iconTheme: const IconThemeData(color: Colors.white),
        backgroundColor: Colors.purple,
        title:  Text(
          event.title,
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
      ),
      body: Stack(
        children: [
          if (event.bannerUrl != null && event.bannerUrl!.isNotEmpty)
            Image.network(
              event.bannerUrl!,
              width: double.infinity,
              height: 280,
              fit: BoxFit.cover,
            ),
          DraggableScrollableSheet(
            initialChildSize: 0.65,
            minChildSize: 0.55,
            maxChildSize: 0.95,
            builder: (context, scrollController) {
              return Container(
                padding: const EdgeInsets.all(16),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black26,
                      blurRadius: 8,
                      offset: Offset(0, -3),
                    ),
                  ],
                ),
                child: SingleChildScrollView(
                  controller: scrollController,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Container(
                          width: 50,
                          height: 5,
                          margin: const EdgeInsets.only(bottom: 12),
                          decoration: BoxDecoration(
                            color: Colors.grey[400],
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                      Text(
                        event.title,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          const Icon(Icons.access_time, size: 18),
                          const SizedBox(width: 6),
                          Text(dateText),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          const Icon(Icons.location_on, size: 18),
                          const SizedBox(width: 6),
                          Text(event.venue),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Text(
                        event.description,
                        style: const TextStyle(fontSize: 16),
                      ),
                      const SizedBox(height: 20),
                      const Text(
                        "Rules & Regulations",
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          RuleBullet("Participants must bring ID cards."),
                          RuleBullet("Follow the event timings strictly."),
                          RuleBullet(
                            "Respect the organizers and other participants.",
                          ),
                          RuleBullet(
                            "Unethical behavior may lead to disqualification.",
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      Row(
                        children: [
                          Chip(
                            label: Text(event.category),
                            backgroundColor: const Color.fromARGB(30, 105, 27, 154),
                            labelStyle: const TextStyle(color: primaryPurple),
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
                      const SizedBox(height: 20),
                      Row(
                        children: [
                          if (isFull)
                            const Text(
                              "Slots Full",
                              style: TextStyle(
                                fontSize: 16,
                                color: Colors.red,
                                fontWeight: FontWeight.bold,
                              ),
                            )
                          else
                            Text(
                              "Registered: ${event.registeredCount}/${event.participantLimit}",
                              style: const TextStyle(fontSize: 16),
                            ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      Center(
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: primaryPurple,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 40,
                              vertical: 18,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          onPressed: () => gotoPage(GuestRegister(event: event), context),
                          child: Text(
                            "Register Now",
                            style: const TextStyle(
                              fontSize: 16,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    
                    ]),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class RuleBullet extends StatelessWidget {
  final String text;
  const RuleBullet(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "• ",
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 15))),
        ],
      ),
    );
  }
}
