import 'package:json_annotation/json_annotation.dart';

import '../../core/utils/constants.dart';

part 'user_model.g.dart';

/// User Model
/// 
/// Represents user profile information and statistics
/// Matches backend API User model structure
@JsonSerializable()
class UserModel {
  final String id;
  final String username;
  final String name;
  final String? email;
  final String? mobileNumber;
  final int? neetAttemptYear;
  final List<String> preferredSubjects;
  final UserRole role;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final DateTime? lastLoginAt;
  final UserStatistics? statistics;

  const UserModel({
    required this.id,
    required this.username,
    required this.name,
    this.email,
    this.mobileNumber,
    this.neetAttemptYear,
    required this.preferredSubjects,
    required this.role,
    required this.createdAt,
    this.updatedAt,
    this.lastLoginAt,
    this.statistics,
  });

  /// Create UserModel from JSON
  factory UserModel.fromJson(Map<String, dynamic> json) {
    // Convert role string to enum
    final roleString = json['role'] as String? ?? 'STUDENT';
    final role = UserRole.fromString(roleString) ?? UserRole.student;
    
    // Convert preferred subjects
    final subjects = (json['preferredSubjects'] as List<dynamic>?)
            ?.map((e) => e.toString())
            .toList() ??
        [];
    
    // Parse dates with fallback to current time if missing
    DateTime parseDate(String? dateString, {DateTime? fallback}) {
      if (dateString == null || dateString.isEmpty) {
        return fallback ?? DateTime.now();
      }
      try {
        return DateTime.parse(dateString);
      } catch (e) {
        return fallback ?? DateTime.now();
      }
    }
    
    return UserModel(
      id: json['id'] as String,
      username: json['username'] as String,
      name: json['name'] as String,
      email: json['email'] as String?,
      mobileNumber: json['mobileNumber'] as String?,
      neetAttemptYear: json['neetAttemptYear'] as int?,
      preferredSubjects: subjects,
      role: role,
      createdAt: parseDate(json['createdAt'] as String?),
      updatedAt: json['updatedAt'] != null
          ? parseDate(json['updatedAt'] as String?)
          : null,
      lastLoginAt: json['lastLoginAt'] != null
          ? parseDate(json['lastLoginAt'] as String?)
          : null,
      statistics: json['statistics'] != null
          ? UserStatistics.fromJson(json['statistics'] as Map<String, dynamic>)
          : null,
    );
  }

  /// Convert UserModel to JSON
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'username': username,
      'name': name,
      'email': email,
      'mobileNumber': mobileNumber,
      'neetAttemptYear': neetAttemptYear,
      'preferredSubjects': preferredSubjects,
      'role': role.value,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt?.toIso8601String(),
      'lastLoginAt': lastLoginAt?.toIso8601String(),
      'statistics': statistics?.toJson(),
    };
  }

  /// Create a copy with updated fields
  UserModel copyWith({
    String? id,
    String? username,
    String? name,
    String? email,
    String? mobileNumber,
    int? neetAttemptYear,
    List<String>? preferredSubjects,
    UserRole? role,
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? lastLoginAt,
    UserStatistics? statistics,
  }) {
    return UserModel(
      id: id ?? this.id,
      username: username ?? this.username,
      name: name ?? this.name,
      email: email ?? this.email,
      mobileNumber: mobileNumber ?? this.mobileNumber,
      neetAttemptYear: neetAttemptYear ?? this.neetAttemptYear,
      preferredSubjects: preferredSubjects ?? this.preferredSubjects,
      role: role ?? this.role,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      lastLoginAt: lastLoginAt ?? this.lastLoginAt,
      statistics: statistics ?? this.statistics,
    );
  }
}

/// User Statistics Model
/// 
/// Contains user performance statistics
@JsonSerializable()
class UserStatistics {
  final int totalErrorsLogged;
  final int totalPracticeSessions;
  final double averageAccuracy;

  const UserStatistics({
    required this.totalErrorsLogged,
    required this.totalPracticeSessions,
    required this.averageAccuracy,
  });

  factory UserStatistics.fromJson(Map<String, dynamic> json) {
    return UserStatistics(
      totalErrorsLogged: json['totalErrorsLogged'] as int? ?? 0,
      totalPracticeSessions: json['totalPracticeSessions'] as int? ?? 0,
      averageAccuracy: (json['averageAccuracy'] as num?)?.toDouble() ?? 0.0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'totalErrorsLogged': totalErrorsLogged,
      'totalPracticeSessions': totalPracticeSessions,
      'averageAccuracy': averageAccuracy,
    };
  }
}
