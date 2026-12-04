import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/services/receipt_scanner.dart';

void main() {
  test('Receipt category detection', () {
    final scanner = ReceiptScanner();

    expect(
      scanner.detectCategory('Restaurant Biryani'),
      'Food',
    );
  });

  test('Receipt amount detection', () {
    final scanner = ReceiptScanner();

    expect(
      scanner.detectAmount('Grand Total 250.00'),
      250.0,
    );
  });
}