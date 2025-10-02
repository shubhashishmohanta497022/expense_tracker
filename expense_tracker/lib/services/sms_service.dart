import 'dart:async';
import 'package:telephony/telephony.dart';
import 'package:expense_tracker/models/expense.dart';
import 'package:expense_tracker/services/db_service.dart';
import 'package:uuid/uuid.dart';

class SmsService {
  final Telephony _telephony = Telephony.instance;
  // The telephony package manages the listener lifecycle automatically.
  // A manual StreamSubscription is no longer provided or needed.

  void startListening(int userId) {
    // This method is void and starts a listener that is active
    // while the app is in the foreground.
    _telephony.listenIncomingSms(
      onNewMessage: (SmsMessage message) {
        // In a real app, you'd show a dialog to the user to confirm.
        // For now, we'll parse and add directly if it matches.
        _parseAndAddExpense(message.body ?? '', userId);
      },
      listenInBackground: false,
    );
  }

  void stopListening() {
    // The telephony package does not provide a public method to stop listening.
    // The listener is automatically handled by the OS and tied to the app's lifecycle.
  }

  void _parseAndAddExpense(String messageBody, int userId) async {
    // Simplified regex for demonstration
    final debitRegex = RegExp(r"(?:INR|Rs\.?|Rs)\s?([\d,\.]+).*debit");
    final creditRegex = RegExp(r"credited\s?with\s?(?:INR|Rs\.?|Rs)\s?([\d,\.]+)");

    RegExpMatch? match;
    String type = '';

    if (debitRegex.hasMatch(messageBody)) {
      match = debitRegex.firstMatch(messageBody);
      type = 'debit';
    } else if (creditRegex.hasMatch(messageBody)) {
      match = creditRegex.firstMatch(messageBody);
      type = 'credit';
    }

    if (match != null && match.group(1) != null) {
      final amountString = match.group(1)!.replaceAll(',', '');
      final amount = double.tryParse(amountString);

      if (amount != null) {
        final newExpense = Expense(
          id: const Uuid().v4(),
          userId: userId,
          amount: amount,
          description: 'From SMS: ${messageBody.substring(0, 30)}...',
          type: type,
          date: DateTime.now(),
          lastUpdated: DateTime.now().millisecondsSinceEpoch ~/ 1000,
        );
        await DbService.instance.insertExpense(newExpense);
        // Here you could trigger a notification to the user
      }
    }
  }
}

