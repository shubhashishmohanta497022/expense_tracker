import 'package:uuid/uuid.dart';

class Expense {
  final String id;
  final int userId;
  final double amount;
  final String? description;
  final String type; // 'debit' or 'credit'
  final DateTime date;
  final int lastUpdated; // Unix epoch seconds

  Expense({
    String? id,
    required this.userId,
    required this.amount,
    this.description,
    required this.type,
    required this.date,
    int? lastUpdated,
  })  : id = id ?? const Uuid().v4(),
        lastUpdated = lastUpdated ?? DateTime.now().millisecondsSinceEpoch ~/ 1000;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'user_id': userId,
      'amount': amount,
      'description': description,
      'type': type,
      'date': date.toIso8601String(),
      'last_updated': lastUpdated,
    };
  }

  factory Expense.fromMap(Map<String, dynamic> map) {
    return Expense(
      id: map['id'],
      userId: map['user_id'],
      amount: map['amount'],
      description: map['description'],
      type: map['type'],
      date: DateTime.parse(map['date']),
      lastUpdated: map['last_updated'],
    );
  }
}
