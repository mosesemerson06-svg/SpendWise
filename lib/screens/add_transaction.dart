
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';

import '../models/transaction.dart';
import '../services/receipt_scanner.dart';

class AddTransaction extends StatefulWidget {
  const AddTransaction({super.key});

  @override
  State<AddTransaction> createState() => _AddTransactionState();
}

class _AddTransactionState extends State<AddTransaction> {
  final titleController = TextEditingController();
  final amountController = TextEditingController();

  final ReceiptScanner scanner = ReceiptScanner();
  final ImagePicker picker = ImagePicker();

  bool isIncome = false;
  bool isScanning = false;
  bool receiptScanned = false;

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

  // Camera and receipt scanning
  Future<void> scanReceipt() async {
    if (isScanning) return;

    if (kIsWeb ||
        defaultTargetPlatform != TargetPlatform.android) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Receipt scanning is available on Android',
          ),
        ),
      );
      return;
    }

    setState(() {
      isScanning = true;
      receiptScanned = false;
    });

    try {
      final photo = await picker.pickImage(
         source: ImageSource.camera,
          imageQuality: 100,
           maxWidth: 2400,
            maxHeight: 3200,
      );

      if (photo == null || !mounted) return;

      final text = await scanner.scan(photo.path);

      if (!mounted) return;

      if (text.trim().isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'No text detected. Please scan again.',
            ),
          ),
        );
        return;
      }

      final detectedAmount = scanner.detectAmount(text);
      final detectedCategory = scanner.detectCategory(text);

      setState(() {
        isIncome = false;

        category = expenseCategories.contains(detectedCategory)
            ? detectedCategory
            : 'Other';

        titleController.text = '$category Expense';

        amountController.text =
            detectedAmount?.toStringAsFixed(2) ?? '';

        receiptScanned = true;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: Colors.green.shade800,
          content: Text(
            detectedAmount == null
                ? 'Receipt scanned. Enter the amount manually.'
                : 'Receipt scanned! Verify the details.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Scanning failed: $e'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          isScanning = false;
        });
      }
    }
  }

  // Save transaction
  void saveTransaction() {
    final amount = double.tryParse(
      amountController.text.trim(),
    );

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

          // Smart receipt scanner
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [
                  Color(0xFF512DA8),
                  Color(0xFF9575CD),
                ],
              ),
              borderRadius: BorderRadius.circular(20),
            ),

            child: Column(
              children: [
                const Icon(
                  Icons.document_scanner_outlined,
                  size: 45,
                  color: Colors.white,
                ),

                const SizedBox(height: 12),

                const Text(
                  'Smart Receipt Scanner',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 8),

                const Text(
                  'Scan a bill to automatically detect '
                  'the amount and expense category.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 13,
                  ),
                ),

                const SizedBox(height: 18),

                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed:
                        isScanning ? null : scanReceipt,

                    icon: isScanning
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                            ),
                          )
                        : const Icon(Icons.camera_alt),

                    label: Text(
                      isScanning
                          ? 'Scanning Receipt...'
                          : 'Scan Receipt',
                    ),

                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: Colors.deepPurple,
                      padding: const EdgeInsets.all(16),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Scan success message
          if (receiptScanned)
            Container(
              margin: const EdgeInsets.only(top: 15),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.green.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),

              child: const Row(
                children: [
                  Icon(
                    Icons.check_circle,
                    color: Colors.green,
                  ),

                  SizedBox(width: 10),

                  Expanded(
                    child: Text(
                      'Receipt scanned! Review the '
                      'detected details before saving.',
                      style: TextStyle(
                        color: Colors.green,
                      ),
                    ),
                  ),
                ],
              ),
            ),

          const SizedBox(height: 20),

          // Income and expense switch
          SwitchListTile(
            title: Text(
              isIncome ? 'Income' : 'Expense',
            ),

            secondary: Icon(
              isIncome
                  ? Icons.arrow_downward
                  : Icons.arrow_upward,

              color: isIncome
                  ? Colors.green
                  : Colors.redAccent,
            ),

            value: isIncome,

            onChanged: isScanning
                ? null
                : (value) {
                    setState(() {
                      isIncome = value;

                      category =
                          isIncome ? 'Salary' : 'Food';

                      receiptScanned = false;
                    });
                  },
          ),

          const SizedBox(height: 20),

          // Transaction title
          TextField(
            controller: titleController,
            enabled: !isScanning,
            decoration: const InputDecoration(
              labelText: 'Transaction Title',
              prefixIcon: Icon(Icons.edit_note),
              border: OutlineInputBorder(),
            ),
          ),

          const SizedBox(height: 20),

          // Amount
          TextField(
            controller: amountController,
            enabled: !isScanning,
            keyboardType:
                const TextInputType.numberWithOptions(
              decimal: true,
            ),

            decoration: const InputDecoration(
              labelText: 'Amount',
              prefixText: '₹ ',
              prefixIcon: Icon(Icons.currency_rupee),
              border: OutlineInputBorder(),
            ),
          ),

          const SizedBox(height: 20),

          // Category dropdown
          const Text(
            'Category',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 8),

          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 15,
              vertical: 5,
            ),

            decoration: BoxDecoration(
              border: Border.all(color: Colors.grey),
              borderRadius: BorderRadius.circular(8),
            ),

            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: category,
                isExpanded: true,

                items: (isIncome
                        ? incomeCategories
                        : expenseCategories)
                    .map(
                      (item) => DropdownMenuItem(
                        value: item,
                        child: Text(item),
                      ),
                    )
                    .toList(),

                onChanged: isScanning
                    ? null
                    : (value) {
                        if (value != null) {
                          setState(() {
                            category = value;
                          });
                        }
                      },
              ),
            ),
          ),

          const SizedBox(height: 30),

          // Save button
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed:
                  isScanning ? null : saveTransaction,

              icon: const Icon(Icons.check),

              label: const Text('Save Transaction'),

              style: FilledButton.styleFrom(
                padding: const EdgeInsets.all(18),
              ),
            ),
          ),

          const SizedBox(height: 20),
        ],
      ),
    );
  }
}
