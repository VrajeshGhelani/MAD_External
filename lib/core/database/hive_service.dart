import 'package:hive_flutter/hive_flutter.dart';
import 'package:uuid/uuid.dart';
import '../../features/event/models/event_model.dart';
import '../../features/checkin/models/participant_model.dart';
import '../../features/checkin/models/sync_model.dart';
import '../../features/checkin/models/checkin_model.dart';

class HiveService {
  static const String eventsBoxName = 'events_box';
  static const String participantsBoxName = 'participants_box';
  static const String syncQueueBoxName = 'sync_queue_box';
  static const String settingsBoxName = 'settings_box';
  static const String checkInsBoxName = 'checkins_box';

  static late Box _eventsBox;
  static late Box _participantsBox;
  static late Box _syncQueueBox;
  static late Box _settingsBox;
  static late Box _checkInsBox;

  // Initialize Hive
  static Future<void> init() async {
    await Hive.initFlutter();
    
    _eventsBox = await Hive.openBox(eventsBoxName);
    _participantsBox = await Hive.openBox(participantsBoxName);
    _syncQueueBox = await Hive.openBox(syncQueueBoxName);
    _settingsBox = await Hive.openBox(settingsBoxName);
    _checkInsBox = await Hive.openBox(checkInsBoxName);

    // Load initial dummy data if boxes are completely empty
    await _loadInitialDummyData();
  }

  // --- SETTINGS INTERFACES ---
  static Future<void> saveSelectedEventId(String eventId) async {
    await _settingsBox.put('selected_event_id', eventId);
  }

  static String? getSelectedEventId() {
    return _settingsBox.get('selected_event_id') as String?;
  }

  static Future<void> saveSimulatedOffline(bool isOffline) async {
    await _settingsBox.put('simulated_offline', isOffline);
  }

  static bool isSimulatedOffline() {
    return _settingsBox.get('simulated_offline', defaultValue: false) as bool;
  }

  static Future<void> saveThemeMode(String themeMode) async {
    await _settingsBox.put('theme_mode', themeMode);
  }

  static String getThemeMode() {
    return _settingsBox.get('theme_mode', defaultValue: 'system') as String;
  }

  // --- EVENTS INTERFACES ---
  static List<EventModel> getAllEvents() {
    return _eventsBox.values.map((map) {
      return EventModel.fromMap(Map<dynamic, dynamic>.from(map as Map));
    }).toList();
  }

  static Future<void> saveEvent(EventModel event) async {
    await _eventsBox.put(event.id, event.toMap());
  }

  static Future<void> deleteEvent(String eventId) async {
    await _eventsBox.delete(eventId);
    // Delete all participants associated with this event
    final keysToDelete = _participantsBox.keys.where((key) => (key as String).startsWith('${eventId}_')).toList();
    await _participantsBox.deleteAll(keysToDelete);
  }

  // --- PARTICIPANTS INTERFACES ---
  static List<ParticipantModel> getParticipantsForEvent(String eventId) {
    return _participantsBox.keys
        .where((key) => (key as String).startsWith('${eventId}_'))
        .map((key) {
          final map = _participantsBox.get(key);
          return ParticipantModel.fromMap(Map<dynamic, dynamic>.from(map as Map));
        }).toList();
  }

  static ParticipantModel? getParticipant(String eventId, String participantId) {
    final key = '${eventId}_$participantId';
    final map = _participantsBox.get(key);
    if (map == null) return null;
    return ParticipantModel.fromMap(Map<dynamic, dynamic>.from(map as Map));
  }

  static Future<void> saveParticipant(String eventId, ParticipantModel participant) async {
    final key = '${eventId}_${participant.id}';
    await _participantsBox.put(key, participant.toMap());
  }

  static Future<void> deleteParticipant(String eventId, String participantId) async {
    final key = '${eventId}_$participantId';
    await _participantsBox.delete(key);
  }

  // --- SYNC QUEUE INTERFACES ---
  static List<SyncModel> getSyncQueue() {
    return _syncQueueBox.values.map((map) {
      return SyncModel.fromMap(Map<dynamic, dynamic>.from(map as Map));
    }).toList();
  }

  static Future<void> addToSyncQueue(SyncModel syncAction) async {
    // Prevent duplicate sync actions for the same participant and actionType in the active queue
    final existingActions = getSyncQueue();
    final isDuplicate = existingActions.any((action) =>
        action.eventId == syncAction.eventId &&
        action.participantId == syncAction.participantId &&
        action.actionType == syncAction.actionType);

    if (!isDuplicate) {
      await _syncQueueBox.put(syncAction.id, syncAction.toMap());
    }
  }

  static Future<void> removeFromSyncQueue(String syncId) async {
    await _syncQueueBox.delete(syncId);
  }

  static Future<void> clearSyncQueue() async {
    await _syncQueueBox.clear();
  }

  // --- CHECKINS INTERFACES ---
  static List<CheckInModel> getAllCheckIns() {
    return _checkInsBox.values.map((map) {
      return CheckInModel.fromMap(Map<dynamic, dynamic>.from(map as Map));
    }).toList();
  }

  static Future<void> saveCheckIn(CheckInModel checkIn) async {
    await _checkInsBox.put(checkIn.id, checkIn.toMap());
  }

  static Future<void> saveCheckIns(List<CheckInModel> checkIns) async {
    for (var c in checkIns) {
      await saveCheckIn(c);
    }
  }

  // --- DUMMY DATA INITIALIZER ---
  static Future<void> _loadInitialDummyData() async {
    if (_eventsBox.isEmpty) {
      final uuid = const Uuid();
      
      // Create Event 1
      final event1Id = uuid.v4();
      final event1 = EventModel(
        id: event1Id,
        name: 'Google I/O Extended 2026',
        dateTime: DateTime.now().add(const Duration(days: 1, hours: 4)),
        maxCapacity: 100,
      );
      await saveEvent(event1);
      await saveSelectedEventId(event1Id);

      // Create Event 2
      final event2Id = uuid.v4();
      final event2 = EventModel(
        id: event2Id,
        name: 'Flutter Global Summit 2026',
        dateTime: DateTime.now().add(const Duration(days: 15)),
        maxCapacity: 30,
      );
      await saveEvent(event2);

      // Add Dummy Participants for Event 1
      final List<ParticipantModel> dummyParticipantsEvent1 = [
        ParticipantModel(id: 'VIP-1001', name: 'Alex Rivera', email: 'alex.rivera@gmail.com', ticketType: 'VIP', isCheckedIn: false),
        ParticipantModel(id: 'VIP-1002', name: 'Sophia Chen', email: 'sophia.chen@tech.io', ticketType: 'VIP', isCheckedIn: false),
        ParticipantModel(id: 'REG-2001', name: 'Marcus Sterling', email: 'marcus.s@outlook.com', ticketType: 'Regular', isCheckedIn: false),
        ParticipantModel(id: 'REG-2002', name: 'Elena Rostova', email: 'elena.r@agency.com', ticketType: 'Regular', isCheckedIn: false),
        ParticipantModel(id: 'REG-2003', name: 'David Kim', email: 'david.kim@design.co', ticketType: 'Regular', isCheckedIn: false),
        ParticipantModel(id: 'REG-2004', name: 'Aisha Bello', email: 'aisha.b@capital.net', ticketType: 'Regular', isCheckedIn: false),
        ParticipantModel(id: 'REG-2005', name: 'Liam Gallagher', email: 'liam.g@music.com', ticketType: 'Regular', isCheckedIn: false),
        ParticipantModel(id: 'STF-3001', name: 'Sarah Connor', email: 'sarah.c@cyberdyne.org', ticketType: 'Staff', isCheckedIn: true, checkInTimestamp: DateTime.now().subtract(const Duration(hours: 2)), synced: true),
        ParticipantModel(id: 'STF-3002', name: 'John Doe', email: 'john.doe@smartcheckin.com', ticketType: 'Staff', isCheckedIn: true, checkInTimestamp: DateTime.now().subtract(const Duration(hours: 1)), synced: true),
      ];

      for (var p in dummyParticipantsEvent1) {
        await saveParticipant(event1Id, p);
      }

      // Add Dummy Participants for Event 2
      final List<ParticipantModel> dummyParticipantsEvent2 = [
        ParticipantModel(id: 'VIP-5001', name: 'Emily Watson', email: 'emily.w@hollywood.com', ticketType: 'VIP', isCheckedIn: false),
        ParticipantModel(id: 'REG-6001', name: 'Nikhil Sharma', email: 'nikhil.sharma@startup.in', ticketType: 'Regular', isCheckedIn: false),
        ParticipantModel(id: 'REG-6002', name: 'Chloe Dubois', email: 'chloe.dubois@paris.fr', ticketType: 'Regular', isCheckedIn: false),
        ParticipantModel(id: 'STF-7001', name: 'Bruce Wayne', email: 'bruce@waynecorp.com', ticketType: 'Staff', isCheckedIn: true, checkInTimestamp: DateTime.now().subtract(const Duration(minutes: 30)), synced: true),
      ];

      for (var p in dummyParticipantsEvent2) {
        await saveParticipant(event2Id, p);
      }
    }
  }
}
