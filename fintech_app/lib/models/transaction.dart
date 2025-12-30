class Transaction {
  final String id;
  final String title;
  final double amount;
  final DateTime date;
  final String type; // 'credit' or 'debit'
  final String? description;

  Transaction({
    required this.id,
    required this.title,
    required this.amount,
    required this.date,
    required this.type,
    this.description,
  });
}
