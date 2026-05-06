import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../../core/database/hive_service.dart';
import '../../event/providers/event_provider.dart';
import '../models/participant_model.dart';
import '../models/sync_model.dart';
import '../../../core/services/sync_service.dart';

enum CheckInStatus { none, success, duplicate, invalid, overCapacity }

class CheckInFeedback {
  final CheckInStatus status;
  final String message;
  final ParticipantModel? participant;

  CheckInFeedback({
    required this.status,
    required this.message,
    this.participant,
  });
}

class CheckInState {
  final List<ParticipantModel> participants;
  final String searchQuery;
  final String statusFilter; // 'ALL', 'CHECKED_IN', 'NOT_CHECKED_IN'
  final CheckInFeedback? lastFeedback;

  CheckInState({
    required this.participants,
    this.searchQuery = '',
    this.statusFilter = 'ALL',
    this.lastFeedback,
  });

  CheckInState copyWith({
    List<ParticipantModel>? participants,
    String? searchQuery,
    String? statusFilter,
    CheckInFeedback? lastFeedback,
  }) {
    return CheckInState(
      participants: participants ?? this.participants,
      searchQuery: searchQuery ?? this.searchQuery,
      statusFilter: statusFilter ?? this.statusFilter,
      lastFeedback: lastFeedback ?? this.lastFeedback,
    );
  }
}

class CheckInNotifier extends StateNotifier<CheckInState> {
  final Ref _ref;

  CheckInNotifier(this._ref) : super(CheckInState(participants: [])) {
    loadParticipants();
    
    // Refresh when the active event changes
    _ref.listen(eventProvider, (previous, next) {
      if (previous?.activeEventId != next.activeEventId) {
        loadParticipants();
      }
    });
  }

  void loadParticipants() {
    final activeEventId = _ref.read(eventProvider).activeEventId;
    if (activeEventId == null) {
      state = CheckInState(participants: []);
      return;
    }
    final list = HiveService.getParticipantsForEvent(activeEventId);
    state = CheckInState(
      participants: list,
      searchQuery: state.searchQuery,
      statusFilter: state.statusFilter,
    );
  }

  void setSearchQuery(String query) {
    state = state.copyWith(searchQuery: query);
  }

  void setFilter(String filter) {
    state = state.copyWith(statusFilter: filter);
  }

  List<ParticipantModel> get filteredParticipants {
    return state.participants.where((p) {
      // Filter by search query
      final matchesQuery = p.id.toLowerCase().contains(state.searchQuery.toLowerCase()) ||
          p.name.toLowerCase().contains(state.searchQuery.toLowerCase()) ||
          p.email.toLowerCase().contains(state.searchQuery.toLowerCase());

      // Filter by status
      if (state.statusFilter == 'CHECKED_IN') {
        return matchesQuery && p.isCheckedIn;
      } else if (state.statusFilter == 'NOT_CHECKED_IN') {
        return matchesQuery && !p.isCheckedIn;
      }
      return matchesQuery;
    }).toList();
  }

  // CORE CHECK-IN FUNCTION: Supports both QR Scanner and Manual entry
  Future<CheckInFeedback> processCheckIn(String inputId) async {
    final activeEvent = _ref.read(eventProvider.notifier).activeEvent;
    if (activeEvent == null) {
      return CheckInFeedback(status: CheckInStatus.invalid, message: 'No active event selected.');
    }

    final trimmedId = inputId.trim();
    final p = state.participants.firstWhere(
      (participant) => participant.id.toLowerCase() == trimmedId.toLowerCase() || participant.name.toLowerCase() == trimmedId.toLowerCase(),
      orElse: () => ParticipantModel(id: '', name: '', email: '', ticketType: '', isCheckedIn: false),
    );

    // Provide haptic feedback for user confirmation on scan
    await HapticFeedback.mediumImpact();

    // 1. Validation - Invalid Participant ID / Code
    if (p.id.isEmpty) {
      _triggerSoundFeedback(false);
      final feedback = CheckInFeedback(
        status: CheckInStatus.invalid,
        message: 'Invalid code: "$trimmedId" does not match any registered participant.',
      );
      state = state.copyWith(lastFeedback: feedback);
      return feedback;
    }

    // 2. Validation - Duplicate Check-in
    if (p.isCheckedIn) {
      _triggerSoundFeedback(false);
      final feedback = CheckInFeedback(
        status: CheckInStatus.duplicate,
        message: 'Duplicate entry: "${p.name}" is already checked in.',
        participant: p,
      );
      state = state.copyWith(lastFeedback: feedback);
      return feedback;
    }

    // 3. Validation - Capacity Check
    final checkedInCount = state.participants.where((part) => part.isCheckedIn).length;
    if (checkedInCount >= activeEvent.maxCapacity) {
      _triggerSoundFeedback(false);
      final feedback = CheckInFeedback(
        status: CheckInStatus.overCapacity,
        message: 'Entry Denied: Capacity limit (${activeEvent.maxCapacity}) has been reached.',
        participant: p,
      );
      state = state.copyWith(lastFeedback: feedback);
      return feedback;
    }

    // 4. Success Check-in Logic
    _triggerSoundFeedback(true);
    
    final isOffline = HiveService.isSimulatedOffline();
    final updatedParticipant = p.copyWith(
      isCheckedIn: true,
      checkInTimestamp: DateTime.now(),
      synced: !isOffline, // If offline, set synced to false
    );

    // Store in Hive
    await HiveService.saveParticipant(activeEvent.id, updatedParticipant);

    // If offline, add action to sync queue
    if (isOffline) {
      final syncAction = SyncModel(
        id: const Uuid().v4(),
        eventId: activeEvent.id,
        participantId: p.id,
        isCheckedIn: true,
        timestamp: DateTime.now(),
      );
      await HiveService.addToSyncQueue(syncAction);
    }

    // Reload state
    loadParticipants();

    // Trigger Firestore Sync Service Process
    await _ref.read(syncServiceProvider).processCheckIn(updatedParticipant.id, updatedParticipant.name);

    final feedback = CheckInFeedback(
      status: CheckInStatus.success,
      message: 'Successfully checked in: ${p.name} (${p.ticketType})',
      participant: updatedParticipant,
    );
    state = state.copyWith(lastFeedback: feedback);
    return feedback;
  }

  // Register a brand new participant manually in the app
  Future<void> registerNewParticipant(String id, String name, String email, String ticketType) async {
    final activeEventId = _ref.read(eventProvider).activeEventId;
    if (activeEventId == null) return;

    final newParticipant = ParticipantModel(
      id: id.toUpperCase().trim(),
      name: name.trim(),
      email: email.trim(),
      ticketType: ticketType,
      isCheckedIn: false,
    );

    await HiveService.saveParticipant(activeEventId, newParticipant);
    loadParticipants();
  }

  void clearFeedback() {
    state = state.copyWith(lastFeedback: null);
  }

  void _triggerSoundFeedback(bool isSuccess) {
    if (isSuccess) {
      SystemSound.play(SystemSoundType.click);
    } else {
      // Double click or haptic for alert/warning
      HapticFeedback.vibrate();
    }
  }
}

final checkInProvider = StateNotifierProvider<CheckInNotifier, CheckInState>((ref) {
  return CheckInNotifier(ref);
});
