import 'dart:convert';

import 'package:core/core.dart';

final class AppMaintenanceModel extends Equatable {
  const new({
    required this.isActive,
    this.message = const {},
    this.until,
    this.announceFrom,
    this.startsAt,
  });

  factory fromMap(Map<String, dynamic> map) {
    return AppMaintenanceModel(
      isActive: map['isActive'] == true,
      message: _messageFrom(map['message']),
      until: _instantFrom(map['until']),
      announceFrom: _instantFrom(map['announceFrom']),
      startsAt: _instantFrom(map['startsAt']),
    );
  }

  factory fromJson(String source) =>
      AppMaintenanceModel.fromMap(json.decode(source) as Map<String, dynamic>);

  factory def() => const AppMaintenanceModel(isActive: false);

  static const fallbackLanguageCode = 'en';

  static final _zonedInstant = RegExp(
    r'^(\d{4})-(\d{2})-(\d{2})[T ](\d{2}):(\d{2})'
    r'(?::(\d{2})(?:\.\d+)?)?(Z|[+-]\d{2}:?\d{2})$',
    caseSensitive: false,
  );

  final bool isActive;
  final Map<String, String> message;
  final DateTime? until;
  final DateTime? announceFrom;
  final DateTime? startsAt;

  @override
  List<Object?> get props => [isActive, message, until, announceFrom, startsAt];

  String? messageFor(String languageCode) =>
      message[languageCode] ?? message[fallbackLanguageCode];

  bool isAnnouncedAt(DateTime now) {
    final from = announceFrom;
    final start = startsAt;
    if (isActive || from == null || start == null) {
      return false;
    }
    return !now.isBefore(from) && now.isBefore(start);
  }

  Duration? get expectedDuration {
    final start = startsAt;
    final end = until;
    if (start == null || end == null || !end.isAfter(start)) {
      return null;
    }
    return end.difference(start);
  }

  AppMaintenanceModel copyWith({
    bool? isActive,
    Map<String, String>? message,
    DateTime? until,
    DateTime? announceFrom,
    DateTime? startsAt,
  }) {
    return AppMaintenanceModel(
      isActive: isActive ?? this.isActive,
      message: message ?? this.message,
      until: until ?? this.until,
      announceFrom: announceFrom ?? this.announceFrom,
      startsAt: startsAt ?? this.startsAt,
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'isActive': isActive,
      if (message.isNotEmpty) 'message': message,
      if (until case final value?) 'until': value.toUtc().toIso8601String(),
      if (announceFrom case final value?)
        'announceFrom': value.toUtc().toIso8601String(),
      if (startsAt case final value?)
        'startsAt': value.toUtc().toIso8601String(),
    };
  }

  String toJson() => json.encode(toMap());

  static Map<String, String> _messageFrom(Object? value) {
    if (value is! Map) {
      return const {};
    }
    return {
      for (final MapEntry(:key, :value) in value.entries)
        if (key is String && value is String && value.trim().isNotEmpty)
          key: value.trim(),
    };
  }

  static DateTime? _instantFrom(Object? value) {
    if (value is! String) {
      return null;
    }
    final text = value.trim();
    final match = _zonedInstant.firstMatch(text);
    if (match == null) {
      return null;
    }
    final [year, month, day, hour, minute, second] = [
      for (var group = 1; group <= 6; group++)
        int.parse(match.group(group) ?? '0'),
    ];
    final wall = DateTime.utc(year, month, day, hour, minute, second);
    final inRange =
        wall.month == month &&
        wall.day == day &&
        wall.hour == hour &&
        wall.minute == minute &&
        wall.second == second;
    return inRange ? DateTime.parse(text).toUtc() : null;
  }
}
