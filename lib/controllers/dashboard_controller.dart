import 'dart:async';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:get/get.dart';
import '../models/analytic_info_model.dart';
import '../models/discussions_info_model.dart';
import '../constants/constants.dart';

class DashboardController extends GetxController {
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
  
  bool get isFirebaseAvailable {
    try {
      return Firebase.apps.isNotEmpty && _databaseRef != null;
    } catch (e) {
      return false;
    }
  }

  // Analytics Data
  final RxList<AnalyticInfo> analytics = <AnalyticInfo>[
    AnalyticInfo(
      title: "Total Users",
      count: 0,
      svgSrc: "assets/icons/Subscribers.svg",
      color: primaryColor,
    ),
    AnalyticInfo(
      title: "Total Topics",
      count: 0,
      svgSrc: "assets/icons/Post.svg",
      color: purple,
    ),
    AnalyticInfo(
      title: "Total Tests",
      count: 0,
      svgSrc: "assets/icons/Pages.svg",
      color: orange,
    ),
    AnalyticInfo(
      title: "Total Questions",
      count: 0,
      svgSrc: "assets/icons/Comments.svg",
      color: green,
    ),
  ].obs;

  // Loading States
  final RxBool isLoading = false.obs;
  bool _isLoadingData = false; // Prevent duplicate calls

  // Chart Data - Users by day (last 7 days)
  final RxList<Map<String, dynamic>> usersChartData = <Map<String, dynamic>>[
    {'day': 'Mon', 'users': 5},
    {'day': 'Tue', 'users': 8},
    {'day': 'Wed', 'users': 12},
    {'day': 'Thu', 'users': 6},
    {'day': 'Fri', 'users': 15},
    {'day': 'Sat', 'users': 10},
    {'day': 'Sun', 'users': 7},
  ].obs;

  // Discussions - All Users
  final RxList<DiscussionInfoModel> discussions = <DiscussionInfoModel>[].obs;

  // Users by Device
  final RxInt desktopUsers = 0.obs;
  final RxInt mobileUsers = 0.obs;

  // Real-time subscriptions
  StreamSubscription<DatabaseEvent>? _usersSubscription;
  StreamSubscription<DatabaseEvent>? _topicsSubscription;
  StreamSubscription<DatabaseEvent>? _testsSubscription;
  StreamSubscription<DatabaseEvent>? _questionsSubscription;

  @override
  void onInit() {
    super.onInit();
    // Wait for Firebase to initialize
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Future.delayed(Duration(milliseconds: 1500), () {
        setupRealtimeListeners();
        if (!_isLoadingData) {
          loadDashboardData();
        }
      });
    });
  }

  @override
  void onClose() {
    _usersSubscription?.cancel();
    _topicsSubscription?.cancel();
    _testsSubscription?.cancel();
    _questionsSubscription?.cancel();
    super.onClose();
  }

  // Setup real-time listeners
  void setupRealtimeListeners() {
    if (!isFirebaseAvailable) return;

    try {
      final ref = databaseRef;
      if (ref == null) return;

      // Users count listener
      _usersSubscription?.cancel();
      _usersSubscription = ref.child('users').onValue.listen((event) {
        if (event.snapshot.exists) {
          final data = event.snapshot.value;
          if (data is Map) {
            final count = data.length;
            if (analytics.isNotEmpty && analytics[0].count != count) {
              analytics[0] = analytics[0].copyWith(count: count);
              analytics.refresh();
              update();
            }
            _updateDiscussionsFromUsers(data);
            _updateDeviceStats(data);
          }
        }
      });

      // Topics count listener
      _topicsSubscription?.cancel();
      _topicsSubscription = ref.child('topics').onValue.listen((event) {
        if (event.snapshot.exists) {
          final data = event.snapshot.value;
          if (data is Map && analytics.length > 1) {
            final count = data.length;
            if (analytics[1].count != count) {
              analytics[1] = analytics[1].copyWith(count: count);
              analytics.refresh();
              update();
            }
          }
        }
      });

      // Tests count listener
      _testsSubscription?.cancel();
      _testsSubscription = ref.child('tests').onValue.listen((event) {
        if (event.snapshot.exists) {
          final data = event.snapshot.value;
          if (data is Map && analytics.length > 2) {
            final count = data.length;
            if (analytics[2].count != count) {
              analytics[2] = analytics[2].copyWith(count: count);
              analytics.refresh();
              update();
            }
          }
        }
      });

      // Questions count listener
      _questionsSubscription?.cancel();
      _questionsSubscription = ref.child('questions').onValue.listen((event) {
        if (event.snapshot.exists) {
          final data = event.snapshot.value;
          if (data is Map && analytics.length > 3) {
            final count = data.length;
            if (analytics[3].count != count) {
              analytics[3] = analytics[3].copyWith(count: count);
              analytics.refresh();
              update();
            }
          }
        }
      });
    } catch (e) {
      print('Error setting up real-time listeners: $e');
    }
  }

  // Update discussions from users data
  void _updateDiscussionsFromUsers(Map<dynamic, dynamic> usersData) {
    try {
      final List<DiscussionInfoModel> usersList = [];
      
      usersData.entries.forEach((entry) {
        try {
          final userData = entry.value;
          if (userData is Map) {
            final userMap = Map<String, dynamic>.from(userData);
            final userName = userMap['userName']?.toString() ?? 'User';
            final userAvatar = userMap['userAvatar']?.toString() ?? 
                             userMap['profileImage']?.toString() ?? 
                             userMap['photoURL']?.toString() ?? '';
            final timestamp = userMap['lastUpdated'] ?? userMap['createdAt'];
            
            String dateStr = 'Recently';
            if (timestamp != null) {
              final date = DateTime.fromMillisecondsSinceEpoch(
                timestamp is int ? timestamp : int.tryParse(timestamp.toString()) ?? 0
              );
              dateStr = '${_getMonthName(date.month)} ${date.day}, ${date.year}';
            }

            usersList.add(DiscussionInfoModel(
              name: userName,
              imageSrc: userAvatar,
              date: dateStr,
            ));
          }
        } catch (e) {
          print('Error processing user for discussions: $e');
        }
      });

      // Sort by timestamp (newest first) - we'll keep the original order from Firebase
      discussions.value = usersList;
      discussions.refresh();
    } catch (e) {
      print('Error updating discussions: $e');
    }
  }

  String _getMonthName(int month) {
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return months[month - 1];
  }

  // Update device stats from users
  void _updateDeviceStats(Map<dynamic, dynamic> usersData) {
    try {
      int desktop = 0;
      int mobile = 0;

      usersData.entries.forEach((entry) {
        final userData = entry.value;
        if (userData is Map) {
          if (userData.containsKey('fcmToken') && userData['fcmToken'] != null) {
            mobile++;
          } else {
            desktop++;
          }
        }
      });

      desktopUsers.value = desktop;
      mobileUsers.value = mobile;
      desktopUsers.refresh();
      mobileUsers.refresh();
    } catch (e) {
      print('Error updating device stats: $e');
    }
  }

  /// Load all dashboard data from Firebase
  Future<void> loadDashboardData() async {
    // Prevent duplicate calls
    if (_isLoadingData) {
      return;
    }
    
    // Wait a bit for Firebase to initialize
    if (Firebase.apps.isEmpty) {
      await Future.delayed(Duration(milliseconds: 1000));
    }
    
    // Initialize database reference if needed
    if (_databaseRef == null) {
      try {
        if (Firebase.apps.isNotEmpty) {
          _databaseRef = FirebaseDatabase.instance.ref();
        }
      } catch (e) {
        print('Error initializing database reference: $e');
      }
    }
    
    if (!isFirebaseAvailable) {
      return;
    }

    try {
      _isLoadingData = true;
      isLoading.value = true;
      
      // Load all data in parallel
      await Future.wait([
        loadUsersCount(),
        loadTopicsCount(),
        loadTestsCount(),
        loadQuestionsCount(),
        loadUsersChartData(),
      ]);
    } catch (e) {
      print('Error loading dashboard data: $e');
    } finally {
      _isLoadingData = false;
      isLoading.value = false;
    }
  }

  /// Load total users count
  Future<void> loadUsersCount() async {
    if (!isFirebaseAvailable) return;
    
    try {
      final ref = databaseRef;
      if (ref == null) return;
      
      final snapshot = await ref.child('users').get();
      int count = 0;
      
      if (snapshot.exists) {
        final data = snapshot.value;
        if (data is Map) {
          count = data.length;
          // Also update discussions and device stats
          _updateDiscussionsFromUsers(data);
          _updateDeviceStats(data);
        }
      }
      
      // Update analytics[0] - Total Users
      if (analytics.isNotEmpty) {
        analytics[0] = analytics[0].copyWith(count: count);
        analytics.refresh();
        update();
      }
    } catch (e) {
      print('Error loading users count: $e');
    }
  }

  /// Load total topics count
  Future<void> loadTopicsCount() async {
    if (!isFirebaseAvailable) return;
    
    try {
      final ref = databaseRef;
      if (ref == null) return;
      
      final snapshot = await ref.child('topics').get();
      int count = 0;
      
      if (snapshot.exists) {
        final data = snapshot.value;
        if (data is Map) {
          count = data.length;
        }
      }
      
      // Update analytics[1] - Total Topics
      if (analytics.length > 1) {
        analytics[1] = analytics[1].copyWith(count: count);
        analytics.refresh();
        update();
      }
    } catch (e) {
      print('Error loading topics count: $e');
    }
  }

  /// Load total tests count
  Future<void> loadTestsCount() async {
    if (!isFirebaseAvailable) return;
    
    try {
      final ref = databaseRef;
      if (ref == null) return;
      
      final snapshot = await ref.child('tests').get();
      int count = 0;
      
      if (snapshot.exists) {
        final data = snapshot.value;
        if (data is Map) {
          count = data.length;
        }
      }
      
      // Update analytics[2] - Total Tests
      if (analytics.length > 2) {
        analytics[2] = analytics[2].copyWith(count: count);
        analytics.refresh();
        update();
      }
    } catch (e) {
      print('Error loading tests count: $e');
    }
  }

  /// Load total questions count
  Future<void> loadQuestionsCount() async {
    if (!isFirebaseAvailable) return;
    
    try {
      final ref = databaseRef;
      if (ref == null) return;
      
      final snapshot = await ref.child('questions').get();
      int count = 0;
      
      if (snapshot.exists) {
        final data = snapshot.value;
        if (data is Map) {
          count = data.length;
        }
      }
      
      // Update analytics[3] - Total Questions
      if (analytics.length > 3) {
        analytics[3] = analytics[3].copyWith(count: count);
        analytics.refresh();
        update();
      }
    } catch (e) {
      print('Error loading questions count: $e');
    }
  }

  /// Load users chart data (last 7 days)
  Future<void> loadUsersChartData() async {
    if (!isFirebaseAvailable) return;
    
    try {
      final snapshot = await databaseRef!.child('users').get();
      
      if (!snapshot.exists) {
        usersChartData.clear();
        return;
      }

      final data = snapshot.value as Map<dynamic, dynamic>?;
      if (data == null) {
        usersChartData.clear();
        return;
      }

      // Get last 7 days
      final now = DateTime.now();
      final last7Days = List.generate(7, (index) {
        final date = now.subtract(Duration(days: 6 - index));
        return DateTime(date.year, date.month, date.day);
      });

      // Count users by registration date
      final Map<DateTime, int> usersByDate = {};
      
      for (var entry in data.entries) {
        final userData = entry.value;
        if (userData is Map) {
          // Try to get registration date
          final timestamp = userData['lastUpdated'] ?? userData['createdAt'];
          if (timestamp != null) {
            final date = DateTime.fromMillisecondsSinceEpoch(
              timestamp is int ? timestamp : int.tryParse(timestamp.toString()) ?? 0
            );
            final dayStart = DateTime(date.year, date.month, date.day);
            
            if (last7Days.contains(dayStart)) {
              usersByDate[dayStart] = (usersByDate[dayStart] ?? 0) + 1;
            }
          }
        }
      }

      // Create chart data
      usersChartData.value = last7Days.map((date) {
        final dayName = _getDayName(date.weekday);
        final count = usersByDate[date] ?? 0;
        return {
          'day': dayName,
          'users': count,
        };
      }).toList();
      
      usersChartData.refresh();
      update(); // Notify GetBuilder (if used)
    } catch (e) {
      print('Error loading users chart data: $e');
    }
  }

  String _getDayName(int weekday) {
    switch (weekday) {
      case 1: return 'Mon';
      case 2: return 'Tue';
      case 3: return 'Wed';
      case 4: return 'Thu';
      case 5: return 'Fri';
      case 6: return 'Sat';
      case 7: return 'Sun';
      default: return 'Day';
    }
  }

  /// Refresh dashboard data
  Future<void> refresh() async {
    await loadDashboardData();
  }
}

