enum AppNotificationType {
  lowBalance,
  budgetLimit,
  billDue,
  billOverdue,
  spendingAnomaly,
}

class AppNotification {
  const AppNotification({
    required this.id,
    required this.eventKey,
    required this.type,
    required this.titleEn,
    required this.titleAr,
    required this.messageEn,
    required this.messageAr,
    required this.createdAt,
    this.read = false,
  });

  final String id;
  final String eventKey;
  final AppNotificationType type;
  final String titleEn;
  final String titleAr;
  final String messageEn;
  final String messageAr;
  final DateTime createdAt;
  final bool read;

  AppNotification copyWith({bool? read}) {
    return AppNotification(
      id: id,
      eventKey: eventKey,
      type: type,
      titleEn: titleEn,
      titleAr: titleAr,
      messageEn: messageEn,
      messageAr: messageAr,
      createdAt: createdAt,
      read: read ?? this.read,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'eventKey': eventKey,
        'type': type.name,
        'titleEn': titleEn,
        'titleAr': titleAr,
        'messageEn': messageEn,
        'messageAr': messageAr,
        'createdAt': createdAt.toIso8601String(),
        'read': read,
      };

  factory AppNotification.fromJson(Map<String, dynamic> json) {
    final typeName = json['type'] as String? ?? AppNotificationType.billDue.name;
    return AppNotification(
      id: json['id'] as String? ?? '',
      eventKey: json['eventKey'] as String? ?? '',
      type: AppNotificationType.values.firstWhere(
        (t) => t.name == typeName,
        orElse: () => AppNotificationType.billDue,
      ),
      titleEn: json['titleEn'] as String? ?? '',
      titleAr: json['titleAr'] as String? ?? '',
      messageEn: json['messageEn'] as String? ?? '',
      messageAr: json['messageAr'] as String? ?? '',
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
      read: json['read'] == true,
    );
  }
}
