import 'package:cloud_firestore/cloud_firestore.dart' as fs;
import '../models/transaction.dart';

class FirestoreService {
  final String uid;

  FirestoreService(this.uid);

  fs.CollectionReference<Map<String, dynamic>>
      get collection => fs.FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('transactions');

  Future<void> addTransaction(Transaction t) async {
    await collection.add({
      'title': t.title,
      'amount': t.amount,
      'category': t.category,
      'isIncome': t.isIncome,
      'date': fs.Timestamp.fromDate(t.date),
    });
  }

  Stream<List<Transaction>> getTransactions() {
    return collection
        .orderBy('date', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        final data = doc.data();

        return Transaction(
          id: doc.id,
          title: data['title'] as String,
          amount: (data['amount'] as num).toDouble(),
          category: data['category'] as String,
          isIncome: data['isIncome'] as bool,
          date: (data['date'] as fs.Timestamp).toDate(),
        );
      }).toList();
    });
  }

  Future<void> deleteTransaction(String id) async {
    await collection.doc(id).delete();
  }
}