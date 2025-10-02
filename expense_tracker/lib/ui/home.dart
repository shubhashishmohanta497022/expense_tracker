import 'package:flutter/material.dart';
import 'package:expense_tracker/models/expense.dart';
import 'package:expense_tracker/services/db_service.dart';
import 'package:expense_tracker/ui/add_edit_expense.dart';
import 'package:expense_tracker/ui/charts.dart';
import 'package:expense_tracker/ui/backup_restore.dart';
import 'package:expense_tracker/ui/settings.dart'; // We'll need a way to get here, maybe an icon
import 'package:intl/intl.dart';
import 'package:collection/collection.dart'; // For groupBy

class HomeScreen extends StatefulWidget {
  final int userId;
  final String userName;

  const HomeScreen({super.key, required this.userId, required this.userName});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late Future<List<Expense>> _expensesFuture;
  Map<String, double> _monthlySummary = {'credit': 0.0, 'debit': 0.0, 'net': 0.0};

  @override
  void initState() {
    super.initState();
    _refreshExpenses();
  }

  void _refreshExpenses() {
    _expensesFuture = DbService.instance.getExpensesForUser(widget.userId);
    _calculateMonthlySummary();
    setState(() {});
  }

  void _calculateMonthlySummary() async {
    final now = DateTime.now();
    final allExpenses = await DbService.instance.getExpensesForUser(widget.userId);

    double credit = 0.0;
    double debit = 0.0;

    for (var exp in allExpenses) {
      if (exp.date.month == now.month && exp.date.year == now.year) {
        if (exp.type == 'credit') {
          credit += exp.amount;
        } else {
          debit += exp.amount;
        }
      }
    }

    setState(() {
      _monthlySummary = {
        'credit': credit,
        'debit': debit,
        'net': credit - debit,
      };
    });
  }

  // Helper to get an icon based on description
  IconData _getIconForExpense(String description) {
    final desc = description.toLowerCase();
    if (desc.contains('food') || desc.contains('restaurant') || desc.contains('grocery')) {
      return Icons.restaurant_menu;
    } else if (desc.contains('shopping') || desc.contains('cloth')) {
      return Icons.shopping_bag_outlined;
    } else if (desc.contains('transport') || desc.contains('fuel') || desc.contains('cab')) {
      return Icons.directions_car_outlined;
    } else {
      return Icons.receipt_long_outlined;
    }
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F7F8),
      appBar: AppBar(
        title: Text(widget.userName),
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            onPressed: () {
              // Placeholder for navigating to a new LAN Sync screen or settings
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => SettingsScreen(userId: widget.userId)),
              );
            },
          ),
        ],
      ),
      body: Column(
        children: [
          _buildMonthlySummaryCard(),
          _buildActionButtons(),
          Expanded(
            child: FutureBuilder<List<Expense>>(
              future: _expensesFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                } else if (snapshot.hasError) {
                  return Center(child: Text('Error: ${snapshot.error}'));
                } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
                  return const Center(child: Text('No expenses yet. Add one!'));
                }

                final expenses = snapshot.data!;
                final groupedExpenses = groupBy(expenses, (Expense e) => DateFormat('yyyy-MM-dd').format(e.date));

                return ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: groupedExpenses.length,
                  itemBuilder: (context, index) {
                    final dateString = groupedExpenses.keys.elementAt(index);
                    final expensesForDay = groupedExpenses[dateString]!;
                    final date = DateTime.parse(dateString);

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(top: 24.0, bottom: 8.0, left: 8.0),
                          child: Text(
                            DateFormat.yMMMd().format(date),
                            style: TextStyle(color: Colors.grey.shade600, fontWeight: FontWeight.bold),
                          ),
                        ),
                        ...expensesForDay.map((expense) => _buildExpenseListItem(expense)).toList(),
                      ],
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          await Navigator.of(context).push(
            MaterialPageRoute(
              builder: (context) => AddEditExpenseScreen(userId: widget.userId),
            ),
          );
          _refreshExpenses();
        },
        backgroundColor: Colors.orange,
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }

  Widget _buildMonthlySummaryCard() {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF4A90E2),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF4A90E2).withOpacity(0.4),
            blurRadius: 15,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'This Month',
            style: TextStyle(color: Colors.white70, fontSize: 14),
          ),
          const SizedBox(height: 8),
          Text(
            '₹${_monthlySummary['net']?.toStringAsFixed(2)}',
            style: const TextStyle(color: Colors.white, fontSize: 36, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _summaryItem(Icons.arrow_upward, 'Credit', _monthlySummary['credit'] ?? 0.0, Colors.greenAccent),
              _summaryItem(Icons.arrow_downward, 'Debit', _monthlySummary['debit'] ?? 0.0, Colors.redAccent),
            ],
          )
        ],
      ),
    );
  }

  Widget _summaryItem(IconData icon, String label, double value, Color color) {
    return Row(
      children: [
        Icon(icon, color: color, size: 18),
        const SizedBox(width: 8),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(color: Colors.white70, fontSize: 12)),
            Text('₹${value.toStringAsFixed(2)}', style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600)),
          ],
        )
      ],
    );
  }

  Widget _buildActionButtons() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
      child: Row(
        children: [
          Expanded(
            child: _actionButton(Icons.bar_chart_outlined, 'Charts', () {
              Navigator.of(context).push(MaterialPageRoute(builder: (_) => ChartsScreen()));
            }),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: _actionButton(Icons.backup_outlined, 'Backup', () {
              Navigator.of(context).push(MaterialPageRoute(builder: (_) => const BackupRestoreScreen()));
            }),
          ),
        ],
      ),
    );
  }

  Widget _actionButton(IconData icon, String label, VoidCallback onPressed) {
    return ElevatedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 20),
      label: Text(label),
      style: ElevatedButton.styleFrom(
          foregroundColor: Colors.black87, backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          padding: const EdgeInsets.symmetric(vertical: 12),
          elevation: 2,
          shadowColor: Colors.grey.withOpacity(0.2)
      ),
    );
  }

  Widget _buildExpenseListItem(Expense expense) {
    final isDebit = expense.type == 'debit';
    final amountColor = isDebit ? Colors.red.shade700 : Colors.green.shade700;
    final amountText = '${isDebit ? '-' : '+'}₹${expense.amount.toStringAsFixed(2)}';

    return Card(
      elevation: 1,
      shadowColor: Colors.grey.withOpacity(0.2),
      margin: const EdgeInsets.symmetric(vertical: 6),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        leading: Icon(_getIconForExpense(expense.description ?? ''), color: Theme.of(context).primaryColor),
        title: Text(expense.description ?? 'N/A', style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(DateFormat('h:mm a').format(expense.date)),
        trailing: Text(amountText, style: TextStyle(color: amountColor, fontWeight: FontWeight.bold, fontSize: 16)),
        onTap: () async {
          await Navigator.of(context).push(
            MaterialPageRoute(
              builder: (context) => AddEditExpenseScreen(userId: widget.userId, expense: expense),
            ),
          );
          _refreshExpenses();
        },
      ),
    );
  }
}

