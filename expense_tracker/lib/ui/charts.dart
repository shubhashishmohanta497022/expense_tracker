import 'package:flutter/material.dart';
import 'package:expense_tracker/models/expense.dart';
import 'package:expense_tracker/services/db_service.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';

class ChartsScreen extends StatefulWidget {
  const ChartsScreen({super.key});

  @override
  State<ChartsScreen> createState() => _ChartsScreenState();
}

class _ChartsScreenState extends State<ChartsScreen> {
  late Future<List<Expense>> _expensesFuture;
  int _selectedUserId = 0; // 0 for All Users
  int _selectedYear = DateTime.now().year;

  @override
  void initState() {
    super.initState();
    _expensesFuture = DbService.instance.getAllExpenses();
  }

  void _filterExpenses() {
    if (_selectedUserId == 0) {
      _expensesFuture = DbService.instance.getAllExpenses();
    } else {
      _expensesFuture = DbService.instance.getExpensesForUser(_selectedUserId);
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Charts & Analytics'),
      ),
      body: FutureBuilder<List<Expense>>(
        future: _expensesFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          } else if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(child: Text('No expense data to display.'));
          }

          final allExpenses = snapshot.data!;
          final filteredExpenses = allExpenses.where((exp) => exp.date.year == _selectedYear).toList();
          final summary = _calculateSummary(filteredExpenses);
          final monthlyData = _prepareMonthlyData(filteredExpenses);

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildFilterControls(),
                const SizedBox(height: 24),
                _buildSummaryCards(summary),
                const SizedBox(height: 24),
                _buildMonthlyChart(monthlyData),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildFilterControls() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            DropdownButton<int>(
              value: _selectedUserId,
              underline: const SizedBox(),
              items: const [
                DropdownMenuItem(value: 0, child: Text('All Users')),
                DropdownMenuItem(value: 1, child: Text('Person 1')),
                DropdownMenuItem(value: 2, child: Text('Person 2')),
                DropdownMenuItem(value: 3, child: Text('Person 3')),
              ],
              onChanged: (value) {
                if (value != null) {
                  setState(() {
                    _selectedUserId = value;
                    _filterExpenses();
                  });
                }
              },
            ),
            DropdownButton<int>(
              value: _selectedYear,
              underline: const SizedBox(),
              items: List.generate(5, (index) => DateTime.now().year - index)
                  .map((year) => DropdownMenuItem(value: year, child: Text(year.toString())))
                  .toList(),
              onChanged: (value) {
                if (value != null) {
                  setState(() {
                    _selectedYear = value;
                  });
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  Map<String, double> _calculateSummary(List<Expense> expenses) {
    double credit = 0.0;
    double debit = 0.0;
    for (var exp in expenses) {
      if (exp.type == 'credit') {
        credit += exp.amount;
      } else {
        debit += exp.amount;
      }
    }
    return {'credit': credit, 'debit': debit, 'net': credit - debit};
  }

  List<Map<String, double>> _prepareMonthlyData(List<Expense> expenses) {
    List<Map<String, double>> data = List.generate(12, (_) => {'credit': 0.0, 'debit': 0.0});
    for (var exp in expenses) {
      final monthIndex = exp.date.month - 1;
      if (exp.type == 'credit') {
        data[monthIndex]['credit'] = (data[monthIndex]['credit'] ?? 0) + exp.amount;
      } else {
        data[monthIndex]['debit'] = (data[monthIndex]['debit'] ?? 0) + exp.amount;
      }
    }
    return data;
  }

  Widget _buildSummaryCards(Map<String, double> summary) {
    return Row(
      children: [
        Expanded(child: _summaryCard('Total Credit', summary['credit']!, Colors.green)),
        const SizedBox(width: 16),
        Expanded(child: _summaryCard('Total Debit', summary['debit']!, Colors.red)),
        const SizedBox(width: 16),
        Expanded(child: _summaryCard('Net Balance', summary['net']!, Colors.blue)),
      ],
    );
  }

  Widget _summaryCard(String title, double amount, Color color) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
            const SizedBox(height: 8),
            Text(
              '₹${amount.toStringAsFixed(2)}',
              style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 16),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMonthlyChart(List<Map<String, double>> monthlyData) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Monthly Overview',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 20),
        SizedBox(
          height: 300,
          child: BarChart(
            BarChartData(
              alignment: BarChartAlignment.spaceAround,
              maxY: _calculateMaxY(monthlyData),
              barGroups: _createBarGroups(monthlyData),
              titlesData: FlTitlesData(
                bottomTitles: AxisTitles(sideTitles: _bottomTitles),
                leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 40)),
                topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              ),
              borderData: FlBorderData(show: false),
              gridData: FlGridData(show: true, drawVerticalLine: false, horizontalInterval: _calculateMaxY(monthlyData)/5),
              barTouchData: BarTouchData(
                  touchTooltipData: BarTouchTooltipData(
                      getTooltipColor: (group) => Colors.blueGrey,
                      getTooltipItem: (group, groupIndex, rod, rodIndex) {
                        String label = rodIndex == 0 ? 'Credit' : 'Debit';
                        return BarTooltipItem(
                            '$label\n₹${rod.toY.round()}',
                            const TextStyle(color: Colors.white)
                        );
                      }
                  )
              ),
            ),
          ),
        ),
      ],
    );
  }

  double _calculateMaxY(List<Map<String, double>> data) {
    double maxY = 0.0;
    for (var monthData in data) {
      if (monthData['credit']! > maxY) maxY = monthData['credit']!;
      if (monthData['debit']! > maxY) maxY = monthData['debit']!;
    }
    return maxY * 1.2; // Add 20% padding
  }

  List<BarChartGroupData> _createBarGroups(List<Map<String, double>> monthlyData) {
    return List.generate(12, (i) {
      final credit = monthlyData[i]['credit']!;
      final debit = monthlyData[i]['debit']!;
      return BarChartGroupData(
        x: i,
        barRods: [
          BarChartRodData(toY: credit, color: Colors.green, width: 12),
          BarChartRodData(toY: debit, color: Colors.red, width: 12),
        ],
      );
    });
  }

  SideTitles get _bottomTitles => SideTitles(
    showTitles: true,
    getTitlesWidget: (value, meta) {
      final months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
      return Text(months[value.toInt()], style: const TextStyle(fontSize: 10));
    },
  );
}


