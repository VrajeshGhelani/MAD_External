import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/hive_service.dart';
import '../models/event_model.dart';
import 'package:uuid/uuid.dart';

class EventState {
  final List<EventModel> events;
  final String? activeEventId;

  EventState({
    required this.events,
    this.activeEventId,
  });

  EventState copyWith({
    List<EventModel>? events,
    String? activeEventId,
  }) {
    return EventState(
      events: events ?? this.events,
      activeEventId: activeEventId ?? this.activeEventId,
    );
  }
}

class EventNotifier extends StateNotifier<EventState> {
  EventNotifier() : super(EventState(events: [], activeEventId: null)) {
    _loadEvents();
  }

  void _loadEvents() {
    final events = HiveService.getAllEvents();
    final activeId = HiveService.getSelectedEventId() ?? (events.isNotEmpty ? events.first.id : null);
    
    if (activeId != null && HiveService.getSelectedEventId() == null) {
      HiveService.saveSelectedEventId(activeId);
    }
    
    state = EventState(events: events, activeEventId: activeId);
  }

  EventModel? get activeEvent {
    if (state.activeEventId == null) return null;
    return state.events.firstWhere((e) => e.id == state.activeEventId);
  }

  Future<void> setActiveEvent(String eventId) async {
    await HiveService.saveSelectedEventId(eventId);
    state = state.copyWith(activeEventId: eventId);
  }

  Future<void> createEvent(String name, DateTime dateTime, int maxCapacity) async {
    final id = const Uuid().v4();
    final newEvent = EventModel(
      id: id,
      name: name,
      dateTime: dateTime,
      maxCapacity: maxCapacity,
    );
    await HiveService.saveEvent(newEvent);
    
    final updatedEvents = HiveService.getAllEvents();
    state = state.copyWith(
      events: updatedEvents,
      activeEventId: state.activeEventId ?? id, // Auto-select if first event
    );
    
    if (state.activeEventId == id) {
      await HiveService.saveSelectedEventId(id);
    }
  }

  Future<void> updateEvent(EventModel updatedEvent) async {
    await HiveService.saveEvent(updatedEvent);
    final updatedEvents = HiveService.getAllEvents();
    state = state.copyWith(events: updatedEvents);
  }

  Future<void> deleteEvent(String eventId) async {
    await HiveService.deleteEvent(eventId);
    final updatedEvents = HiveService.getAllEvents();
    
    String? newActiveId = state.activeEventId;
    if (state.activeEventId == eventId) {
      newActiveId = updatedEvents.isNotEmpty ? updatedEvents.first.id : null;
      if (newActiveId != null) {
        await HiveService.saveSelectedEventId(newActiveId);
      }
    }
    
    state = EventState(events: updatedEvents, activeEventId: newActiveId);
  }
}

final eventProvider = StateNotifierProvider<EventNotifier, EventState>((ref) {
  return EventNotifier();
});
