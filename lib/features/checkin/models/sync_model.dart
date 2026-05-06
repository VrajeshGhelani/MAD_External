class SyncModel {
  final String id;
  final String eventId;
  final String participantId;
  final bool isCheckedIn;
  final DateTime timestamp;
  final String actionType; // CHECK_IN, CHECK_OUT

  SyncModel({
    required this.id,
    required this.eventId,
    required this.participantId,
    required this.isCheckedIn,
    required this.timestamp,
    this.actionType = 'CHECK_IN',
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'eventId': eventId,
      'participantId': participantId,
      'isCheckedIn': isCheckedIn,
      'timestamp': timestamp.toIso8601String(),
      'actionType': actionType,
    };
  }

  factory SyncModel.fromMap(Map<dynamic, dynamic> map) {
    return SyncModel(
      id: map['id'] as String,
      eventId: map['eventId'] as String,
      participantId: map['participantId'] as String,
      isCheckedIn: map['isCheckedIn'] as bool,
      timestamp: DateTime.parse(map['timestamp'] as String),
      actionType: map['actionType'] as String? ?? 'CHECK_IN',
    );
  }
}
