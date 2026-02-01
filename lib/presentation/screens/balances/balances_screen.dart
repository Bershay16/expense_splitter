import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/expense_model.dart';
import '../../../providers/expense_provider.dart';
import '../../../providers/user_provider.dart';
import '../expenses/expense_detail_screen.dart';

/// Balance model for tracking who owes what
class BalanceItem {
  final String participantId;
  final String displayName;
  final double amount;
  final List<ExpenseModel> expenses;
  final bool isAnonymous;

  BalanceItem({
    required this.participantId,
    required this.displayName,
    required this.amount,
    required this.expenses,
    this.isAnonymous = false,
  });
}

/// Balances screen showing pending amounts from all expenses
class BalancesScreen extends StatelessWidget {
  const BalancesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Balances'), centerTitle: true),
      body: Consumer2<ExpenseProvider, UserProvider>(
        builder: (context, expenseProvider, userProvider, _) {
          final balances = _calculateBalances(expenseProvider, userProvider);
          final totalPending = balances.fold<double>(
            0,
            (sum, b) => sum + b.amount,
          );

          if (balances.isEmpty) {
            return _buildEmptyState(context);
          }

          return Column(
            children: [
              // Summary Card
              _buildSummaryCard(context, totalPending, balances.length),

              // Balance List
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.only(bottom: 16),
                  itemCount: balances.length,
                  itemBuilder: (context, index) {
                    final balance = balances[index];
                    return _buildBalanceCard(context, balance, index);
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  List<BalanceItem> _calculateBalances(
    ExpenseProvider expenseProvider,
    UserProvider userProvider,
  ) {
    final Map<String, BalanceItem> balanceMap = {};

    for (final expense in expenseProvider.allExpenses) {
      for (final participant in expense.participants) {
        // Skip paid participants
        if (participant.isPaid) continue;

        final key = participant.userId;

        // Get display name
        String displayName;
        bool isAnonymous = false;

        final user = userProvider.getUserById(participant.userId);
        if (user != null) {
          displayName = user.name;
        } else if (participant.userId.startsWith('anonymous_')) {
          isAnonymous = true;
          final encodedPart = participant.userId.replaceFirst('anonymous_', '');
          if (encodedPart.startsWith('person_')) {
            displayName =
                'Person ${int.tryParse(encodedPart.replaceFirst('person_', '')) ?? 0 + 1}';
          } else {
            displayName = Uri.decodeComponent(encodedPart);
          }
        } else {
          displayName = 'Unknown';
          isAnonymous = true;
        }

        if (balanceMap.containsKey(key)) {
          final existing = balanceMap[key]!;
          balanceMap[key] = BalanceItem(
            participantId: key,
            displayName: displayName,
            amount: existing.amount + participant.amount,
            expenses: [...existing.expenses, expense],
            isAnonymous: isAnonymous,
          );
        } else {
          balanceMap[key] = BalanceItem(
            participantId: key,
            displayName: displayName,
            amount: participant.amount,
            expenses: [expense],
            isAnonymous: isAnonymous,
          );
        }
      }
    }

    // Sort by amount (highest first)
    final balances = balanceMap.values.toList();
    balances.sort((a, b) => b.amount.compareTo(a.amount));
    return balances;
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.check_circle_outline,
            size: 80,
            color: AppColors.success.withOpacity(0.5),
          ),
          const SizedBox(height: 16),
          Text(
            'All Settled! 🎉',
            style: Theme.of(
              context,
            ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(
            'No pending balances',
            style: Theme.of(
              context,
            ).textTheme.bodyLarge?.copyWith(color: Colors.grey),
          ),
        ],
      ),
    ).animate().fadeIn(duration: 400.ms).scale(begin: const Offset(0.9, 0.9));
  }

  Widget _buildSummaryCard(
    BuildContext context,
    double totalPending,
    int peopleCount,
  ) {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColors.primaryBlue,
            AppColors.primaryBlue.withOpacity(0.8),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryBlue.withOpacity(0.3),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.account_balance_wallet,
                color: Colors.white,
                size: 28,
              ),
              const SizedBox(width: 12),
              Text(
                'Total Pending',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            CurrencyFormatter.format(totalPending),
            style: Theme.of(context).textTheme.displayMedium?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              '$peopleCount ${peopleCount == 1 ? 'person' : 'people'} owe money',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    ).animate().fadeIn(duration: 400.ms).slideY(begin: -0.2);
  }

  Widget _buildBalanceCard(
    BuildContext context,
    BalanceItem balance,
    int index,
  ) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: ExpansionTile(
        leading: CircleAvatar(
          backgroundColor: balance.isAnonymous
              ? Colors.grey.shade300
              : AppColors.primaryBlue.withOpacity(0.1),
          child: Text(
            balance.displayName.substring(0, 1).toUpperCase(),
            style: TextStyle(
              color: balance.isAnonymous
                  ? Colors.grey.shade600
                  : AppColors.primaryBlue,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        title: Text(
          balance.displayName,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          '${balance.expenses.length} ${balance.expenses.length == 1 ? 'expense' : 'expenses'}',
          style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              CurrencyFormatter.format(balance.amount),
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
                color: AppColors.warning,
              ),
            ),
            Text(
              'owes',
              style: TextStyle(fontSize: 11, color: Colors.grey.shade500),
            ),
          ],
        ),
        children: balance.expenses.map((expense) {
          final participant = expense.participants.firstWhere(
            (p) => p.userId == balance.participantId,
            orElse: () => expense.participants.first,
          );
          return ListTile(
            dense: true,
            leading: Icon(
              Icons.receipt_long,
              size: 20,
              color: Colors.grey.shade400,
            ),
            title: Text(expense.title, style: const TextStyle(fontSize: 14)),
            subtitle: Text(
              DateFormatter.formatDate(expense.date),
              style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
            ),
            trailing: Text(
              CurrencyFormatter.format(participant.amount),
              style: const TextStyle(
                fontWeight: FontWeight.w500,
                color: AppColors.warning,
              ),
            ),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => ExpenseDetailScreen(expense: expense),
                ),
              );
            },
          );
        }).toList(),
      ),
    ).animate().fadeIn(delay: (index * 50).ms, duration: 300.ms);
  }
}
