// lib/models/user.dart
import '_json_utils.dart';

class User {
  final int id;
  final String name;
  final String email;
  final String role; // 'admin' | 'coiffeur' | 'client'

  User({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
  });

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: asInt(json['id']),
      name: asString(json['name']),
      email: asString(json['email']),
      role: asString(json['role']).isEmpty ? 'client' : asString(json['role']),
    );
  }

  bool get isAdmin => role == 'admin';
  bool get isCoiffeur => role == 'coiffeur';
  bool get isClient => role == 'client';
}