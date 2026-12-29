class Expense {
  final int? id;
  final String? cloudId;
  final String title;
  final double amount;
  final String category;
  final String type;
  final DateTime date;
  final String syncStatus;
  final bool isDeleted;

  Expense({
    this.id,
    this.cloudId,
    required this.title,
    required this.amount,
    required this.category,
    required this.type,
    required this.date,
    this.syncStatus = 'pending',
    this.isDeleted = false,
  });

  // Convert expense into a SQLite map.
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'cloudId': cloudId,
      'title': title,
      'amount': amount,
      'category': category,
      'type': type,
      'date': date.toIso8601String(),
      'syncStatus': syncStatus,
      'isDeleted': isDeleted ? 1 : 0,
    };
  }

  // Create expense from a SQLite map.
  factory Expense.fromMap(Map<String, dynamic> map) {
    return Expense(
      id: map['id'] as int?,
      cloudId: map['cloudId'] as String?,
      title: map['title'] as String,
      amount: (map['amount'] as num).toDouble(),
      category: map['category'] as String,
      type: map['type'] as String,
      date: DateTime.parse(map['date'] as String),
      syncStatus: map['syncStatus'] as String? ?? 'pending',
      isDeleted: (map['isDeleted'] as int? ?? 0) == 1,
    );
  }

  // Convert expense into a Firestore map.
  Map<String, dynamic> toCloudMap() {
    return {
      'title': title,
      'amount': amount,
      'category': category,
      'type': type,
      'date': date.toIso8601String(),
    };
  }

  // Create expense from a Firestore document.
  factory Expense.fromCloudMap(String documentId, Map<String, dynamic> map) {
    return Expense(
      cloudId: documentId,
      title: map['title'] as String,
      amount: (map['amount'] as num).toDouble(),
      category: map['category'] as String,
      type: map['type'] as String,
      date: DateTime.parse(map['date'] as String),
      syncStatus: 'synced',
    );
  }
}
