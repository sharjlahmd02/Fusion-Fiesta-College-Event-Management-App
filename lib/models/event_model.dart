import 'package:cloud_firestore/cloud_firestore.dart';

class Event {
  String id;
  String title;
  String description;
  DateTime startTime;
  DateTime? endTime;
  String venue;
  String category;
  int participantLimit;
  String? bannerUrl;
  String status;
  String createdBy;
  int registeredCount;
  String? department;
  Timestamp? createdAt;
  double ticketPrice;

  Event({
    required this.id,
    required this.title,
    required this.description,
    required this.startTime,
    this.endTime,
    required this.venue,
    required this.category,
    required this.participantLimit,
    this.bannerUrl,
    this.status = 'pending',
    required this.createdBy,
    this.registeredCount = 0,
    this.department,
    this.createdAt,
    this.ticketPrice = 0.0,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'startTime': Timestamp.fromDate(startTime),
      if (endTime != null) 'endTime': Timestamp.fromDate(endTime!),
      'venue': venue,
      'category': category,
      'participantLimit': participantLimit,
      'bannerUrl': bannerUrl,
      'status': status,
      'createdBy': createdBy,
      'registeredCount': registeredCount,
      'department': department,
      'createdAt': createdAt ?? FieldValue.serverTimestamp(),
      'ticketPrice': ticketPrice,
    };
  }

  factory Event.fromMap(Map<String, dynamic> map) {
    return Event(
      id: map['id'] as String,
      title: map['title'] as String,
      description: map['description'] as String? ?? '',
      startTime: (map['startTime'] as Timestamp).toDate(),
      endTime:
          map['endTime'] != null
              ? (map['endTime'] as Timestamp).toDate()
              : null,
      venue: map['venue'] as String? ?? '',
      category: map['category'] as String? ?? '',
      participantLimit: (map['participantLimit'] ?? 0) as int,
      bannerUrl: map['bannerUrl'] as String?,
      status: map['status'] as String? ?? 'pending',
      createdBy: map['createdBy'] as String? ?? '',
      registeredCount: (map['registeredCount'] ?? 0) as int,
      department: map['department'] as String?,
      createdAt: map['createdAt'] as Timestamp?,
      ticketPrice:
          (map['ticketPrice'] != null)
              ? (map['ticketPrice'] as num).toDouble()
              : 0.0,
    );
  }
}
