import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:file_picker/file_picker.dart';
import 'package:expense_tracker/models/expense.dart';
import 'package:expense_tracker/services/db_service.dart';
import 'package:intl/intl.dart';

class ExportImportService {
  Future<String?> exportAllData() async {
    try {
      final expenses = await DbService.instance.getAllExpenses();
      final backupData = {
        'backup_date': DateTime.now().toIso8601String(),
        'device_id': 'device-${DateTime.now().millisecondsSinceEpoch}',
        'expenses': expenses.map((e) => e.toMap()).toList(),
      };
      final jsonString = jsonEncode(backupData);

      final directory = await getApplicationDocumentsDirectory();
      final timestamp = DateFormat('yyyy-MM-dd_HH-mm-ss').format(DateTime.now());
      final path = '${directory.path}/backup_$timestamp.json';
      final file = File(path);
      await file.writeAsString(jsonString);
      return path;
    } catch (e) {
      print("Error exporting data: $e");
      return null;
    }
  }

  Future<bool> importData() async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['json'],
      );

      if (result != null) {
        final file = File(result.files.single.path!);
        final jsonString = await file.readAsString();
        final data = jsonDecode(jsonString);
        final List<dynamic> expenseList = data['expenses'];
        final expenses = expenseList.map((e) => Expense.fromMap(e)).toList();

        // Here you should ask user to merge or overwrite.
        // For simplicity, we merge.
        await DbService.instance.mergeExpenses(expenses);
        return true;
      }
      return false;
    } catch (e) {
      print("Error importing data: $e");
      return false;
    }
  }

  Future<bool> restoreFromBackup() async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['json'],
      );

      if (result != null) {
        final file = File(result.files.single.path!);
        final jsonString = await file.readAsString();
        final data = jsonDecode(jsonString);
        final List<dynamic> expenseList = data['expenses'];
        final expenses = expenseList.map((e) => Expense.fromMap(e)).toList();

        // Overwrite database
        await DbService.instance.clearDatabase();
        for (final expense in expenses) {
          await DbService.instance.insertExpense(expense);
        }
        return true;
      }
      return false;
    } catch(e) {
      print("Error restoring from backup: $e");
      return false;
    }
  }
}
