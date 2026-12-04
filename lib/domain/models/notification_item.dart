import 'package:flutter/foundation.dart';

/// Фильтр категорий на экране уведомлений Sabt Lite (без AI-бота).
enum NotificationFilter {
  all(null, 'Все', 'all'),
  records('records', 'Записи', 'records'),
  analytics('analytics', 'Аналитика', 'analytics'),
  system('system', 'Система', 'system');

  const NotificationFilter(this.apiValue, this.label, this.countKey);

  final String? apiValue;
  final String label;
  final String countKey;
}

/// Уведомление из БД Sabt (`GET /dashboard/notifications`).
@immutable
class NotificationItem {
  const NotificationItem({
    required this.id,
    required this.type,
    required this.title,
    required this.message,
    required this.createdAt,
    this.category,
    this.kind,
    this.appointmentId,
    this.appointmentDate,
    this.appointmentTime,
    this.readAt,
  });

  final String id;
  final String type;
  final String? category;
  final String title;
  final String message;
  final String? kind;
  final String? appointmentId;
  final String? appointmentDate;
  final String? appointmentTime;
  final DateTime? readAt;
  final DateTime createdAt;

  bool get isRead => readAt != null;

  /// Короткое имя класса уведомления (без PHP namespace).
  String get shortType {
    final parts = type.split('\\');
    return parts.isNotEmpty ? parts.last : type;
  }

  /// Унифицированный вид уведомления.
  String get resolvedKind {
    if (kind != null && kind!.isNotEmpty) return kind!;
    return switch (shortType) {
      'NewAppointment' => 'new_appointment',
      'AppointmentPresenceCheck' => 'presence_check',
      _ => shortType,
    };
  }

  /// Дата связанной записи, если уведомление относится к записи.
  DateTime? get parsedAppointmentDate {
    final raw = appointmentDate;
    if (raw == null || raw.isEmpty) return null;
    final parts = raw.split('-');
    if (parts.length != 3) return null;
    final y = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    final d = int.tryParse(parts[2]);
    if (y == null || m == null || d == null) return null;
    return DateTime(y, m, d);
  }

  NotificationItem markedRead() => NotificationItem(
    id: id,
    type: type,
    category: category,
    title: title,
    message: message,
    kind: kind,
    appointmentId: appointmentId,
    appointmentDate: appointmentDate,
    appointmentTime: appointmentTime,
    readAt: readAt ?? DateTime.now(),
    createdAt: createdAt,
  );

  factory NotificationItem.fromJson(Map<String, dynamic> json) {
    final rawData = json['data'];
    final data = rawData is Map
        ? Map<String, dynamic>.from(rawData)
        : const <String, dynamic>{};

    final rawCreated = json['created_at']?.toString();
    final parsedCreated = rawCreated != null
        ? DateTime.tryParse(rawCreated)
        : null;
    final localCreated = parsedCreated != null
        ? (parsedCreated.isUtc ? parsedCreated.toLocal() : parsedCreated)
        : DateTime.now();

    final rawRead = json['read_at']?.toString();
    final parsedRead = rawRead != null ? DateTime.tryParse(rawRead) : null;
    final localRead = parsedRead != null
        ? (parsedRead.isUtc ? parsedRead.toLocal() : parsedRead)
        : null;

    final appointmentBlock = data['appointment'] is Map
        ? Map<String, dynamic>.from(data['appointment'] as Map)
        : const <String, dynamic>{};

    return NotificationItem(
      id: json['id']?.toString() ?? '',
      type: json['type']?.toString() ?? '',
      category: json['category']?.toString() ?? data['category']?.toString(),
      title: data['title']?.toString().trim() ?? '',
      message: data['message']?.toString().trim() ?? '',
      kind: data['kind']?.toString(),
      appointmentId:
          data['appointmentId']?.toString() ??
          appointmentBlock['id']?.toString(),
      appointmentDate:
          data['appointmentDate']?.toString() ??
          appointmentBlock['date']?.toString(),
      appointmentTime:
          data['appointmentTime']?.toString() ??
          appointmentBlock['time']?.toString(),
      readAt: localRead,
      createdAt: localCreated,
    );
  }
}

/// Страница уведомлений из `GET /dashboard/notifications`.
@immutable
class NotificationsPage {
  const NotificationsPage({
    required this.items,
    required this.currentPage,
    required this.lastPage,
    required this.total,
  });

  final List<NotificationItem> items;
  final int currentPage;
  final int lastPage;
  final int total;

  bool get hasMore => currentPage < lastPage;
}
