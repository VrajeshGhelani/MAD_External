class EventModel {
  final String id;
  final String name;
  final DateTime dateTime;
  final int maxCapacity;

  EventModel({
    required this.id,
    required this.name,
    required this.dateTime,
    required this.maxCapacity,
  });

  EventModel copyWith({
    String? id,
    String? name,
    DateTime? dateTime,
    int? maxCapacity,
  }) {
    return EventModel(
      id: id ?? this.id,
      name: name ?? this.name,
      dateTime: dateTime ?? this.dateTime,
      maxCapacity: maxCapacity ?? this.maxCapacity,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'dateTime': dateTime.toIso8601String(),
      'maxCapacity': maxCapacity,
    };
  }

  factory EventModel.fromMap(Map<dynamic, dynamic> map) {
    return EventModel(
      id: map['id'] as String,
      name: map['name'] as String,
      dateTime: DateTime.parse(map['dateTime'] as String),
      maxCapacity: map['maxCapacity'] as int,
    );
  }
}
