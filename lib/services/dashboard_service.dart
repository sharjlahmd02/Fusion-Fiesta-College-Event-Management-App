import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class DashboardService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  /// Total Users
  Future<int> getTotalUsers() async {
    final snap = await _db.collection('users').get();
    return snap.size;
  }

  /// Total Events
  Future<int> getTotalEvents() async {
    final snap = await _db.collection('events').get();
    return snap.size;
  }

  /// Total Participants (registrations count)
  Future<int> getTotalParticipants() async {
    final snap = await _db.collection('registrations').get();
    return snap.size;
  }

  /// Total Certificates
  Future<int> getTotalCertificates() async {
    final snap = await _db.collection('certificates').get();
    return snap.size;
  }

  /// Recent Activity (last 5 combined actions)
  Future<List<Map<String, dynamic>>> getRecentActivity() async {
    List<Map<String, dynamic>> activities = [];

    // Recent Events
    final events = await _db
        .collection('events')
        .orderBy('createdAt', descending: true)
        .limit(3)
        .get();
    for (var doc in events.docs) {
      activities.add({
        "icon": Icons.event,
        "color": const Color(0xFF6A1B9A),
        "title": "New event '${doc['title']}' created",
        "time": doc['createdAt']?.toDate()
      });
    }

    // Recent Users
    final users = await _db
        .collection('users')
        .orderBy('createdAt', descending: true)
        .limit(2)
        .get();
    for (var doc in users.docs) {
      activities.add({
        "icon": Icons.person_add,
        "color": const Color(0xFF2196F3),
        "title": "User '${doc['fullName']}' registered",
        "time": doc['createdAt']?.toDate()
      });
    }

    // Recent Certificates
    final certs = await _db
        .collection('certificates')
        .orderBy('createdAt', descending: true)
        .limit(2)
        .get();
    for (var doc in certs.docs) {
      activities.add({
        "icon": Icons.card_membership,
        "color": const Color(0xFF4CAF50),
        "title": "Certificate issued to '${doc['fullName']}'",
        "time": doc['createdAt']?.toDate()
      });
    }

    // Sort all activities by time
    activities.sort((a, b) =>
        (b['time'] ?? DateTime(2000)).compareTo(a['time'] ?? DateTime(2000)));

    return activities.take(5).toList();
  }
}

