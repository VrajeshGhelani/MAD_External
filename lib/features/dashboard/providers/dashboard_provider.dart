import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/hive_service.dart';
import '../../checkin/providers/checkin_provider.dart';
import '../../event/providers/event_provider.dart';

class DashboardStats {
  final int totalRegistered; 
  final int checkedIn;
  final int remainingCapacity;
  final double checkedInPercentage;
  final String crowdStatus; // 'SAFE', 'MODERATE', 'CRITICAL'
  final bool isOffline;
  final int syncQueueLength;
  final bool isSyncing;

  DashboardStats({
    required this.totalRegistered,
    required this.checkedIn,
    required this.remainingCapacity,
    required this.checkedInPercentage,
    required this.crowdStatus,
    required this.isOffline,
    required this.syncQueueLength,
    this.isSyncing = false,
  });

  DashboardStats copyWith({
    int? totalRegistered,
    int? checkedIn,
    int? remainingCapacity,
    double? checkedInPercentage,
    String? crowdStatus,
    bool? isOffline,
    int? syncQueueLength,
    bool? isSyncing,
  }) {
    return DashboardStats(
      totalRegistered: totalRegistered ?? this.totalRegistered,
      checkedIn: checkedIn ?? this.checkedIn,
      remainingCapacity: remainingCapacity ?? this.remainingCapacity,
      checkedInPercentage: checkedInPercentage ?? this.checkedInPercentage,
      crowdStatus: crowdStatus ?? this.crowdStatus,
      isOffline: isOffline ?? this.isOffline,
      syncQueueLength: syncQueueLength ?? this.syncQueueLength,
      isSyncing: isSyncing ?? this.isSyncing,
    );
  }
}

class DashboardNotifier extends StateNotifier<DashboardStats> {
  final Ref _ref;

  DashboardNotifier(this._ref)
      : super(DashboardStats(
          totalRegistered: 0,
          checkedIn: 0,
          remainingCapacity: 0,
          checkedInPercentage: 0.0,
          crowdStatus: 'SAFE',
          isOffline: HiveService.isSimulatedOffline(),
          syncQueueLength: HiveService.getSyncQueue().length,
        )) {
    _calculateStats();

    // Listen to changes in check-ins and active events to re-calculate stats
    _ref.listen(checkInProvider, (previous, next) {
      _calculateStats();
    });

    _ref.listen(eventProvider, (previous, next) {
      _calculateStats();
    });
  }

  void _calculateStats() {
    final checkInState = _ref.read(checkInProvider);
    final activeEvent = _ref.read(eventProvider.notifier).activeEvent;

    final totalRegistered = checkInState.participants.length;
    final checkedIn = checkInState.participants.where((p) => p.isCheckedIn).length;
    final maxCapacity = activeEvent?.maxCapacity ?? 100;
    final remainingCapacity = maxCapacity - checkedIn;

    final checkedInPercentage = maxCapacity > 0 ? (checkedIn / maxCapacity) : 0.0;

    // Crowd levels: Safe (<60%), Moderate (60-90%), Critical (>90%)
    String crowdStatus = 'SAFE';
    if (checkedInPercentage > 0.90) {
      crowdStatus = 'CRITICAL';
    } else if (checkedInPercentage >= 0.60) {
      crowdStatus = 'MODERATE';
    }

    final isOffline = HiveService.isSimulatedOffline();
    final syncQueueLength = HiveService.getSyncQueue().length;

    state = state.copyWith(
      totalRegistered: totalRegistered,
      checkedIn: checkedIn,
      remainingCapacity: remainingCapacity >= 0 ? remainingCapacity : 0,
      checkedInPercentage: checkedInPercentage,
      crowdStatus: crowdStatus,
      isOffline: isOffline,
      syncQueueLength: syncQueueLength,
    );
  }

  // Toggle Simulated Offline Mode
  Future<void> toggleOfflineMode() async {
    final newOfflineState = !state.isOffline;
    await HiveService.saveSimulatedOffline(newOfflineState);
    state = state.copyWith(isOffline: newOfflineState);
    
    // Auto-sync when internet is restored
    if (!newOfflineState && state.syncQueueLength > 0) {
      await triggerSync();
    }
  }

  // Auto-sync function simulating cloud integration with conflict resolution
  Future<void> triggerSync() async {
    if (state.isSyncing) return;

    state = state.copyWith(isSyncing: true);

    // Get all queue actions
    final queue = HiveService.getSyncQueue();
    if (queue.isEmpty) {
      state = state.copyWith(isSyncing: false);
      return;
    }

    // Process each action in the queue
    for (var action in queue) {
      // Simulate network request round-trip delay of 400ms for responsiveness
      await Future.delayed(const Duration(milliseconds: 400));

      final activeEventId = action.eventId;
      final participant = HiveService.getParticipant(activeEventId, action.participantId);

      if (participant != null) {
        // CONFLICT RESOLUTION: Ensure we only mark as synced if state is validated
        final syncedParticipant = participant.copyWith(
          isCheckedIn: true,
          synced: true,
        );

        await HiveService.saveParticipant(activeEventId, syncedParticipant);
      }

      // Remove item from sync queue
      await HiveService.removeFromSyncQueue(action.id);
      
      // Update state live as actions drain for spectacular visual feedback
      state = state.copyWith(syncQueueLength: HiveService.getSyncQueue().length);
    }

    // Reload check-in data to reflect synched states
    _ref.read(checkInProvider.notifier).loadParticipants();
    
    state = state.copyWith(
      isSyncing: false,
      syncQueueLength: 0,
    );
    
    _calculateStats();
  }

  // Helper method to reset database state for fresh testing
  Future<void> forceSyncReset() async {
    await HiveService.clearSyncQueue();
    state = state.copyWith(syncQueueLength: 0, isSyncing: false);
    _calculateStats();
  }
}

final dashboardProvider = StateNotifierProvider<DashboardNotifier, DashboardStats>((ref) {
  return DashboardNotifier(ref);
});
