import 'screens/splash_screen.dart';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart' as fs;

import 'firebase_options.dart';
import 'models/transaction.dart';
import 'screens/login_screen.dart';
import 'screens/add_transaction.dart';
import 'screens/reports_screen.dart';
import 'screens/budget_screen.dart';
import 'services/firestore_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  runApp(const SpendWise());
}

class SpendWise extends StatelessWidget {
  const SpendWise({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SpendWise',
      debugShowCheckedModeBanner: false,

      theme: ThemeData(
        brightness: Brightness.dark,
        colorSchemeSeed: Colors.deepPurple,
        scaffoldBackgroundColor:
            const Color(0xFF10101C),
        useMaterial3: true,
      ),

      home: SplashScreen(
        child: StreamBuilder<User?>(
          stream: FirebaseAuth.instance.authStateChanges(),

          builder: (context, snapshot) {

            if (snapshot.hasError) {
              return const Scaffold(
                body: Center(
                  child: Text('Authentication error'),
                ),
              );
            }

            if (snapshot.connectionState ==
                ConnectionState.waiting) {
              return const Scaffold(
                body: Center(
                  child: CircularProgressIndicator(),
                ),
              );
            }

            if (snapshot.hasData) {
              return Dashboard(
                key: ValueKey(snapshot.data!.uid),
                uid: snapshot.data!.uid,
              );
            }

            return const LoginScreen();
          },
        ),
      ),
    );
  }
}

class Dashboard extends StatefulWidget {
  final String uid;

  const Dashboard({
    super.key,
    required this.uid,
  });

  @override
  State<Dashboard> createState() => _DashboardState();
}

class _DashboardState extends State<Dashboard> {
  late final FirestoreService service;
  late final Stream<List<Transaction>> transactionStream;

  late final Stream<
      fs.DocumentSnapshot<Map<String, dynamic>>> budgetStream;

  final Color purple = const Color(0xFFB69CFF);
  final Color cardColor = const Color(0xFF222132);

  @override
  void initState() {
    super.initState();

    service = FirestoreService(widget.uid);
    transactionStream = service.getTransactions();

    final now = DateTime.now();

    final monthId =
        '${now.year}-${now.month.toString().padLeft(2, '0')}';

    budgetStream = fs.FirebaseFirestore.instance
        .collection('users')
        .doc(widget.uid)
        .collection('budgets')
        .doc(monthId)
        .snapshots();
  }

  String money(double amount) {
    return '₹${amount.toStringAsFixed(2)}';
  }

  void showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> addTransaction() async {
    final result = await Navigator.push<Transaction>(
      context,
      MaterialPageRoute(
        builder: (context) => const AddTransaction(),
      ),
    );

    if (result != null && mounted) {
      try {
        await service.addTransaction(result);
        showMessage('Transaction saved successfully');
      } catch (e) {
        showMessage('Unable to save transaction: $e');
      }
    }
  }

  Future<void> deleteTransaction(String id) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Transaction'),
        content: const Text(
          'Are you sure you want to delete this transaction?',
        ),
        actions: [
          TextButton(
            onPressed: () =>
                Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    try {
      await service.deleteTransaction(id);
      showMessage('Transaction deleted');
    } catch (e) {
      showMessage('Unable to delete transaction: $e');
    }
  }

  void openReports() {
    final reportStream = service.getTransactions();

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ReportsScreen(
          transactionStream: reportStream,
        ),
      ),
    );
  }

  void openBudget() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => BudgetScreen(
          uid: widget.uid,
        ),
      ),
    );
  }

  Future<void> openProfile() async {
    final logout = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('My Profile'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircleAvatar(
              radius: 35,
              backgroundColor: purple,
              child: const Icon(
                Icons.person,
                size: 40,
                color: Colors.black,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              FirebaseAuth.instance.currentUser?.email ??
                  'SpendWise User',
            ),
            const SizedBox(height: 10),
            const Text('SpendWise Personal Expense Tracker'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () =>
                Navigator.pop(dialogContext, false),
            child: const Text('Close'),
          ),
          FilledButton.icon(
            onPressed: () =>
                Navigator.pop(dialogContext, true),
            icon: const Icon(Icons.logout),
            label: const Text('Logout'),
          ),
        ],
      ),
    );

    if (logout == true && mounted) {
      try {
        await FirebaseAuth.instance.signOut();
      } catch (e) {
        showMessage('Unable to log out: $e');
      }
    }
  }

  IconData categoryIcon(String category) {
    switch (category.toLowerCase()) {
      case 'food':
        return Icons.restaurant_rounded;
      case 'shopping':
        return Icons.shopping_bag_rounded;
      case 'transport':
        return Icons.directions_car_rounded;
      case 'education':
        return Icons.school_rounded;
      case 'entertainment':
        return Icons.movie_rounded;
      case 'salary':
        return Icons.work_rounded;
      case 'allowance':
        return Icons.account_balance_wallet_rounded;
      case 'freelance':
        return Icons.laptop_rounded;
      default:
        return Icons.payments_rounded;
    }
  }

  Widget balanceItem(
    String title,
    double amount,
    IconData icon,
    Color color,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(width: 5),
            Text(
              title,
              style: const TextStyle(
                color: Colors.white70,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          money(amount),
          style: const TextStyle(
            color: Colors.white,
            fontSize: 19,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget balanceCard(double income, double expenses) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF512DA8),
            Color(0xFF8054C7),
            Color(0xFF9565DC),
          ],
        ),
        borderRadius: BorderRadius.circular(28),
        boxShadow: const [
          BoxShadow(
            color: Color(0x335E35B1),
            blurRadius: 25,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            mainAxisAlignment:
                MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Total Balance',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 16,
                ),
              ),
              Icon(
                Icons.account_balance_wallet_outlined,
                color: Colors.white,
                size: 30,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            money(income - expenses),
            style: const TextStyle(
              fontSize: 38,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 20),
          const Divider(color: Colors.white24),
          const SizedBox(height: 15),
          Row(
            children: [
              Expanded(
                child: balanceItem(
                  'Income',
                  income,
                  Icons.south_west_rounded,
                  Colors.greenAccent,
                ),
              ),
              Expanded(
                child: balanceItem(
                  'Expenses',
                  expenses,
                  Icons.north_east_rounded,
                  Colors.redAccent,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget budgetCard(double monthlyExpenses) {
    return StreamBuilder<
        fs.DocumentSnapshot<Map<String, dynamic>>>(
      stream: budgetStream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Card(
            child: ListTile(
              title: Text('Unable to load monthly budget'),
            ),
          );
        }

        if (!snapshot.hasData) {
          return const Card(
            child: Padding(
              padding: EdgeInsets.all(20),
              child: Center(
                child: CircularProgressIndicator(),
              ),
            ),
          );
        }

        final budget =
            (snapshot.data?.data()?['amount'] as num?)
                    ?.toDouble() ??
                0.0;

        final usage =
            budget > 0 ? monthlyExpenses / budget : 0.0;

        final color = usage >= 1
            ? Colors.redAccent
            : usage >= 0.8
                ? Colors.orangeAccent
                : Colors.greenAccent;

        return InkWell(
          onTap: openBudget,
          borderRadius: BorderRadius.circular(24),
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: cardColor,
              borderRadius: BorderRadius.circular(24),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment:
                      MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Monthly Budget',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Icon(
                      Icons.arrow_forward_ios,
                      color: purple,
                      size: 16,
                    ),
                  ],
                ),
                const SizedBox(height: 15),
                if (budget > 0) ...[
                  LinearProgressIndicator(
                    value:
                        usage.clamp(0.0, 1.0).toDouble(),
                    minHeight: 10,
                    borderRadius: BorderRadius.circular(10),
                    color: color,
                    backgroundColor:
                        const Color(0xFF39364B),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    '${money(monthlyExpenses)} spent '
                    'of ${money(budget)}',
                  ),
                  const SizedBox(height: 5),
                  Text(
                    '${(usage * 100).toStringAsFixed(1)}% used',
                    style: TextStyle(
                      color: color,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ] else
                  Text(
                    'Tap to set your monthly budget',
                    style: TextStyle(color: purple),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget transactionTile(Transaction t) {
    final color = t.isIncome
        ? Colors.greenAccent
        : Colors.redAccent;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(18),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 8,
        ),
        leading: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFF39304D),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(
            categoryIcon(t.category),
            color: purple,
          ),
        ),
        title: Text(
          t.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
        subtitle: Text(
          '${t.category} • ${t.date.day}/${t.date.month}/${t.date.year}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '${t.isIncome ? '+' : '-'}${money(t.amount)}',
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.bold,
              ),
            ),
            IconButton(
              tooltip: 'Delete',
              icon: const Icon(
                Icons.delete_outline,
                size: 19,
              ),
              onPressed: t.id == null
                  ? null
                  : () => deleteTransaction(t.id!),
            ),
          ],
        ),
      ),
    );
  }

  String greeting() {
    final hour = DateTime.now().hour;

    if (hour < 12) return 'Good Morning';
    if (hour < 17) return 'Good Afternoon';
    return 'Good Evening';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: StreamBuilder<List<Transaction>>(
          stream: transactionStream,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Center(
                child: Text(
                  'Database error: ${snapshot.error}',
                ),
              );
            }

            if (!snapshot.hasData) {
              return const Center(
                child: CircularProgressIndicator(),
              );
            }

            final transactions = snapshot.data!;

            final income = transactions
                .where((t) => t.isIncome)
                .fold<double>(
                  0,
                  (sum, t) => sum + t.amount,
                );

            final expenses = transactions
                .where((t) => !t.isIncome)
                .fold<double>(
                  0,
                  (sum, t) => sum + t.amount,
                );

            final now = DateTime.now();

            final monthlyExpenses = transactions
                .where(
                  (t) =>
                      !t.isIncome &&
                      t.date.month == now.month &&
                      t.date.year == now.year,
                )
                .fold<double>(
                  0,
                  (sum, t) => sum + t.amount,
                );

            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: 700,
                ),
                child: ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    Row(
                      mainAxisAlignment:
                          MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment:
                              CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${greeting()} 👋',
                              style: const TextStyle(
                                color: Colors.white60,
                                fontSize: 15,
                              ),
                            ),
                            const SizedBox(height: 5),
                            const Text(
                              'SpendWise',
                              style: TextStyle(
                                fontSize: 32,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        IconButton(
                          onPressed: openProfile,
                          icon: CircleAvatar(
                            radius: 24,
                            backgroundColor:
                                const Color(0xFF332847),
                            child: Icon(
                              Icons.person_outline,
                              color: purple,
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 25),

                    balanceCard(income, expenses),

                    const SizedBox(height: 20),

                    budgetCard(monthlyExpenses),

                    const SizedBox(height: 25),

                    const Text(
                      'Quick Actions',
                      style: TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 15),

                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: addTransaction,
                            icon: const Icon(Icons.add),
                            label: const Text('Add'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: openReports,
                            icon: const Icon(
                              Icons.bar_chart,
                            ),
                            label: const Text('Reports'),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 25),

                    Row(
                      mainAxisAlignment:
                          MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Transactions',
                          style: TextStyle(
                            fontSize: 21,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          '${transactions.length} records',
                          style: TextStyle(color: purple),
                        ),
                      ],
                    ),

                    const SizedBox(height: 15),

                    if (transactions.isEmpty)
                      const Padding(
                        padding: EdgeInsets.all(30),
                        child: Column(
                          children: [
                            Icon(
                              Icons.receipt_long_outlined,
                              size: 55,
                              color: Colors.white38,
                            ),
                            SizedBox(height: 15),
                            Text('No transactions yet'),
                          ],
                        ),
                      ),

                    ...transactions.map(transactionTile),

                    const SizedBox(height: 90),
                  ],
                ),
              ),
            );
          },
        ),
      ),

      floatingActionButton: FloatingActionButton(
        onPressed: addTransaction,
        backgroundColor: const Color(0xFFB69CFF),
        foregroundColor: Colors.black,
        tooltip: 'Add Transaction',
        child: const Icon(Icons.add, size: 30),
      ),

      bottomNavigationBar: NavigationBar(
        backgroundColor: const Color(0xFF1C1B29),
        indicatorColor: const Color(0xFF49356A),
        selectedIndex: 0,
        onDestinationSelected: (index) {
          if (index == 1) {
            openReports();
          } else if (index == 2) {
            openBudget();
          } else if (index == 3) {
            openProfile();
          }
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.pie_chart_outline),
            label: 'Reports',
          ),
          NavigationDestination(
            icon: Icon(
              Icons.account_balance_wallet_outlined,
            ),
            label: 'Budget',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}