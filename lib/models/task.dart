import 'package:get/get.dart';
import 'package:flutter/material.dart';
import 'dart:math';

class Task {
  final String userId; // Firebase UID of the user
  final String name;
  final String description;
  final int age;
  final String town;
  final String village;
  final DateTime dueDate;
  final String priority;
  RxBool isComplete;
  String status;
  final String referral; // 8-character referral code

  // NEW: Optional image URL for task
  String? imageUrl;

  Task({
    required this.userId,
    required this.name,
    required this.description,
    required this.age,
    required this.town,
    required this.village,
    required this.dueDate,
    required this.priority,
    bool isComplete = false,
    this.status = 'Not Completed',
    String? referral,
    this.imageUrl, // optional
  })  : isComplete = isComplete.obs,
        referral = referral ?? _generateReferral(name);

  /// Convert Task object to JSON for Firebase
  Map<String, dynamic> toJson() {
    return {
      'userId': userId,
      'name': name,
      'description': description,
      'age': age,
      'town': town,
      'village': village,
      'priority': priority,
      'dueDate': dueDate.toIso8601String(),
      'isComplete': isComplete.value,
      'status': status,
      'referral': referral,
      'imageUrl': imageUrl, // include image URL
    };
  }

  /// Create Task object from Firebase snapshot
  factory Task.fromMap(String referralKey, Map<String, dynamic> data) {
    return Task(
      userId: data['userId'] ?? '',
      name: data['name'] ?? '',
      description: data['description'] ?? '',
      age: data['age'] ?? 0,
      town: data['town'] ?? '',
      village: data['village'] ?? '',
      priority: data['priority'] ?? 'Normal',
      dueDate: DateTime.tryParse(data['dueDate'] ?? '') ?? DateTime.now(),
      isComplete: data['isComplete'] == true,
      status: data['status'] ?? 'Not Completed',
      referral: referralKey,
      imageUrl: data['imageUrl'], // read image URL if available
    );
  }

  /// Check if task is overdue
  bool get isOverdue => dueDate.isBefore(DateTime.now());

  /// Toggle completion and update status
  void toggleComplete() {
    isComplete.value = !isComplete.value;
    status = isComplete.value ? 'Completed' : 'Not Completed';
  }

  /// Color based on due date proximity
  Color get dueDateColor {
    final difference = dueDate.difference(DateTime.now());
    if (difference.isNegative) return Colors.red;
    if (difference.inHours <= 24) return Colors.orange;
    return Colors.blue;
  }

  /// Human-readable due date text
  String get dueDateText {
    final difference = dueDate.difference(DateTime.now());
    if (difference.isNegative) return 'Overdue';
    if (difference.inHours < 24) return 'Due Soon';
    return 'Due in ${difference.inDays} days';
  }

  /// Generate 8-character referral code
  static String _generateReferral(String name) {
    final rand = Random();
    const digits = '1234567890';
    final buffer = StringBuffer();

    buffer.write(name.length >= 3
        ? name.substring(0, 3)
        : name.padRight(3, 'X'));
    for (int i = 0; i < 5; i++) {
      buffer.write(digits[rand.nextInt(digits.length)]);
    }

    return buffer.toString();
  }
}
