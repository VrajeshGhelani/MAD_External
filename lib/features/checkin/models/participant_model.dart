class ParticipantModel {
  final String id;
  final String name;
  final String email;
  final String ticketType; // VIP, Regular, Staff, etc.
  final bool isCheckedIn;
  final DateTime? checkInTimestamp;
  final bool synced; // Offline-first sync tracking flag

  ParticipantModel({
    required this.id,
    required this.name,
    required this.email,
    required this.ticketType,
    required this.isCheckedIn,
    this.checkInTimestamp,
    this.synced = true,
  });

  ParticipantModel copyWith({
    String? id,
    String? name,
    String? email,
    String? ticketType,
    bool? isCheckedIn,
    DateTime? checkInTimestamp,
    bool? synced,
  }) {
    return ParticipantModel(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      ticketType: ticketType ?? this.ticketType,
      isCheckedIn: isCheckedIn ?? this.isCheckedIn,
      checkInTimestamp: checkInTimestamp ?? this.checkInTimestamp,
      synced: synced ?? this.synced,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'ticketType': ticketType,
      'isCheckedIn': isCheckedIn,
      'checkInTimestamp': checkInTimestamp?.toIso8601String(),
      'synced': synced,
    };
  }

  factory ParticipantModel.fromMap(Map<dynamic, dynamic> map) {
    return ParticipantModel(
      id: map['id'] as String,
      name: map['name'] as String,
      email: map['email'] as String,
      ticketType: map['ticketType'] as String,
      isCheckedIn: map['isCheckedIn'] as bool,
      checkInTimestamp: map['checkInTimestamp'] != null
          ? DateTime.parse(map['checkInTimestamp'] as String)
          : null,
      synced: map['synced'] as bool? ?? true,
    );
  }
}
