import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../models/transaction.dart';

class ReportsScreen extends StatefulWidget {
  final Stream<List<Transaction>> transactionStream;

  const ReportsScreen({
    super.key,
    required this.transactionStream,
  });

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  DateTime selectedMonth = DateTime.now();
  String? selectedCategory;

  final colors = [
    const Color(0xFF9B6DFF),
    const Color(0xFF00D4AA),
    const Color(0xFFFFB74D),
    const Color(0xFFFF6482),
    const Color(0xFF42A5F5),
    const Color(0xFFEC78FF),
  ];

  String money(double amount) {
    return '₹${amount.toStringAsFixed(2)}';
  }

  void changeMonth(int value) {
    setState(() {
      selectedMonth = DateTime(
        selectedMonth.year,
        selectedMonth.month + value,
      );
      selectedCategory = null;
    });
  }

  Widget summaryCard(
    String title,
    double amount,
    Color color,
    IconData icon,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF222132),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 28),
          const SizedBox(width: 15),
          Expanded(child: Text(title)),
          Text(
            money(amount),
            style: TextStyle(
              color: color,
              fontSize: 19,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Spending Analytics'),
        centerTitle: true,
      ),
      body: StreamBuilder<List<Transaction>>(
        stream: widget.transactionStream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Text('Error: ${snapshot.error}'),
            );
          }

          if (!snapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          final transactions = snapshot.data!
              .where((t) =>
                  t.date.month == selectedMonth.month &&
                  t.date.year == selectedMonth.year)
              .toList();

          double income = 0;
          double expenses = 0;

          final Map<String, double> categories = {};

          for (final t in transactions) {
            if (t.isIncome) {
              income += t.amount;
            } else {
              expenses += t.amount;

              categories[t.category] =
                  (categories[t.category] ?? 0) + t.amount;
            }
          }

          final entries = categories.entries.toList()
            ..sort((a, b) => b.value.compareTo(a.value));

          final activeCategory =
              categories.containsKey(selectedCategory)
                  ? selectedCategory
                  : null;

          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 650),
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF222132),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Row(
                      mainAxisAlignment:
                          MainAxisAlignment.spaceBetween,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.chevron_left),
                          onPressed: () => changeMonth(-1),
                        ),
                        Text(
                          MaterialLocalizations.of(context)
                              .formatMonthYear(selectedMonth),
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.chevron_right),
                          onPressed: () => changeMonth(1),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 25),

                  const Text(
                    'Expense Overview',
                    style: TextStyle(
                      fontSize: 23,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 20),

                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: const Color(0xFF222132),
                      borderRadius: BorderRadius.circular(25),
                    ),
                    child: categories.isEmpty
                        ? const SizedBox(
                            height: 200,
                            child: Center(
                              child: Text(
                                'No expenses this month',
                              ),
                            ),
                          )
                        : SizedBox(
                            height: 240,
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                PieChart(
                                  PieChartData(
                                    centerSpaceRadius: 65,
                                    sectionsSpace: 3,
                                    startDegreeOffset: -90,
                                    pieTouchData: PieTouchData(
                                      touchCallback:
                                          (event, response) {
                                        if (event is! FlTapUpEvent) {
                                          return;
                                        }

                                        final index = response
                                            ?.touchedSection
                                            ?.touchedSectionIndex;

                                        if (index == null ||
                                            index < 0 ||
                                            index >= entries.length) {
                                          return;
                                        }

                                        final name =
                                            entries[index].key;

                                        setState(() {
                                          selectedCategory =
                                              selectedCategory == name
                                                  ? null
                                                  : name;
                                        });
                                      },
                                    ),
                                    sections: List.generate(
                                      entries.length,
                                      (index) {
                                        final entry = entries[index];

                                        final selected =
                                            activeCategory == entry.key;

                                        return PieChartSectionData(
                                          color: colors[
                                              index % colors.length],
                                          value: entry.value,
                                          radius: selected ? 48 : 38,
                                          showTitle: false,
                                        );
                                      },
                                    ),
                                  ),
                                ),

                                IgnorePointer(
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        activeCategory ??
                                            'Total Spent',
                                        style: const TextStyle(
                                          color: Colors.white60,
                                          fontSize: 12,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      SizedBox(
                                        width: 120,
                                        child: FittedBox(
                                          fit: BoxFit.scaleDown,
                                          child: Text(
                                            money(
                                              activeCategory == null
                                                  ? expenses
                                                  : categories[
                                                      activeCategory]!,
                                            ),
                                            style: const TextStyle(
                                              fontSize: 22,
                                              fontWeight:
                                                  FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                  ),

                  const SizedBox(height: 25),

                  const Text(
                    'Monthly Summary',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 15),

                  summaryCard(
                    'Income',
                    income,
                    Colors.greenAccent,
                    Icons.south_west_rounded,
                  ),

                  summaryCard(
                    'Expenses',
                    expenses,
                    Colors.redAccent,
                    Icons.north_east_rounded,
                  ),

                  summaryCard(
                    'Net Savings',
                    income - expenses,
                    income >= expenses
                        ? Colors.purpleAccent
                        : Colors.redAccent,
                    Icons.savings_outlined,
                  ),

                  const SizedBox(height: 20),

                  const Text(
                    'Category Breakdown',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 15),

                  if (entries.isEmpty)
                    const Text('No spending data available'),

                  ...List.generate(entries.length, (index) {
                    final entry = entries[index];
                    final color = colors[index % colors.length];
                    final percentage = entry.value / expenses;

                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: const Color(0xFF222132),
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              CircleAvatar(
                                radius: 6,
                                backgroundColor: color,
                              ),
                              const SizedBox(width: 10),
                              Expanded(child: Text(entry.key)),
                              Text(
                                money(entry.value),
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 12),

                          LinearProgressIndicator(
                            value: percentage,
                            color: color,
                            minHeight: 8,
                            borderRadius: BorderRadius.circular(10),
                            backgroundColor:
                                const Color(0xFF39364B),
                          ),

                          const SizedBox(height: 8),

                          Align(
                            alignment: Alignment.centerRight,
                            child: Text(
                              '${(percentage * 100).toStringAsFixed(1)}%',
                              style: TextStyle(color: color),
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}