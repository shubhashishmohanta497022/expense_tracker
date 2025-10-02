class Expense {
  final String id;
  final int userId;
  final double amount;
  final String? description;
  final String type; // 'debit' or 'credit'
  final DateTime date;
  final int lastUpdated; // Unix epoch seconds

  Expense({
    required this.id,
    required this.userId,
    required this.amount,
    this.description,
    required this.type,
    required this.date,
    required this.lastUpdated,
  });

  // Method to convert an Expense instance to a Map for sqflite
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

  // Factory constructor to create an Expense from a Map from sqflite
  factory Expense.fromMap(Map<String, dynamic> map) {
    return Expense(
      id: map['id'],
      userId: map['user_id'],
      amount: (map['amount'] as num).toDouble(),
      description: map['description'],
      type: map['type'],
      date: DateTime.parse(map['date']),
      lastUpdated: map['last_updated'],
    );
  }

  // Method to convert an Expense instance to a Map (JSON) for network
  Map<String, dynamic> toJson() {
    return toMap(); // They are the same in this case
  }

  // Factory constructor to create an Expense instance from a Map (JSON) from network
  factory Expense.fromJson(Map<String, dynamic> json) {
    return Expense.fromMap(json); // They are the same in this case
  }
}


