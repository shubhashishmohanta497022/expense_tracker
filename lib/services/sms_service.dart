import 'package:expense_tracker/services/db_service.dart';
import 'package:expense_tracker/models/expense.dart';
import 'package:telephony/telephony.dart';
import 'package:uuid/uuid.dart';

class SmsService {
  final Telephony telephony = Telephony.instance;
  bool isListening = false;

  void startListening(int currentUserId) {
    if (isListening) return;

    telephony.listenIncomingSms(
      onNewMessage: (SmsMessage message) {
        _parseSms(message.body ?? '', currentUserId);
      },
      onBackgroundMessage: onBackgroundMessage,
    );
    isListening = true;
  }

  void stopListening() {
    // The package doesn't have a dedicated stop method,
    // listening stops when the app is terminated.
    // We'll just update our internal state.
    isListening = false;
  }

  void _parseSms(String message, int userId) async {
    // This is a simplified parser. A real-world app would need a more robust solution.
    final RegExp debitPattern = RegExp(r'(?:debited|spent)\s*(?:by|for)\s*(?:INR|Rs\.?)\s*([\d,\.]+)');
    final RegExp creditPattern = RegExp(r'credited\s*(?:with|by)\s*(?:INR|Rs\.?)\s*([\d,\.]+)');

    Match? debitMatch = debitPattern.firstMatch(message);
    Match? creditMatch = creditPattern.firstMatch(message);

    double? amount;
    String? type;
    String description = "Transaction from SMS";

    if (debitMatch != null) {
      amount = double.tryParse(debitMatch.group(1)!.replaceAll(',', ''));
      type = 'debit';
    } else if (creditMatch != null) {
      amount = double.tryParse(creditMatch.group(1)!.replaceAll(',', ''));
      type = 'credit';
    }

    if (amount != null && type != null) {
      final newExpense = Expense(
        id: const Uuid().v4(),
        userId: userId,
        amount: amount,
        description: description,
        type: type,
        date: DateTime.now(),
        lastUpdated: DateTime.now().millisecondsSinceEpoch ~/ 1000,
      );
      // Here you would typically show a notification or a dialog to the user to confirm
      // For this example, we'll add it directly to the database.
      await DbService.instance.insertExpense(newExpense);
    }
  }
}

// This function must be top-level (outside of any class)
@pragma('vm:entry-point')
void onBackgroundMessage(SmsMessage message) {
  // Handle background messages here.
  // Be aware of limitations on background processing.
  // For this app, we might not need complex background handling.
}


