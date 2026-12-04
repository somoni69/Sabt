import 'package:flutter/foundation.dart';
import 'package:sabt_lite/core/network/safe_parser.dart';

@immutable
class UserCompany {
  const UserCompany({
    required this.id,
    required this.name,
    this.slug = '',
    this.address = '',
  });

  final String id;
  final String name;
  final String slug;
  final String address;

  factory UserCompany.fromJson(Map<String, dynamic> json) {
    final additional = SafeParser.map(json, 'additionalInfo');
    return UserCompany(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      slug: json['slug']?.toString() ?? '',
      address: additional['address']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'slug': slug,
    if (address.isNotEmpty) 'additionalInfo': {'address': address},
  };
}

@immutable
class UserRole {
  const UserRole({required this.id, required this.name});

  final int id;
  final String name;

  bool get isSuperAdmin => name == 'superAdmin';
  bool get hasAdminAccess => name == 'superAdmin' || name == 'admin';

  String get displayLabel => switch (name) {
    'superAdmin' => 'Владелец',
    'admin' => 'Админ',
    'employee' => 'Сотрудник',
    '' => 'Пользователь',
    _ => name,
  };

  factory UserRole.fromJson(Map<String, dynamic> json) {
    final rawId = json['id'];
    return UserRole(
      id: rawId is num ? rawId.toInt() : int.tryParse('$rawId') ?? 0,
      name: json['name']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() => {'id': id, 'name': name};
}

@immutable
class UserProfile {
  const UserProfile({
    required this.id,
    required this.name,
    required this.phone,
    this.avatar,
    this.specialty = '',
    this.description = '',
    required this.company,
    required this.role,
    this.isSuperAdmin = false,
  });

  final String id;
  final String name;
  final String phone;
  final String? avatar;
  final String specialty;
  final String description;
  final UserCompany company;
  final UserRole role;
  final bool isSuperAdmin;

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    final role = UserRole.fromJson(SafeParser.map(json, 'role'));
    return UserProfile(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      phone: json['phone']?.toString() ?? '',
      avatar: json['avatar'] as String?,
      specialty: json['specialty']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      company: UserCompany.fromJson(SafeParser.map(json, 'company')),
      role: role,
      isSuperAdmin: json['isSuperAdmin'] as bool? ?? role.isSuperAdmin,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'phone': phone,
    'avatar': avatar,
    'specialty': specialty,
    'description': description,
    'company': company.toJson(),
    'role': role.toJson(),
    'isSuperAdmin': isSuperAdmin,
  };

  UserProfile copyWith({
    String? name,
    String? phone,
    String? avatar,
    String? specialty,
    String? description,
    UserCompany? company,
    UserRole? role,
    bool? isSuperAdmin,
  }) {
    return UserProfile(
      id: id,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      avatar: avatar ?? this.avatar,
      specialty: specialty ?? this.specialty,
      description: description ?? this.description,
      company: company ?? this.company,
      role: role ?? this.role,
      isSuperAdmin: isSuperAdmin ?? this.isSuperAdmin,
    );
  }
}

@immutable
class AuthResult {
  const AuthResult({required this.token, required this.profile});

  final String token;
  final UserProfile profile;

  factory AuthResult.fromJson(Map<String, dynamic> json) {
    final token = json['access_token']?.toString() ?? '';
    if (token.isEmpty) {
      throw const FormatException('Сервер не вернул токен доступа');
    }
    return AuthResult(
      token: token,
      profile: UserProfile.fromJson(SafeParser.map(json, 'user')),
    );
  }
}

@immutable
class SessionInfo {
  const SessionInfo({
    required this.id,
    required this.deviceName,
    this.platform = 'mobile',
    this.ipAddress,
    this.isCurrent = false,
    this.lastActiveAt,
    this.createdAt,
  });

  final String id;
  final String deviceName;
  final String platform;
  final String? ipAddress;
  final bool isCurrent;
  final DateTime? lastActiveAt;
  final DateTime? createdAt;

  factory SessionInfo.fromJson(Map<String, dynamic> json) {
    DateTime? parseDate(dynamic v) =>
        v is String ? DateTime.tryParse(v)?.toLocal() : null;

    return SessionInfo(
      id: json['id']?.toString() ?? '',
      deviceName: json['device_name']?.toString() ?? 'Устройство',
      platform: json['platform']?.toString() ?? 'mobile',
      ipAddress: json['ip_address']?.toString(),
      isCurrent: json['is_current'] == true,
      lastActiveAt: parseDate(json['last_active_at']),
      createdAt: parseDate(json['created_at']),
    );
  }
}
