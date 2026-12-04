
import 'package:flutter/foundation.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

class ReceiptScanner {
  Future<String> scan(String path) async {
    final recognizer = TextRecognizer(
      script: TextRecognitionScript.latin,
    );

    try {
      final image = InputImage.fromFilePath(path);
      final result = await recognizer.processImage(image);

      // Collect all recognized text lines
      final lines = <TextLine>[];

      for (final block in result.blocks) {
        lines.addAll(block.lines);
      }

      // Sort text from top to bottom
      lines.sort((a, b) => a.boundingBox.center.dy
          .compareTo(b.boundingBox.center.dy));

      final rows = <List<TextLine>>[];

      // Group text appearing on the same horizontal row
      for (final line in lines) {
        bool added = false;

        for (final row in rows) {
          final first = row.first.boundingBox;
          final current = line.boundingBox;

          final difference =
              (first.center.dy - current.center.dy).abs();

          final tolerance =
              (first.height + current.height) * 0.35;

          if (difference <= tolerance) {
            row.add(line);
            added = true;
            break;
          }
        }

        if (!added) {
          rows.add([line]);
        }
      }

      // Reconstruct receipt from left to right
      final reconstructed = rows.map((row) {
        row.sort((a, b) => a.boundingBox.left
            .compareTo(b.boundingBox.left));

        return row.map((line) => line.text).join(' ');
      }).join('\n');

      final output = detectAmount(reconstructed) != null
          ? reconstructed
          : result.text;

      if (kDebugMode) {
        debugPrint('===== RECONSTRUCTED RECEIPT =====');
        debugPrint(reconstructed);
        debugPrint('Detected Amount: ${detectAmount(output)}');
        debugPrint('Detected Category: ${detectCategory(output)}');
      }

      return output;
    } finally {
      await recognizer.close();
    }
  }

  // Convert recognized currency text into a number
  double? parseAmount(String text) {
    final match = RegExp(
      r'^(?:₹|rs\.?|inr|r)?\s*([\d,]+(?:\.\d{1,2})?)\s*(?:/-)?$',
      caseSensitive: false,
    ).firstMatch(text.trim());

    if (match == null) return null;

    final amount = double.tryParse(
      match.group(1)!.replaceAll(',', ''),
    );

    if (amount == null || !amount.isFinite || amount <= 0) {
      return null;
    }

    return amount;
  }

  // Automatically detect the final bill amount
  double? detectAmount(String text) {
    final lines = text
        .toLowerCase()
        .split('\n')
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .toList();

    final labels = [
      'grand total',
      'net payable',
      'amount payable',
      'total payable',
      'amount due',
      'total amount',
      'net amount',
      'bill total',
      'total',
    ];

    for (final label in labels) {
      final pattern = RegExp(
        r'\b' + label + r'\b\s*[:=]?\s*',
      );

      for (final line in lines.reversed) {
        if (RegExp(
          r'sub[\s-]*total|total tax|total savings|total discount',
        ).hasMatch(line)) {
          continue;
        }

        final match = pattern.firstMatch(line);

        if (match == null) continue;

        final remaining = line.substring(match.end);

        final amount = parseAmount(remaining);

        if (amount != null) {
          return amount;
        }
      }
    }

    // Fallback: verify subtotal + GST = grand total
    final amounts = <double>[];

    for (final line in lines) {
      if (RegExp(
        r'^(?:₹|rs\.?|inr|r)?\s*[\d,]+\.\d{2}$',
      ).hasMatch(line)) {
        final amount = parseAmount(line);

        if (amount != null) {
          amounts.add(amount);
        }
      }
    }

    if (amounts.length >= 4 &&
        text.toLowerCase().contains('grand total') &&
        text.toLowerCase().contains('cgst') &&
        text.toLowerCase().contains('sgst')) {
      final n = amounts.length;

      final subtotal = amounts[n - 4];
      final cgst = amounts[n - 3];
      final sgst = amounts[n - 2];
      final total = amounts[n - 1];

      if ((subtotal + cgst + sgst - total).abs() < 0.02) {
        return total;
      }
    }

    return null;
  }

  // Automatic expense category
  String detectCategory(String text) {
    text = text.toLowerCase();

    final categories = {
      'Food': [
        'a2b', 'restaurant', 'hotel',
        'biryani', 'coffee', 'tiffin',
        'pizza', 'cafe', 'food', 'tea',
        'sweets', 'snacks', 'bakery',
        'breakfast', 'lunch', 'dinner'
      ],

      'Transport': [
        'petrol', 'diesel', 'fuel',
        'uber', 'ola', 'bus', 'parking',
        'railway', 'toll'
      ],

      'Shopping': [
        'supermarket', 'mart', 'zudio',
        'trends', 'clothing', 'grocery',
        'fashion', 'retail', 'textiles'
      ],

      'Education': [
        'college', 'school', 'tuition',
        'course', 'books', 'stationery'
      ],

      'Entertainment': [
        'cinema', 'movie', 'theatre',
        'gaming', 'netflix', 'multiplex'
      ],
    };

    for (final entry in categories.entries) {
      if (entry.value.any(
        (word) => text.contains(word),
      )) {
        return entry.key;
      }
    }

    return 'Other';
  }
}
