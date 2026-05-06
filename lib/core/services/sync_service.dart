import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../database/hive_service.dart';
import '../../features/checkin/models/checkin_model.dart';
import 'firestore_service.dart';
import 'connectivity_service.dart';

class SyncService {
  final FirestoreService _firestoreService = FirestoreService();
  final ConnectivityService _connectivityService = ConnectivityService();
  bool _isSyncing = false;

  /// Starts listening to connectivity transitions to trigger auto-sync on reconnect.
  void startAutoSyncListener() {
    _connectivityService.onConnectivityChanged.listen((isOnline) {
      if (isOnline) {
        triggerSync();
      }
    });
  }

  /// Loops through local Hive check-ins and uploads unsynced items to Cloud Firestore.
  Future<void> triggerSync() async {
    if (_isSyncing) return;
    
    final isOnline = await _connectivityService.isOnline();
    if (!isOnline) return;

    _isSyncing = true;
    try {
      final localCheckIns = HiveService.getAllCheckIns();
      final unsyncedCheckIns = localCheckIns.where((c) => !c.isSynced).toList();

      for (var checkIn in unsyncedCheckIns) {
        try {
          // Upload to Firestore
          await _firestoreService.uploadCheckIn(checkIn);
          
          // Mark as synced locally
          final updated = checkIn.copyWith(isSynced: true);
          await HiveService.saveCheckIn(updated);
        } catch (e) {
          // Keep loop running but log error for specific item
          print('Failed to sync check-in ${checkIn.id}: $e');
        }
      }
    } finally {
      _isSyncing = false;
    }
  }

  /// Processes a new check-in. It first stores it in Hive, then immediately uploads if online.
  Future<void> processCheckIn(String id, String name) async {
    final checkIn = CheckInModel(
      id: id,
      name: name,
      timestamp: DateTime.now(),
      isSynced: false,
    );

    // 1. Save in Hive first (Offline-First)
    await HiveService.saveCheckIn(checkIn);

    // 2. Try to sync immediately if online
    final isOnline = await _connectivityService.isOnline();
    if (isOnline) {
      try {
        await _firestoreService.uploadCheckIn(checkIn);
        final updated = checkIn.copyWith(isSynced: true);
        await HiveService.saveCheckIn(updated);
      } catch (e) {
        print('Immediate Firestore sync failed, left as unsynced in Hive: $e');
      }
    }
  }
}

final syncServiceProvider = Provider<SyncService>((ref) {
  final service = SyncService();
  service.startAutoSyncListener(); // Initialize network change listener
  return service;
});
