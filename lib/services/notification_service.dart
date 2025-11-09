import 'package:cloud_firestore/cloud_firestore.dart';

class NotificationService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  Future<void> sendNotification({
    required String eventId,
    required String userId,
    required String title,
    required String message,
  }) async {
    await _db.collection("notifications").add({
      "eventId": eventId,
      "userId": userId,
      "title": title,
      "message": message,
      "isRead": false,
      "createdAt": FieldValue.serverTimestamp(),
    });
  }
}
