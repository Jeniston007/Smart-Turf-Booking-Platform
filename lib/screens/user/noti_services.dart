import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

Future<void> handleBackgroundMessage(RemoteMessage message) async {
  print('Title: ${message.notification?.title}');
  print('Body: ${message.notification?.body}');
  print('Payload: ${message.data}');
}

class NotiServices {
  final FirebaseMessaging _firebaseMessaging = FirebaseMessaging.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FlutterLocalNotificationsPlugin _flutterLocalNotificationsPlugin =
      FlutterLocalNotificationsPlugin();

  Future<void> initNotifications() async {
    try {
      await _firebaseMessaging.requestPermission();
      FirebaseMessaging.onBackgroundMessage(handleBackgroundMessage);

      const AndroidInitializationSettings initializationSettingsAndroid =
          AndroidInitializationSettings('@mipmap/ic_launcher');
      const InitializationSettings initializationSettings =
          InitializationSettings(android: initializationSettingsAndroid);
      await _flutterLocalNotificationsPlugin.initialize(initializationSettings);
      listenForegroundNotifications();

      _auth.authStateChanges().listen((User? user) async {
        if (user != null) {
          // User logged in, save the FCM token
          final fCMToken = await _firebaseMessaging.getToken();
          print('FCM Token: $fCMToken ✅');
          if (fCMToken != null) {
            await _saveTokenToFirestore(fCMToken);
          }
        } else {
          // User logged out, reset FCM token to empty string
          await _saveTokenToFirestore('');
        }
      });
    } catch (e) {
      print('Error initializing Firebase Messaging: $e ❌');
    }
  }

  Future<void> _saveTokenToFirestore(String token) async {
    final User? user = _auth.currentUser;
    if (user != null && user.email != null) {
      try {
        QuerySnapshot querySnapshot = await _firestore
            .collection("Users")
            .where("email", isEqualTo: user.email)
            .limit(1)
            .get();

        if (querySnapshot.docs.isNotEmpty) {
          String docId = querySnapshot.docs.first.id;
          await _firestore.collection("Users").doc(docId).set({
            'fcm_token': token,
          }, SetOptions(merge: true));
          print("✅ FCM token updated successfully in Doc ID: $docId");
        } else {
          print("⚠️ No user document found for email: ${user.email}");
        }
      } catch (e) {
        print("❌ Error updating FCM token in Firestore: $e");
      }
    } else {
      print("⚠️ No authenticated user found.");
    }
  }

  void listenForegroundNotifications() {
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      print('📩 Foreground Notification Received');
      print('🔹 Title: ${message.notification?.title}');
      print('🔹 Body: ${message.notification?.body}');
      print('🔹 Data: ${message.data}');
      if (message.notification != null) {
        _showLocalNotification(message);
      }
    });

    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      print("📌 Notification clicked when app was in background:");
      print('🔹 Title: ${message.notification?.title}');
      print('🔹 Body: ${message.notification?.body}');
      print('🔹 Data: ${message.data}');
    });
  }

  Future<void> _showLocalNotification(RemoteMessage message) async {
    const AndroidNotificationDetails androidPlatformChannelSpecifics =
        AndroidNotificationDetails(
      'high_importance_channel',
      'High Importance Notifications',
      importance: Importance.max,
      priority: Priority.high,
      playSound: true,
      enableVibration: true,
    );

    const NotificationDetails platformChannelSpecifics =
        NotificationDetails(android: androidPlatformChannelSpecifics);

    await _flutterLocalNotificationsPlugin.show(
      0,
      message.notification?.title ?? 'No Title',
      message.notification?.body ?? 'No Body',
      platformChannelSpecifics,
      payload: message.data.toString(),
    );
  }
}
