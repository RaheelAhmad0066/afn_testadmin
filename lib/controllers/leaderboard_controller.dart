import 'dart:async';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:get/get.dart';
import '../models/leaderboard_model.dart';

class LeaderboardController extends GetxController {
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

  final RxList<LeaderboardModel> leaderboard = <LeaderboardModel>[].obs;
  final RxBool isLoading = false.obs;
  StreamSubscription<DatabaseEvent>? _leaderboardSubscription;

  @override
  void onInit() {
    super.onInit();
    // Wait for Firebase to initialize, then setup listener
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Future.delayed(Duration(milliseconds: 1000), () {
        setupRealtimeListener();
      });
    });
  }

  @override
  void onClose() {
    _leaderboardSubscription?.cancel();
    super.onClose();
  }

  List<LeaderboardModel> get currentLeaderboard {
    return leaderboard;
  }

  List<LeaderboardModel> get topThree {
    final list = currentLeaderboard.take(3).toList();
    if (list.isEmpty) return [];
    if (list.length == 1) return [list[0]];
    if (list.length == 2) return [list[1], list[0]];
    return [list[1], list[0], list[2]];
  }

  Future<void> loadLeaderboard() async {
    // Wait a bit for Firebase to initialize
    if (Firebase.apps.isEmpty) {
      await Future.delayed(Duration(milliseconds: 500));
    }
    
    if (!isFirebaseAvailable) {
      print('Firebase not available for leaderboard');
      isLoading.value = false;
      return;
    }
    
    try {
      isLoading.value = true;
      
      final ref = databaseRef;
      if (ref == null) {
        print('Database reference is null');
        leaderboard.clear();
        isLoading.value = false;
        return;
      }
      
      print('Loading leaderboard from Firebase...');
      final snapshot = await ref.child('leaderboard').child('allTime').get();
      
      print('Snapshot exists: ${snapshot.exists}');
      
      if (snapshot.exists) {
        final snapshotValue = snapshot.value;
        print('Snapshot value type: ${snapshotValue.runtimeType}');
        
        if (snapshotValue is Map<dynamic, dynamic>) {
          print('Processing ${snapshotValue.length} users...');
          
          leaderboard.value = snapshotValue.entries.map((entry) {
            try {
              final userData = entry.value;
              final userId = entry.key.toString();
              
              print('Processing user: $userId');
              
              // Handle both Map and dynamic types
              Map<String, dynamic> userMap;
              if (userData is Map) {
                userMap = Map<String, dynamic>.from(userData);
              } else {
                userMap = Map<String, dynamic>.from(userData as Map<dynamic, dynamic>);
              }
              
              return LeaderboardModel.fromJson(userMap, userId);
            } catch (e) {
              print('Error processing user ${entry.key}: $e');
              return null;
            }
          }).whereType<LeaderboardModel>().toList();
          
          print('Loaded ${leaderboard.length} users');
          
          // Sort by total points (descending)
          leaderboard.sort((a, b) => b.totalPoints.compareTo(a.totalPoints));
          
          print('Leaderboard sorted. Top user: ${leaderboard.isNotEmpty ? leaderboard[0].userName : "None"}');
          
          // RxList automatically notifies Obx
          leaderboard.refresh();
        } else {
          print('Snapshot value is not a Map: ${snapshotValue.runtimeType}');
          leaderboard.clear();
          leaderboard.refresh();
        }
      } else {
        print('Snapshot does not exist');
        leaderboard.clear();
        leaderboard.refresh();
      }
      
    } catch (e, stackTrace) {
      print('Error loading leaderboard: $e');
      print('Stack trace: $stackTrace');
      leaderboard.clear();
      leaderboard.refresh();
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> refresh() async {
    await loadLeaderboard();
  }

  // Setup real-time listener for leaderboard
  void setupRealtimeListener() {
    print('=== Setting up real-time leaderboard listener ===');
    print('Firebase apps count: ${Firebase.apps.length}');
    print('isFirebaseAvailable: $isFirebaseAvailable');
    
    // First try to initialize database reference
    if (_databaseRef == null) {
      try {
        if (Firebase.apps.isNotEmpty) {
          _databaseRef = FirebaseDatabase.instance.ref();
          print('Database reference initialized');
        } else {
          print('Firebase apps is empty, waiting...');
          Future.delayed(Duration(seconds: 2), () {
            setupRealtimeListener();
          });
          return;
        }
      } catch (e) {
        print('Error initializing database reference: $e');
        Future.delayed(Duration(seconds: 2), () {
          setupRealtimeListener();
        });
        return;
      }
    }

    if (!isFirebaseAvailable) {
      print('Firebase not available for real-time leaderboard');
      // Try loading once anyway
      Future.delayed(Duration(milliseconds: 500), () {
        loadLeaderboard();
      });
      return;
    }

    try {
      final ref = databaseRef;
      if (ref == null) {
        print('Database reference is null for real-time listener');
        Future.delayed(Duration(milliseconds: 500), () {
          loadLeaderboard();
        });
        return;
      }

      print('Setting up real-time listener for leaderboard...');
      print('Path: leaderboard/allTime');
      
      // Cancel existing subscription if any
      _leaderboardSubscription?.cancel();
      
      // Set loading state
      isLoading.value = true;
      
      // Listen to real-time changes
      _leaderboardSubscription = ref
          .child('leaderboard')
          .child('allTime')
          .onValue
          .listen(
        (DatabaseEvent event) {
          print('✅ Real-time leaderboard update received');
          _processLeaderboardSnapshot(event.snapshot);
        },
        onError: (error) {
          print('❌ Error in real-time leaderboard listener: $error');
          isLoading.value = false;
          // Fallback to one-time load
          loadLeaderboard();
        },
        cancelOnError: false,
      );
      
      print('✅ Real-time listener set up successfully');
    } catch (e, stackTrace) {
      print('❌ Error setting up real-time listener: $e');
      print('Stack trace: $stackTrace');
      isLoading.value = false;
      // Fallback to one-time load
      loadLeaderboard();
    }
  }

  // Process snapshot from real-time listener
  void _processLeaderboardSnapshot(DataSnapshot snapshot) {
    try {
      print('Processing snapshot...');
      print('Snapshot exists: ${snapshot.exists}');
      
      if (!snapshot.exists) {
        print('⚠️ Snapshot does not exist at path: leaderboard/allTime');
        leaderboard.clear();
        leaderboard.refresh();
        isLoading.value = false;
        return;
      }

      final snapshotValue = snapshot.value;
      print('Snapshot value type: ${snapshotValue.runtimeType}');
      
      if (snapshotValue == null) {
        print('⚠️ Snapshot value is null');
        leaderboard.clear();
        leaderboard.refresh();
        isLoading.value = false;
        return;
      }
      
      if (snapshotValue is Map<dynamic, dynamic>) {
        print('✅ Processing ${snapshotValue.length} users from real-time update...');
        
        final List<LeaderboardModel> users = [];
        
        snapshotValue.entries.forEach((entry) {
          try {
            final userData = entry.value;
            final userId = entry.key.toString();
            
            print('Processing user: $userId');
            
            // Handle both Map and dynamic types
            Map<String, dynamic> userMap;
            if (userData is Map) {
              userMap = Map<String, dynamic>.from(userData);
            } else if (userData is Map<dynamic, dynamic>) {
              userMap = Map<String, dynamic>.from(userData);
            } else {
              print('⚠️ User data is not a Map: ${userData.runtimeType}');
              return;
            }
            
            print('User data: userName=${userMap['userName']}, totalPoints=${userMap['totalPoints']}');
            
            final model = LeaderboardModel.fromJson(userMap, userId);
            users.add(model);
          } catch (e, stackTrace) {
            print('❌ Error processing user ${entry.key}: $e');
            print('Stack trace: $stackTrace');
          }
        });
        
        print('✅ Loaded ${users.length} users from real-time update');
        
        // Sort by total points (descending)
        users.sort((a, b) => b.totalPoints.compareTo(a.totalPoints));
        
        leaderboard.value = users;
        leaderboard.refresh();
        
        print('✅ Leaderboard updated. Top user: ${leaderboard.isNotEmpty ? leaderboard[0].userName : "None"} (${leaderboard.isNotEmpty ? leaderboard[0].totalPoints : 0} pts)');
      } else {
        print('❌ Snapshot value is not a Map: ${snapshotValue.runtimeType}');
        print('Value: $snapshotValue');
        leaderboard.clear();
        leaderboard.refresh();
      }
      
      isLoading.value = false;
    } catch (e, stackTrace) {
      print('❌ Error processing real-time leaderboard snapshot: $e');
      print('Stack trace: $stackTrace');
      leaderboard.clear();
      leaderboard.refresh();
      isLoading.value = false;
    }
  }
}

