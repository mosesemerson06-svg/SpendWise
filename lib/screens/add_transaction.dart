import 'package:flutter/material.dart';
import '../models/transaction.dart';

class AddTransaction extends StatefulWidget {
  const AddTransaction({super.key});

  @override
  State<AddTransaction> createState() => _AddTransactionState();
}

class _AddTransactionState extends State<AddTransaction> {
  final titleController = TextEditingController();
  final amountController = TextEditingController();

  bool isIncome = false;
  String category = 'Food';

  final expenseCategories = [
    'Food',
    'Shopping',
    'Transport',
    'Education',
    'Entertainment',
    'Other',
  ];

  final incomeCategories = [
    'Salary',
    'Allowance',
    'Freelance',
    'Other',
  ];

  void saveTransaction() {
    final amount = double.tryParse(amountController.text);

    if (titleController.text.trim().isEmpty ||
        amount == null ||
        !amount.isFinite ||
        amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Enter a valid title and amount'),
        ),
      );
      return;
    }

    Navigator.pop(
      context,
      Transaction(
        title: titleController.text.trim(),
        amount: amount,
        category: category,
        isIncome: isIncome,
        date: DateTime.now(),
      ),
    );
  }

  @override
  void dispose() {
    titleController.dispose();
    amountController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Add Transaction'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          SwitchListTile(
            title: Text(isIncome ? 'Income' : 'Expense'),
            value: isIncome,
            onChanged: (value) {
              setState(() {
                isIncome = value;
                category = isIncome ? 'Salary' : 'Food';
              });
            },
          ),
          const SizedBox(height: 20),
          TextField(
            controller: titleController,
            decoration: const InputDecoration(
              labelText: 'Transaction Title',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 20),
          TextField(
            controller: amountController,
            keyboardType:
                const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: 'Amount',
              prefixText: '₹ ',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 20),
          DropdownButton<String>(
            value: category,
            isExpanded: true,
            items: (isIncome
                    ? incomeCategories
                    : expenseCategories)
                .map((item) => DropdownMenuItem(
                      value: item,
                      child: Text(item),
                    ))
                .toList(),
            onChanged: (value) {
              if (value != null) {
                setState(() {
                  category = value;
                });
              }
            },
          ),
          const SizedBox(height: 30),
          FilledButton(
            onPressed: saveTransaction,
            child: const Text('Save Transaction'),
          ),
        ],
      ),
    );
  }
}