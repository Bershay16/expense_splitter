import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:provider/provider.dart';

import 'core/theme/app_theme.dart';
import 'core/constants/app_constants.dart';
import 'data/models/user_model.dart';
import 'data/models/group_model.dart';
import 'data/models/expense_model.dart';
import 'data/repositories/user_repository.dart';
import 'data/repositories/group_repository.dart';
import 'data/repositories/expense_repository.dart';
import 'providers/theme_provider.dart';
import 'providers/user_provider.dart';
import 'providers/group_provider.dart';
import 'providers/expense_provider.dart';
import 'presentation/screens/home/home_screen.dart';
import 'presentation/screens/onboarding/onboarding_screen.dart';
import 'core/services/widget_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Hive
  await Hive.initFlutter();

  // Register Hive Adapters
  Hive.registerAdapter(UserModelAdapter());
  Hive.registerAdapter(GroupModelAdapter());
  Hive.registerAdapter(ExpenseModelAdapter());
  Hive.registerAdapter(ParticipantAdapter());
  Hive.registerAdapter(SplitTypeAdapter());

  // Initialize Widget
  await WidgetService.initialize();

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        // Theme Provider
        ChangeNotifierProvider(create: (_) => ThemeProvider()..init()),

        // Repositories
        Provider(create: (_) => UserRepository()),
        Provider(create: (_) => GroupRepository()),
        Provider(create: (_) => ExpenseRepository()),

        // User Provider
        ChangeNotifierProxyProvider<UserRepository, UserProvider>(
          create: (context) =>
              UserProvider(context.read<UserRepository>())..init(),
          update: (_, repository, previous) {
            if (previous != null) return previous;
            return UserProvider(repository)..init();
          },
        ),

        // Group Provider
        ChangeNotifierProxyProvider<GroupRepository, GroupProvider>(
          create: (context) =>
              GroupProvider(context.read<GroupRepository>())..init(),
          update: (_, repository, previous) {
            if (previous != null) return previous;
            return GroupProvider(repository)..init();
          },
        ),

        // Expense Provider
        ChangeNotifierProxyProvider<ExpenseRepository, ExpenseProvider>(
          create: (context) =>
              ExpenseProvider(context.read<ExpenseRepository>())..init(),
          update: (_, repository, previous) {
            if (previous != null) return previous;
            return ExpenseProvider(repository)..init();
          },
        ),
      ],
      child: Consumer<ThemeProvider>(
        builder: (context, themeProvider, _) {
          return MaterialApp(
            title: AppConstants.appName,
            debugShowCheckedModeBanner: false,
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: themeProvider.themeMode,
            home: const AppInitializer(),
          );
        },
      ),
    );
  }
}

/// Widget to determine initial screen based on app state
class AppInitializer extends StatefulWidget {
  const AppInitializer({super.key});

  @override
  State<AppInitializer> createState() => _AppInitializerState();
}

class _AppInitializerState extends State<AppInitializer> {
  static const platform = MethodChannel('com.example.expense_splitter/widget');

  @override
  void initState() {
    super.initState();
    // Delay to ensure SharedPreferences are written
    Future.delayed(const Duration(milliseconds: 500), () {
      if (mounted) {
        _checkWidgetData();
      }
    });
  }

  Future<void> _checkWidgetData() async {
    try {
      final data = await platform.invokeMethod('getWidgetData');
      debugPrint('Widget data received: $data');
      if (data != null && mounted) {
        await _saveWidgetExpense(data);
      }
    } catch (e) {
      debugPrint('Error checking widget data: $e');
    }
  }

  Future<void> _saveWidgetExpense(Map<dynamic, dynamic> data) async {
    try {
      // Wait for providers to be fully initialized with retry logic
      int retries = 0;
      const maxRetries = 5;
      const retryDelay = Duration(milliseconds: 200);

      while (retries < maxRetries) {
        if (!mounted) return;

        final userProvider = context.read<UserProvider>();
        if (!userProvider.isLoading && userProvider.currentUser != null) {
          break;
        }

        retries++;
        await Future.delayed(retryDelay);
      }

      if (!mounted) return;

      final expenseProvider = context.read<ExpenseProvider>();
      final userProvider = context.read<UserProvider>();

      final currentUser = userProvider.currentUser;
      if (currentUser == null) {
        debugPrint('No current user found after retries');
        return;
      }

      final title = data['title'] as String? ?? 'Expense';
      final amount = double.tryParse(data['amount'] as String? ?? '0') ?? 0;
      final numberOfPeople =
          int.tryParse(data['people'] as String? ?? '1') ?? 1;

      // Guard against invalid values
      if (amount <= 0 || numberOfPeople < 1) {
        debugPrint(
          'Invalid widget data: amount=$amount, people=$numberOfPeople',
        );
        return;
      }

      // Calculate equal split with flooring to whole number (remainder is unsplittable)
      final amountPerPerson = (amount / numberOfPeople).floor().toDouble();

      debugPrint(
        'Saving expense: $title, amount: $amount, people: $numberOfPeople',
      );

      // Create participants (equal split - remainder is unsplittable)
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

      debugPrint('Expense saved: ${expense?.id}');

      if (mounted && expense != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Expense "$title" saved successfully!'),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } catch (e) {
      debugPrint('Error saving widget expense: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error saving expense: $e'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<UserProvider>(
      builder: (context, userProvider, _) {
        // Show onboarding if no current user
        if (!userProvider.hasCurrentUser && userProvider.users.isEmpty) {
          return const OnboardingScreen();
        }

        // Show home screen
        return const HomeScreen();
      },
    );
  }
}
