class CheckInModel {
  final String id;
  final String name;
  final DateTime timestamp;
  final bool isSynced;

  CheckInModel({
    required this.id,
    required this.name,
    required this.timestamp,
    this.isSynced = false,
  });

  CheckInModel copyWith({
    String? id,
    String? name,
    DateTime? timestamp,
    bool? isSynced,
  }) {
    return CheckInModel(
      id: id ?? this.id,
      name: name ?? this.name,
      timestamp: timestamp ?? this.timestamp,
      isSynced: isSynced ?? this.isSynced,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'timestamp': timestamp.toIso8601String(),
      'isSynced': isSynced,
    };
  }

  factory CheckInModel.fromMap(Map<dynamic, dynamic> map) {
    return CheckInModel(
      id: map['id'] as String,
      name: map['name'] as String,
      timestamp: DateTime.parse(map['timestamp'] as String),
      isSynced: map['isSynced'] as bool? ?? false,
    );
  }
}
