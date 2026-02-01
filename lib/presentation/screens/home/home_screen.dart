import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../data/models/expense_model.dart';
import '../../../providers/expense_provider.dart';
import '../../../providers/user_provider.dart';
import '../balances/balances_screen.dart';
import '../expenses/unified_expenses_screen.dart';
import '../people/people_screen.dart';
import '../settings/settings_screen.dart';

/// Main home screen with bottom navigation
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  static const platform = MethodChannel('com.example.expense_splitter/widget');
  int _currentIndex = 0;
  bool _hasCheckedWidget = false;

  final List<Widget> _screens = const [
    UnifiedExpensesScreen(),
    BalancesScreen(),
    PeopleScreen(),
    SettingsScreen(),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Check for widget data when screen loads
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkAndSaveWidgetData();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Check when app comes to foreground
    if (state == AppLifecycleState.resumed && !_hasCheckedWidget) {
      _checkAndSaveWidgetData();
    }
  }

  Future<void> _checkAndSaveWidgetData() async {
    if (_hasCheckedWidget) return;

    try {
      debugPrint('HomeScreen: Checking for widget data...');
      final data = await platform.invokeMethod('getWidgetData');

      if (data != null && mounted) {
        debugPrint('HomeScreen: Widget data found: $data');
        _hasCheckedWidget = true;
        await _saveWidgetExpense(data);
      } else {
        debugPrint('HomeScreen: No widget data found');
      }
    } catch (e) {
      debugPrint('HomeScreen: Error checking widget data: $e');
    }
  }

  Future<void> _saveWidgetExpense(Map<dynamic, dynamic> data) async {
    try {
      final expenseProvider = context.read<ExpenseProvider>();
      final userProvider = context.read<UserProvider>();

      final currentUser = userProvider.currentUser;
      if (currentUser == null) {
        debugPrint('HomeScreen: No current user found');
        return;
      }

      final title = data['title'] as String? ?? 'Expense';
      final amount = double.tryParse(data['amount'] as String? ?? '0') ?? 0;
      final numberOfPeople =
          int.tryParse(data['people'] as String? ?? '1') ?? 1;

      // Guard against invalid values
      if (amount <= 0 || numberOfPeople < 1) {
        debugPrint(
          'HomeScreen: Invalid widget data - amount=$amount, people=$numberOfPeople',
        );
        return;
      }

      // Calculate equal split with flooring to whole number (remainder is unsplittable)
      final amountPerPerson = (amount / numberOfPeople).floor().toDouble();

      debugPrint(
        'HomeScreen: Saving expense - Title: $title, Amount: $amount, People: $numberOfPeople',
      );

      // Create participants (equal split - remainder is unsplittable)
      // Note: In unified system, we'll use simple mode logic
      final participants = <Participant>[
        // Payer (first participant, marked as paid)
        Participant(
          userId: currentUser.id,
          amount: amountPerPerson,
          isPaid: true,
        ),
        // Other participants with anonymous IDs (encoded names)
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
      final expense = await expenseProvider.createExpense(
        title: title,
        amount: amount,
        paidBy: currentUser.id,
        splitType: SplitType.equal,
        participants: participants,
        date: DateTime.now(),
      );

      if (expense != null) {
        debugPrint(
          'HomeScreen: Expense saved successfully with ID: ${expense.id}',
        );

        if (mounted) {
          // Switch to expenses tab to show the new expense
          setState(() {
            _currentIndex = 0;
          });

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('✓ Expense "$title" saved!'),
              backgroundColor: Colors.green,
              duration: const Duration(seconds: 3),
              action: SnackBarAction(
                label: 'View',
                textColor: Colors.white,
                onPressed: () {
                  setState(() {
                    _currentIndex = 0;
                  });
                },
              ),
            ),
          );
        }
      } else {
        debugPrint('HomeScreen: Failed to save expense');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Failed to save expense'),
              backgroundColor: Colors.red,
              duration: Duration(seconds: 3),
            ),
          );
        }
      }
    } catch (e) {
      debugPrint('HomeScreen: Error saving widget expense: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _currentIndex, children: _screens),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) {
          setState(() => _currentIndex = index);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long),
            label: 'Expenses',
          ),
          NavigationDestination(
            icon: Icon(Icons.account_balance_wallet_outlined),
            selectedIcon: Icon(Icons.account_balance_wallet),
            label: 'Balances',
          ),
          NavigationDestination(
            icon: Icon(Icons.people_outlined),
            selectedIcon: Icon(Icons.people),
            label: 'People',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings),
            label: 'Settings',
          ),
        ],
      ),
    );
  }
}
