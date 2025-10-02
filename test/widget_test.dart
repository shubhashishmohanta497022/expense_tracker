// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:expense_tracker/main.dart';

void main() {
  testWidgets('App starts and displays user selection screen', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const ExpenseTrackerApp());

    // Verify that the title 'Family Expense Tracker' is present.
    expect(find.text('Family Expense Tracker'), findsOneWidget);

    // Verify that the three person cards are present.
    expect(find.text('Person 1'), findsOneWidget);
    expect(find.text('Person 2'), findsOneWidget);
    expect(find.text('Person 3'), findsOneWidget);
  });
}
