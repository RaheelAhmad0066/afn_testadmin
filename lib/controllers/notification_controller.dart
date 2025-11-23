import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import '../config/notification_config.dart';
import '../services/get_service_key.dart';

class NotificationController extends GetxController {
  DatabaseReference? _databaseRef;
  
  DatabaseReference? get databaseRef {
    if (_databaseRef == null) {
      try {
        if (Firebase.apps.isNotEmpty) {
          _databaseRef = FirebaseDatabase.instance.ref();
        }
      } catch (e) {
        print('Firebase not initialized: $e');
      }
    }
    return _databaseRef;
  }

  final RxBool isSending = false.obs;
  final RxString statusMessage = ''.obs;

Future<void> sendNotificationToAllUsers({
  required String title,
  required String body,
  String? subjectName,
  String? topicId,
  String topicName = 'all_users',
}) async {
  // Loading indicator jaldi dikhane ke liye pehle set karein
  isSending.value = true;
  statusMessage.value = 'Sending notification...';
  update(); // Force UI update

  try {
    // Prepare notification data
    final notificationData = {
      'type': 'new_subject_paper',
      'title': title,
      'body': body,
      if (subjectName != null) 'subjectName': subjectName,
      if (topicId != null) 'topicId': topicId,
      'timestamp': DateTime.now().millisecondsSinceEpoch.toString(),
    };

    // Pehle OAuth token try karein (Primary method)
    bool sentSuccessfully = false;
    try {
      final getServiceKey = GetServiceKey();
      final oauthToken = await getServiceKey.getServiceKeyToken();

      if (oauthToken.isNotEmpty) {
        // Send using FCM v1 API with OAuth token
        await _sendTopicNotificationV1(
          topic: topicName,
          title: title,
          body: body,
          data: notificationData,
          accessToken: oauthToken,
        );

        sentSuccessfully = true;

        // Database save (fire-and-forget)
        databaseRef!.child('adminNotifications').push().set({
          'title': title,
          'body': body,
          'subjectName': subjectName,
          'topicId': topicId,
          'topicName': topicName,
          'sentAt': DateTime.now().millisecondsSinceEpoch,
          'method': 'topic_v1_oauth',
        }).catchError((e) => print('Database save error: $e'));

        statusMessage.value = 'Notification sent successfully! ✅';
        Get.snackbar('✅ Sent', 'Notification sent!',
            duration: Duration(seconds: 2),
            backgroundColor: Colors.green,
            colorText: Colors.white);

        return; // Exit on success
      }
    } catch (e) {
      print('⚠️ OAuth error: $e');
      // Continue to fallback - DON'T set isSending = false here
    }

    // Agar OAuth fail ho, to FCM Server Key try karein (Fallback)
    if (!sentSuccessfully) {
      String? serverKey = NotificationConfig.getServerKey();

      if (serverKey != null && serverKey.isNotEmpty) {
        await _sendTopicNotificationLegacy(
          topic: topicName,
          title: title,
          body: body,
          data: notificationData,
          serverKey: serverKey,
        );

        // Database save (fire-and-forget)
        databaseRef!.child('adminNotifications').push().set({
          'title': title,
          'body': body,
          'subjectName': subjectName,
          'topicId': topicId,
          'topicName': topicName,
          'sentAt': DateTime.now().millisecondsSinceEpoch,
          'method': 'topic',
        }).catchError((e) => print('Database save error: $e'));

        statusMessage.value = 'Notification sent successfully! ✅';
        Get.snackbar('✅ Sent', 'Notification sent!',
            duration: Duration(seconds: 2),
            backgroundColor: Colors.green,
            colorText: Colors.white);
      } else {
        statusMessage.value = 'Config missing';
        Get.snackbar('Error', 'Config missing',
            duration: Duration(seconds: 2),
            backgroundColor: Colors.red,
            colorText: Colors.white);
      }
    }
  } catch (e) {
    print('Error: $e');
    String errorMsg = _getErrorMessage(e);
    statusMessage.value = 'Failed: $errorMsg';
    Get.snackbar('Error', errorMsg,
        duration: Duration(seconds: 2),
        backgroundColor: Colors.red,
        colorText: Colors.white);
  } finally {
    // Sirf YAHAN loading band karein - ek hi jagah
    isSending.value = false;
    update();
  }
}

// Helper function for error messages
String _getErrorMessage(dynamic error) {
  String errorStr = error.toString().toLowerCase();

  if (errorStr.contains('timeout')) {
    return 'Request timeout - Check internet';
  } else if (errorStr.contains('socket') || errorStr.contains('network')) {
    return 'Network error - Check internet';
  } else if (errorStr.contains('401')) {
    return 'Invalid server key';
  } else if (errorStr.contains('400')) {
    return 'Invalid notification format';
  } else {
    return 'Failed to send notification';
  }
}

  /// Send notification to FCM Topic using Legacy API (Group Notification)
  /// Ye method ek hi API call mein sab users ko notification bhejta hai
  /// FCM Legacy API use karta hai jo server key se kaam karta hai (expire nahi hota)
  Future<void> _sendTopicNotificationLegacy({
    required String topic,
    required String title,
    required String body,
    required Map<String, dynamic> data,
    required String serverKey,
  }) async {
    // FCM Legacy API endpoint (works on web too, server key expire nahi hota)
    final url = "https://fcm.googleapis.com/fcm/send";

    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Authorization': 'key=$serverKey', // Legacy API uses 'key=' format
    };

    // FCM Legacy API message format for topics
    final message = {
      "to": "/topics/$topic", // Topic format for Legacy API
      "notification": {
        "title": title,
        "body": body,
        "sound": "default",
      },
      "data": data.map((key, value) => MapEntry(key, value.toString())),
      "priority": "high",
      "android": {
        "priority": "high",
        "notification": {
          "channel_id": "high_importance_channel",
          "sound": "default",
          "click_action": "FLUTTER_NOTIFICATION_CLICK",
        }
      },
      "apns": {
        "headers": {
          "apns-priority": "10",
        },
        "payload": {
          "aps": {
            "sound": "default",
            "badge": 1,
          }
        }
      }
    };

    try {
      final response = await http.post(
        Uri.parse(url),
        headers: headers,
        body: jsonEncode(message),
      ).timeout(
        Duration(seconds: 15),
        onTimeout: () {
          throw Exception('Request timeout');
        },
      );

      if (response.statusCode != 200) {
        if (response.statusCode == 401) {
          throw Exception('Invalid server key');
        } else if (response.statusCode == 400) {
          throw Exception('Invalid format');
        } else {
          throw Exception('FCM error: ${response.statusCode}');
        }
      }
      
      print('✅ Topic notification sent successfully to topic: $topic');
    } catch (e) {
      if (e.toString().contains('Failed to fetch') || 
          e.toString().contains('ClientException') ||
          e.toString().contains('NetworkError')) {
        throw Exception('Network error');
      }
      rethrow;
    }
  }

  /// Send notification to FCM Topic using v1 API (with OAuth token)
  /// Ye method OAuth token use karta hai (service account key se generate hota hai)
  Future<void> _sendTopicNotificationV1({
    required String topic,
    required String title,
    required String body,
    required Map<String, dynamic> data,
    required String accessToken,
  }) async {
    // FCM v1 API endpoint
    final url = "https://fcm.googleapis.com/v1/projects/afn-test/messages:send";

    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $accessToken',
    };

    // FCM v1 API message format for topics
    final message = {
      "message": {
        "topic": topic,
        "notification": {
          "title": title,
          "body": body,
        },
        "data": data.map((key, value) => MapEntry(key, value.toString())),
        "android": {
          "priority": "high",
          "notification": {
            "channel_id": "high_importance_channel",
            "sound": "default",
            "click_action": "FLUTTER_NOTIFICATION_CLICK",
          }
        },
        "apns": {
          "headers": {
            "apns-priority": "10",
          },
          "payload": {
            "aps": {
              "sound": "default",
              "badge": 1,
            }
          }
        }
      }
    };

    try {
      final response = await http.post(
        Uri.parse(url),
        headers: headers,
        body: jsonEncode(message),
      ).timeout(
        Duration(seconds: 15),
        onTimeout: () {
          throw Exception('Request timeout');
        },
      );

      if (response.statusCode != 200) {
        if (response.statusCode == 401) {
          throw Exception('Invalid token');
        } else if (response.statusCode == 400) {
          throw Exception('Invalid format');
        } else {
          throw Exception('FCM error: ${response.statusCode}');
        }
      }
      
      print('✅ Topic notification sent successfully via v1 API to topic: $topic');
    } catch (e) {
      if (e.toString().contains('Failed to fetch') || 
          e.toString().contains('ClientException') ||
          e.toString().contains('NetworkError')) {
        throw Exception('Network error');
      }
      rethrow;
    }
  }

}

