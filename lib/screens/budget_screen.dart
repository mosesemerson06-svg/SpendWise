import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart' as fs;
import '../models/transaction.dart';
import '../services/firestore_service.dart';

class BudgetScreen extends StatefulWidget {
  final String uid;

  const BudgetScreen({
    super.key,
    required this.uid,
  });

  @override
  State<BudgetScreen> createState() => _BudgetScreenState();
}

class _BudgetScreenState extends State<BudgetScreen> {
  final budgetController = TextEditingController();
  final month = DateTime.now();

  late final fs.DocumentReference<Map<String, dynamic>> budgetDoc;

  late final Stream<fs.DocumentSnapshot<Map<String, dynamic>>>
      budgetStream;

  late final Stream<List<Transaction>> transactionStream;

  bool saving = false;

  @override
  void initState() {
    super.initState();

    final monthId =
        '${month.year}-${month.month.toString().padLeft(2, '0')}';

    budgetDoc = fs.FirebaseFirestore.instance
        .collection('users')
        .doc(widget.uid)
        .collection('budgets')
        .doc(monthId);

    budgetStream = budgetDoc.snapshots();

    transactionStream =
        FirestoreService(widget.uid).getTransactions();
  }

  void showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> saveBudget() async {
    final amount = double.tryParse(budgetController.text);

    if (amount == null ||
        !amount.isFinite ||
        amount <= 0 ||
        amount > 1000000000) {
      showMessage('Enter a valid budget amount');
      return;
    }

    setState(() => saving = true);

    try {
      await budgetDoc.set({
        'amount': amount,
      });

      showMessage('Budget saved successfully');

      if (mounted) {
        budgetController.clear();
      }
    } catch (e) {
      showMessage('Unable to save budget: $e');
    } finally {
      if (mounted) {
        setState(() => saving = false);
      }
    }
  }

  @override
  void dispose() {
    budgetController.dispose();
    super.dispose();
  }

  Widget amountCard(
    String title,
    double amount,
    Color color,
  ) {
    return Card(
      child: ListTile(
        title: Text(title),
        trailing: Text(
          '₹${amount.toStringAsFixed(2)}',
          style: TextStyle(
            fontSize: 20,
            color: color,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Monthly Budget'),
      ),
      body: StreamBuilder<List<Transaction>>(
        stream: transactionStream,
        builder: (context, transactions) {
          if (transactions.hasError) {
            return const Center(
              child: Text('Unable to load transactions'),
            );
          }

          if (!transactions.hasData) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          final spent = transactions.data!
              .where((t) =>
                  !t.isIncome &&
                  t.date.month == month.month &&
                  t.date.year == month.year)
              .fold<double>(
                0,
                (sum, t) => sum + t.amount,
              );

          return StreamBuilder<
              fs.DocumentSnapshot<Map<String, dynamic>>>(
            stream: budgetStream,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Center(
                  child: Text('Budget error: ${snapshot.error}'),
                );
              }

              if (!snapshot.hasData) {
                return const Center(
                  child: CircularProgressIndicator(),
                );
              }

              final budget =
                  (snapshot.data?.data()?['amount'] as num?)
                          ?.toDouble() ??
                      0.0;

              final remaining = budget - spent;

              final usage =
                  budget > 0 ? spent / budget : 0.0;

              final overBudget =
                  budget > 0 && spent > budget;

              final statusColor = overBudget
                  ? Colors.redAccent
                  : usage >= 0.8
                      ? Colors.orangeAccent
                      : Colors.greenAccent;

              return Center(
                child: ConstrainedBox(
                  constraints:
                      const BoxConstraints(maxWidth: 650),
                  child: ListView(
                    padding: const EdgeInsets.all(20),
                    children: [
                      Text(
                        MaterialLocalizations.of(context)
                            .formatMonthYear(month),
                        style: const TextStyle(fontSize: 24),
                      ),

                      const SizedBox(height: 20),

                      amountCard(
                        'Monthly Budget',
                        budget,
                        Colors.purpleAccent,
                      ),

                      amountCard(
                        'Amount Spent',
                        spent,
                        Colors.redAccent,
                      ),

                      if (budget > 0)
                        amountCard(
                          'Remaining Budget',
                          remaining,
                          statusColor,
                        ),

                      const SizedBox(height: 25),

                      if (budget > 0) ...[
                        Text(
                          'Budget Usage: '
                          '${(usage * 100).toStringAsFixed(1)}%',
                          style: const TextStyle(fontSize: 18),
                        ),

                        const SizedBox(height: 15),

                        LinearProgressIndicator(
                          value: usage.clamp(0.0, 1.0).toDouble(),
                          minHeight: 15,
                          borderRadius: BorderRadius.circular(10),
                          color: statusColor,
                        ),

                        const SizedBox(height: 15),

                        Text(
                          overBudget
                              ? 'Warning! Budget exceeded.'
                              : usage >= 1
                                  ? 'Budget limit reached.'
                                  : usage >= 0.8
                                      ? 'You are nearing your budget limit.'
                                      : 'You are within your budget.',
                          style: TextStyle(
                            color: statusColor,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ] else
                        const Text('Set your monthly budget below.'),

                      const SizedBox(height: 30),

                      TextField(
                        controller: budgetController,
                        keyboardType:
                            const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Set Monthly Budget',
                          prefixText: '₹ ',
                          border: OutlineInputBorder(),
                        ),
                      ),

                      const SizedBox(height: 20),

                      FilledButton(
                        onPressed: saving ? null : saveBudget,
                        child: Text(
                          saving ? 'Saving...' : 'Save Budget',
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}