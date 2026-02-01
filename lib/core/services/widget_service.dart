import 'package:home_widget/home_widget.dart';
import 'package:flutter/material.dart';
import '../../providers/expense_provider.dart';
import '../../providers/user_provider.dart';
import '../../data/models/expense_model.dart';

/// Service to manage Android home screen widget
class WidgetService {
  static const String _androidWidget = 'ExpenseWidgetProvider';

  /// Initialize the widget
  static Future<void> initialize() async {
    await HomeWidget.setAppGroupId('expense_splitter');
    await updateWidget();
  }

  /// Update widget data
  static Future<void> updateWidget() async {
    try {
      await HomeWidget.saveWidgetData<String>('widget_title', 'Quick Expense');
      await HomeWidget.saveWidgetData<String>(
        'widget_message',
        'Tap to add expense',
      );
      await HomeWidget.updateWidget(
        name: _androidWidget,
        androidName: _androidWidget,
      );
    } catch (e) {
      debugPrint('Error updating widget: $e');
    }
  }

  /// Handle widget click - this will be called from native side
  static Future<void> handleWidgetClick(Uri? uri) async {
    if (uri != null) {
      debugPrint('Widget clicked with URI: $uri');
      // The native side will handle showing the dialog
    }
  }

  /// Save expense from widget
  static Future<bool> saveExpenseFromWidget({
    required String title,
    required double amount,
    required int numberOfPeople,
    required ExpenseProvider expenseProvider,
    required UserProvider userProvider,
  }) async {
    try {
      final currentUser = userProvider.currentUser;
      if (currentUser == null) return false;

      // Validate numberOfPeople
      if (numberOfPeople < 1) return false;

      // Calculate equal split with flooring to whole number (remainder is unsplittable)
      final amountPerPerson = (amount / numberOfPeople).floor().toDouble();

      // Create participants (equal split - remainder is unsplittable)
      final participants = <Participant>[
        // Payer (first participant, marked as paid)
        Participant(
          userId: currentUser.id,
          amount: amountPerPerson,
          isPaid: true,
        ),
        // Other participants with anonymous IDs (encoded names for proper display)
        ...List.generate(
          numberOfPeople - 1,
          (index) => Participant(
            userId: 'anonymous_${Uri.encodeComponent('Person ${index + 1}')}',
            amount: amountPerPerson,
            isPaid: false,
          ),
        ),
      ];

      // Save expense
      await expenseProvider.createExpense(
        title: title,
        amount: amount,
        paidBy: currentUser.id,
        splitType: SplitType.equal,
        participants: participants,
        date: DateTime.now(),
      );

      // Update widget
      await updateWidget();

      return true;
    } catch (e) {
      debugPrint('Error saving expense from widget: $e');
      return false;
    }
  }
}
