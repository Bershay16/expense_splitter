import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/expense_model.dart';
import '../../../providers/expense_provider.dart';
import '../../../providers/user_provider.dart';
import '../../widgets/empty_state.dart';
import 'unified_expense_form.dart';
import 'expense_detail_screen.dart';

/// Unified Expenses Screen - Handles both simple and group expenses
class UnifiedExpensesScreen extends StatefulWidget {
  const UnifiedExpensesScreen({super.key});

  @override
  State<UnifiedExpensesScreen> createState() => _UnifiedExpensesScreenState();
}

class _UnifiedExpensesScreenState extends State<UnifiedExpensesScreen> {
  String _searchQuery = '';
  String? _filterCategory;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Expenses'),
        actions: [
          IconButton(
            icon: const Icon(Icons.search),
            onPressed: () => _showSearchDialog(),
          ),
          IconButton(
            icon: const Icon(Icons.filter_list),
            onPressed: () => _showFilterDialog(),
          ),
        ],
      ),
      body: Consumer<ExpenseProvider>(
        builder: (context, expenseProvider, _) {
          var expenses = expenseProvider.expenses;

          // Apply category filter first (case-insensitive)
          if (_filterCategory != null) {
            expenses = expenses
                .where(
                  (e) =>
                      e.category?.toLowerCase() ==
                      _filterCategory!.toLowerCase(),
                )
                .toList();
          }

          // Apply search filter on already filtered results
          if (_searchQuery.isNotEmpty) {
            final lowerQuery = _searchQuery.toLowerCase();
            expenses = expenses
                .where(
                  (e) =>
                      e.title.toLowerCase().contains(lowerQuery) ||
                      (e.description?.toLowerCase().contains(lowerQuery) ??
                          false) ||
                      (e.category?.toLowerCase().contains(lowerQuery) ?? false),
                )
                .toList();
          }

          if (expenses.isEmpty) {
            return EmptyState(
              icon: Icons.receipt_long_outlined,
              title: 'No Expenses Yet',
              message: 'Start tracking your expenses',
              actionLabel: 'Add Expense',
              onAction: () => _navigateToAddExpense(),
            );
          }

          return Column(
            children: [
              // Active filters
              if (_filterCategory != null || _searchQuery.isNotEmpty)
                _buildActiveFilters(),

              // Expense list with swipe actions
              Expanded(
                child: RefreshIndicator(
                  onRefresh: () => expenseProvider.loadExpenses(),
                  child: ListView.builder(
                    padding: const EdgeInsets.only(bottom: 80, top: 8),
                    itemCount: expenses.length + 1,
                    itemBuilder: (context, index) {
                      if (index == expenses.length) {
                        return _buildWatermark();
                      }

                      final expense = expenses[index];
                      return _buildSwipeableExpenseCard(expense, index);
                    },
                  ),
                ),
              ),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'add_expense_fab',
        onPressed: () => _navigateToAddExpense(),
        icon: const Icon(Icons.add),
        label: const Text('Add Expense'),
      ),
    );
  }

  Widget _buildSwipeableExpenseCard(ExpenseModel expense, int index) {
    return Dismissible(
      key: Key(expense.id),
      background: _buildSwipeBackground(
        alignment: Alignment.centerLeft,
        color: AppColors.primaryBlue,
        icon: Icons.edit,
        label: 'Edit',
      ),
      secondaryBackground: _buildSwipeBackground(
        alignment: Alignment.centerRight,
        color: AppColors.error,
        icon: Icons.delete,
        label: 'Delete',
      ),
      confirmDismiss: (direction) async {
        if (direction == DismissDirection.startToEnd) {
          // Edit
          _navigateToEditExpense(expense);
          return false;
        } else {
          // Delete
          return await _showDeleteDialog(expense);
        }
      },
      child: _buildExpenseCard(expense, index),
    );
  }

  Widget _buildSwipeBackground({
    required Alignment alignment,
    required Color color,
    required IconData icon,
    required String label,
  }) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(12),
      ),
      alignment: alignment,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: Colors.white, size: 28),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w600,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildExpenseCard(ExpenseModel expense, int index) {
    final userProvider = context.read<UserProvider>();
    final payer = userProvider.getUserById(expense.paidBy);

    final isGroupExpense = expense.participants.length > 1;
    final totalOwed = expense.participants
        .where((p) => !p.isPaid)
        .fold<double>(0, (sum, p) => sum + p.amount);

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: InkWell(
        onTap: () => _navigateToExpenseDetail(expense),
        onLongPress: () => _showQuickEditNameDialog(expense),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header row
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: _getCategoryColor(
                        expense.category,
                      ).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      _getCategoryIcon(expense.category),
                      color: _getCategoryColor(expense.category),
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          expense.title,
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.bold),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          payer?.name ?? 'Unknown',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: Colors.grey.shade600),
                        ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        CurrencyFormatter.format(expense.amount),
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: AppColors.primaryBlue,
                        ),
                      ),
                      Text(
                        DateFormatter.formatDate(expense.date),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ],
              ),

              const SizedBox(height: 12),

              // Details row
              Row(
                children: [
                  _buildChip(
                    icon: isGroupExpense ? Icons.group : Icons.person,
                    label: isGroupExpense
                        ? '${expense.participants.length} people'
                        : 'Single Payer',
                    color: isGroupExpense
                        ? AppColors.success
                        : AppColors.warning,
                  ),
                  const SizedBox(width: 8),
                  if (totalOwed > 0)
                    _buildChip(
                      icon: Icons.access_time,
                      label: 'Owed: ${CurrencyFormatter.format(totalOwed)}',
                      color: AppColors.error,
                    ),
                  if (totalOwed == 0)
                    _buildChip(
                      icon: Icons.check_circle,
                      label: 'Settled',
                      color: AppColors.success,
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    ).animate().fadeIn(delay: (index * 50).ms, duration: 300.ms);
  }

  Widget _buildChip({
    required IconData icon,
    required String label,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActiveFilters() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          const Text(
            'Filters: ',
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
          if (_searchQuery.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Chip(
                avatar: const Icon(Icons.search, size: 16),
                label: Text('"$_searchQuery"'),
                deleteIcon: const Icon(Icons.close, size: 18),
                onDeleted: () => setState(() => _searchQuery = ''),
              ),
            ),
          if (_filterCategory != null)
            Chip(
              label: Text(_filterCategory!),
              deleteIcon: const Icon(Icons.close, size: 18),
              onDeleted: () => setState(() => _filterCategory = null),
            ),
        ],
      ),
    );
  }

  Widget _buildWatermark() {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Center(
        child: Text(
          '© Developed by Bershay',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: Theme.of(context).colorScheme.outline.withOpacity(0.6),
            fontSize: 11,
          ),
        ),
      ),
    );
  }

  Color _getCategoryColor(String? category) {
    switch (category?.toLowerCase()) {
      case 'food':
        return Colors.orange;
      case 'transport':
        return Colors.blue;
      case 'shopping':
        return Colors.purple;
      case 'entertainment':
        return Colors.pink;
      case 'utilities':
        return Colors.teal;
      case 'health':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  IconData _getCategoryIcon(String? category) {
    switch (category?.toLowerCase()) {
      case 'food':
        return Icons.restaurant;
      case 'transport':
        return Icons.directions_car;
      case 'shopping':
        return Icons.shopping_bag;
      case 'entertainment':
        return Icons.movie;
      case 'utilities':
        return Icons.bolt;
      case 'health':
        return Icons.local_hospital;
      default:
        return Icons.receipt;
    }
  }

  void _showSearchDialog() {
    showDialog(
      context: context,
      builder: (context) {
        String query = _searchQuery;
        return AlertDialog(
          title: const Text('Search Expenses'),
          content: TextField(
            autofocus: true,
            decoration: const InputDecoration(
              hintText: 'Enter title...',
              prefixIcon: Icon(Icons.search),
            ),
            onChanged: (value) => query = value,
            onSubmitted: (value) {
              setState(() => _searchQuery = value);
              Navigator.pop(context);
            },
          ),
          actions: [
            TextButton(
              onPressed: () {
                setState(() => _searchQuery = '');
                Navigator.pop(context);
              },
              child: const Text('Clear'),
            ),
            TextButton(
              onPressed: () {
                setState(() => _searchQuery = query);
                Navigator.pop(context);
              },
              child: const Text('Search'),
            ),
          ],
        );
      },
    );
  }

  void _showFilterDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Filter Expenses'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children:
              [
                'Food',
                'Transport',
                'Shopping',
                'Entertainment',
                'Utilities',
                'Health',
                'Other',
              ].map((cat) {
                return RadioListTile<String>(
                  title: Text(cat),
                  value: cat,
                  groupValue: _filterCategory,
                  onChanged: (value) {
                    setState(() => _filterCategory = value);
                    Navigator.pop(context);
                  },
                );
              }).toList(),
        ),
        actions: [
          TextButton(
            onPressed: () {
              setState(() => _filterCategory = null);
              Navigator.pop(context);
            },
            child: const Text('Clear'),
          ),
        ],
      ),
    );
  }

  void _showQuickEditNameDialog(ExpenseModel expense) {
    final nameController = TextEditingController(text: expense.title);

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Edit Expense Name'),
        content: TextField(
          controller: nameController,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Expense Name',
            border: OutlineInputBorder(),
            prefixIcon: Icon(Icons.edit),
          ),
          textCapitalization: TextCapitalization.words,
          onSubmitted: (value) async {
            if (value.trim().isNotEmpty) {
              final updatedExpense = expense.copyWith(
                title: value.trim(),
                updatedAt: DateTime.now(),
              );
              await context.read<ExpenseProvider>().updateExpense(
                updatedExpense,
              );
              if (dialogContext.mounted) {
                Navigator.pop(dialogContext);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Expense name updated')),
                );
              }
            }
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              if (nameController.text.trim().isNotEmpty) {
                final updatedExpense = expense.copyWith(
                  title: nameController.text.trim(),
                  updatedAt: DateTime.now(),
                );
                await context.read<ExpenseProvider>().updateExpense(
                  updatedExpense,
                );
                if (dialogContext.mounted) {
                  Navigator.pop(dialogContext);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Expense name updated')),
                  );
                }
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  Future<bool> _showDeleteDialog(ExpenseModel expense) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Expense'),
        content: Text('Delete "${expense.title}"? This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (result == true) {
      await context.read<ExpenseProvider>().deleteExpense(expense.id);
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Expense deleted')));
      }
    }

    return false; // Don't dismiss, we handle it manually
  }

  void _navigateToAddExpense() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const UnifiedExpenseForm()),
    );
  }

  void _navigateToEditExpense(ExpenseModel expense) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => UnifiedExpenseForm(expense: expense)),
    );
  }

  void _navigateToExpenseDetail(ExpenseModel expense) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => ExpenseDetailScreen(expense: expense)),
    );
  }
}
