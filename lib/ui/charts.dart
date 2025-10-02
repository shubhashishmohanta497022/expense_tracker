import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:expense_tracker/services/db_service.dart';
import 'package:expense_tracker/models/expense.dart';

class ChartsScreen extends StatefulWidget {
  const ChartsScreen({super.key});

  @override
  State<ChartsScreen> createState() => _ChartsScreenState();
}

class _ChartsScreenState extends State<ChartsScreen> {
  late Future<List<Expense>> _allExpensesFuture;
  int _selectedYear = DateTime.now().year;
  int? _selectedUser; // null for "All Users"

  // A list of years to show in the dropdown, e.g., from 2020 to current year
  final List<int> _yearList = List.generate(DateTime.now().year - 2019, (index) => DateTime.now().year - index);

  @override
  void initState() {
    super.initState();
    _allExpensesFuture = DbService.instance.getAllExpenses();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Charts & Analytics'),
      ),
      body: FutureBuilder<List<Expense>>(
        future: _allExpensesFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(child: Text('No expense data to show.'));
          }

          final allExpenses = snapshot.data!;
          final filteredExpenses = _getFilteredExpenses(allExpenses);
          final summary = _calculateSummary(filteredExpenses);

          return ListView(
            padding: const EdgeInsets.all(16.0),
            children: [
              _buildFilterControls(),
              const SizedBox(height: 24),
              _buildSummaryCards(summary),
              const SizedBox(height: 24),
              _buildMonthlyChart(filteredExpenses),
            ],
          );
        },
      ),
    );
  }

  List<Expense> _getFilteredExpenses(List<Expense> allExpenses) {
    return allExpenses.where((exp) {
      final yearMatch = exp.date.year == _selectedYear;
      final userMatch = _selectedUser == null || exp.userId == _selectedUser;
      return yearMatch && userMatch;
    }).toList();
  }

  Map<String, double> _calculateSummary(List<Expense> expenses) {
    double totalCredit = expenses.where((e) => e.type == 'credit').fold(0.0, (sum, e) => sum + e.amount);
    double totalDebit = expenses.where((e) => e.type == 'debit').fold(0.0, (sum, e) => sum + e.amount);
    return {
      'total': totalCredit + totalDebit,
      'credit': totalCredit,
      'debit': totalDebit,
      'net': totalCredit - totalDebit,
    };
  }

  Widget _buildFilterControls() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: DropdownButton<int?>(
                isExpanded: true,
                value: _selectedUser,
                underline: const SizedBox(),
                hint: const Text('All Users'),
                items: [
                  const DropdownMenuItem<int?>(value: null, child: Text('All Users')),
                  ...[1, 2, 3].map((user) => DropdownMenuItem<int?>(
                    value: user,
                    child: Text('Person $user'),
                  )).toList(),
                ],
                onChanged: (value) {
                  setState(() {
                    _selectedUser = value;
                  });
                },
              ),
            ),
            const SizedBox(width: 20),
            Expanded(
              child: DropdownButton<int>(
                isExpanded: true,
                value: _selectedYear,
                underline: const SizedBox(),
                items: _yearList.map((year) => DropdownMenuItem<int>(
                  value: year,
                  child: Text(year.toString()),
                )).toList(),
                onChanged: (value) {
                  if (value != null) {
                    setState(() {
                      _selectedYear = value;
                    });
                  }
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryCards(Map<String, double> summary) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _summaryCard('Total Credit', '₹${summary['credit']!.toStringAsFixed(2)}', Colors.green),
            _summaryCard('Total Debit', '₹${summary['debit']!.toStringAsFixed(2)}', Colors.red),
          ],
        ),
        const SizedBox(height: 16),
        Card(
          color: Colors.blue.shade50,
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text('Net Balance: ', style: TextStyle(fontSize: 18, color: Colors.blue.shade800)),
                Text('₹${summary['net']!.toStringAsFixed(2)}', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.blue.shade900)),
              ],
            ),
          ),
        )
      ],
    );
  }

  Widget _summaryCard(String title, String value, Color color) {
    return Expanded(
      child: Card(
        color: color.withAlpha(26), // Replaced withOpacity with withAlpha
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            children: [
              Text(title, style: TextStyle(color: color, fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              Text(value, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: color)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMonthlyChart(List<Expense> expenses) {
    final monthlyData = _prepareMonthlyData(expenses);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Monthly Overview', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 24),
            SizedBox(
              height: 250,
              child: BarChart(
                BarChartData(
                  alignment: BarChartAlignment.spaceAround,
                  maxY: monthlyData['maxAmount'],
                  barTouchData: BarTouchData(
                      touchTooltipData: BarTouchTooltipData(
                        getTooltipColor: (group) => Colors.blueGrey,
                      )
                  ),
                  titlesData: FlTitlesData(
                    leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        getTitlesWidget: (value, meta) {
                          const style = TextStyle(fontSize: 10);
                          String text;
                          switch (value.toInt()) {
                            case 0: text = 'Jan'; break;
                            case 1: text = 'Feb'; break;
                            case 2: text = 'Mar'; break;
                            case 3: text = 'Apr'; break;
                            case 4: text = 'May'; break;
                            case 5: text = 'Jun'; break;
                            case 6: text = 'Jul'; break;
                            case 8: text = 'Sep'; break;
                            case 7: text = 'Aug'; break;
                            case 9: text = 'Oct'; break;
                            case 10: text = 'Nov'; break;
                            case 11: text = 'Dec'; break;
                            default: text = '';
                          }
                          return SideTitleWidget(axisSide: meta.axisSide, child: Text(text, style: style));
                        },
                        reservedSize: 28,
                      ),
                    ),
                  ),
                  borderData: FlBorderData(show: false),
                  barGroups: monthlyData['barGroups'],
                  gridData: const FlGridData(show: false),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Map<String, dynamic> _prepareMonthlyData(List<Expense> expenses) {
    final List<BarChartGroupData> barGroups = [];
    final monthlyCredit = List<double>.filled(12, 0.0);
    final monthlyDebit = List<double>.filled(12, 0.0);
    double maxAmount = 0;

    for (var expense in expenses) {
      int monthIndex = expense.date.month - 1;
      if (expense.type == 'credit') {
        monthlyCredit[monthIndex] += expense.amount;
      } else {
        monthlyDebit[monthIndex] += expense.amount;
      }
    }

    for (int i = 0; i < 12; i++) {
      final credit = monthlyCredit[i];
      final debit = monthlyDebit[i];
      if (credit > maxAmount) maxAmount = credit;
      if (debit > maxAmount) maxAmount = debit;

      barGroups.add(
        BarChartGroupData(
          x: i,
          barRods: [
            BarChartRodData(toY: credit, color: Colors.green, width: 8),
            BarChartRodData(toY: debit, color: Colors.red, width: 8),
          ],
        ),
      );
    }

    return {
      'barGroups': barGroups,
      'maxAmount': maxAmount == 0 ? 100 : maxAmount * 1.2, // Add some padding to the top
    };
  }
}


