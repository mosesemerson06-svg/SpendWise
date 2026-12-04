class Transaction {
  final String? id;
  final String title;
  final double amount;
  final String category;
  final bool isIncome;
  final DateTime date;

  Transaction({
    this.id,
    required this.title,
    required this.amount,
    required this.category,
    required this.isIncome,
    required this.date,
  });
}