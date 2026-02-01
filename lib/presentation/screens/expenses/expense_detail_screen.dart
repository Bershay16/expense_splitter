import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/expense_model.dart';
import '../../../providers/expense_provider.dart';
import '../../../providers/user_provider.dart';
import '../../../providers/group_provider.dart';
import 'unified_expense_form.dart';

/// Expense detail screen showing full expense information
class ExpenseDetailScreen extends StatefulWidget {
  final ExpenseModel expense;

  const ExpenseDetailScreen({super.key, required this.expense});

  @override
  State<ExpenseDetailScreen> createState() => _ExpenseDetailScreenState();
}

class _ExpenseDetailScreenState extends State<ExpenseDetailScreen> {
  late ExpenseModel _expense;

  @override
  void initState() {
    super.initState();
    _expense = widget.expense;
  }

  void _refreshExpense() {
    final expenseProvider = context.read<ExpenseProvider>();
    final updated = expenseProvider.allExpenses.firstWhere(
      (e) => e.id == _expense.id,
      orElse: () => _expense,
    );
    setState(() {
      _expense = updated;
    });
  }

  @override
  Widget build(BuildContext context) {
    final userProvider = context.read<UserProvider>();
    final groupProvider = context.read<GroupProvider>();
    final expenseProvider = context.read<ExpenseProvider>();

    final payer = userProvider.getUserById(_expense.paidBy);
    final group = _expense.groupId != null
        ? groupProvider.getGroupById(_expense.groupId!)
        : null;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Expense Details'),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => UnifiedExpenseForm(expense: _expense),
                ),
              ).then((_) {
                // Refresh the expense data after editing
                if (context.mounted) {
                  _refreshExpense();
                }
              });
            },
          ),
          IconButton(
            icon: const Icon(Icons.delete),
            onPressed: () => _showDeleteDialog(context, expenseProvider),
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header Card
            Card(
              margin: const EdgeInsets.all(16),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    // Amount
                    Text(
                      CurrencyFormatter.format(_expense.amount),
                      style: Theme.of(context).textTheme.displayMedium
                          ?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: AppColors.primaryBlue,
                          ),
                    ).animate().fadeIn(duration: 400.ms).scale(),

                    const SizedBox(height: 8),

                    // Title
                    Text(
                      _expense.title,
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(fontWeight: FontWeight.w600),
                      textAlign: TextAlign.center,
                    ).animate().fadeIn(delay: 100.ms, duration: 400.ms),

                    if (_expense.description != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        _expense.description!,
                        style: Theme.of(context).textTheme.bodyLarge,
                        textAlign: TextAlign.center,
                      ).animate().fadeIn(delay: 200.ms, duration: 400.ms),
                    ],
                  ],
                ),
              ),
            ),

            // Info Section
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Information',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ).animate().fadeIn(delay: 300.ms, duration: 400.ms),

                  const SizedBox(height: 16),

                  _buildInfoTile(
                    context,
                    icon: Icons.person,
                    title: 'Paid By',
                    value: payer?.name ?? 'Unknown',
                    delay: 400,
                  ),

                  _buildInfoTile(
                    context,
                    icon: Icons.calendar_today,
                    title: 'Date',
                    value: DateFormatter.formatDate(_expense.date),
                    delay: 450,
                  ),

                  if (group != null)
                    _buildInfoTile(
                      context,
                      icon: Icons.group,
                      title: 'Group',
                      value: group.name,
                      delay: 500,
                    ),

                  if (_expense.category != null)
                    _buildInfoTile(
                      context,
                      icon: Icons.category,
                      title: 'Category',
                      value: _expense.category!,
                      delay: 550,
                    ),

                  _buildInfoTile(
                    context,
                    icon: _getSplitTypeIcon(_expense.splitType),
                    title: 'Split Type',
                    value: _getSplitTypeName(_expense.splitType),
                    valueColor: _getSplitTypeColor(_expense.splitType),
                    delay: 600,
                  ),

                  const SizedBox(height: 24),

                  // Participants Section
                  Text(
                    'Split Details',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ).animate().fadeIn(delay: 650.ms, duration: 400.ms),

                  const SizedBox(height: 16),

                  ..._expense.participants.asMap().entries.map((entry) {
                    final index = entry.key;
                    final participant = entry.value;
                    final user = userProvider.getUserById(participant.userId);

                    // Handle anonymous participants with friendly names
                    String displayName;
                    String avatarLetter;
                    if (user != null) {
                      displayName = user.name;
                      avatarLetter = user.name.substring(0, 1).toUpperCase();
                    } else if (participant.userId.startsWith('anonymous_')) {
                      // Decode the name from the userId
                      final encodedPart = participant.userId.replaceFirst(
                        'anonymous_',
                        '',
                      );
                      // Handle both old format (person_X) and new format (encoded name)
                      if (encodedPart.startsWith('person_')) {
                        final personIndex = int.tryParse(
                          encodedPart.replaceFirst('person_', ''),
                        );
                        displayName = 'Person ${(personIndex ?? index) + 1}';
                      } else {
                        displayName = Uri.decodeComponent(encodedPart);
                      }
                      avatarLetter = displayName.substring(0, 1).toUpperCase();
                    } else {
                      displayName = 'Unknown';
                      avatarLetter = 'U';
                    }

                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: participant.isPaid
                              ? AppColors.success.withOpacity(0.2)
                              : AppColors.warning.withOpacity(0.2),
                          child: Text(
                            avatarLetter,
                            style: TextStyle(
                              color: participant.isPaid
                                  ? AppColors.success
                                  : AppColors.warning,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        title: Text(
                          displayName,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (participant.isPaid)
                              Text(
                                'Paid ✓',
                                style: TextStyle(
                                  color: AppColors.success,
                                  fontWeight: FontWeight.w500,
                                ),
                              )
                            else if (participant.paidAmount > 0)
                              Text(
                                'Owes ${CurrencyFormatter.format(participant.remainingAmount)} more',
                                style: TextStyle(
                                  color: AppColors.warning,
                                  fontWeight: FontWeight.w500,
                                ),
                              )
                            else
                              Text(
                                'Owes',
                                style: TextStyle(color: AppColors.warning),
                              ),
                            if (participant.note != null &&
                                participant.note!.isNotEmpty)
                              Text(
                                participant.note!,
                                style: Theme.of(context).textTheme.bodySmall
                                    ?.copyWith(
                                      fontStyle: FontStyle.italic,
                                      color: Colors.grey.shade600,
                                    ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                          ],
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  CurrencyFormatter.format(participant.amount),
                                  style: Theme.of(context).textTheme.titleMedium
                                      ?.copyWith(
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.primaryBlue,
                                      ),
                                ),
                                if (participant.percentage != null)
                                  Text(
                                    '${participant.percentage!.toStringAsFixed(1)}%',
                                    style: Theme.of(context).textTheme.bodySmall
                                        ?.copyWith(fontSize: 11),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                              ],
                            ),
                            if (!participant.isPaid) ...[
                              const SizedBox(width: 8),
                              // Minimal pay button with icon
                              Material(
                                color: AppColors.success.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(8),
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(8),
                                  onTap: () => _showPaymentDialog(
                                    context,
                                    _expense,
                                    participant,
                                    displayName,
                                    expenseProvider,
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 6,
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.check_circle_outline,
                                          size: 16,
                                          color: AppColors.success,
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          participant.paidAmount > 0
                                              ? 'Pay More'
                                              : 'Pay',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: AppColors.success,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ] else ...[
                              const SizedBox(width: 8),
                              IconButton(
                                icon: Icon(
                                  participant.note != null &&
                                          participant.note!.isNotEmpty
                                      ? Icons.edit_note
                                      : Icons.note_add_outlined,
                                  size: 20,
                                  color: Colors.grey.shade600,
                                ),
                                tooltip: participant.note != null
                                    ? 'Edit note'
                                    : 'Add note',
                                onPressed: () => _showEditNoteDialog(
                                  context,
                                  _expense,
                                  participant,
                                  displayName,
                                  expenseProvider,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ).animate().fadeIn(
                      delay: (700 + index * 50).ms,
                      duration: 300.ms,
                    );
                  }),

                  const SizedBox(height: 24),

                  // Metadata
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Metadata',
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 12),
                          _buildMetadataRow(
                            context,
                            'Created',
                            DateFormatter.formatDateTime(_expense.createdAt),
                          ),
                          const SizedBox(height: 8),
                          _buildMetadataRow(
                            context,
                            'Last Updated',
                            DateFormatter.formatDateTime(_expense.updatedAt),
                          ),
                        ],
                      ),
                    ),
                  ).animate().fadeIn(delay: 900.ms, duration: 400.ms),

                  const SizedBox(height: 16),

                  // Watermark
                  Center(
                    child: Text(
                      '© Developed by Bershay',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(
                          context,
                        ).colorScheme.outline.withOpacity(0.6),
                        fontSize: 11,
                      ),
                    ),
                  ).animate().fadeIn(delay: 1000.ms, duration: 300.ms),

                  const SizedBox(height: 24),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoTile(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String value,
    Color? valueColor,
    required int delay,
  }) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.primaryContainer,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(
            icon,
            color: Theme.of(context).colorScheme.primary,
            size: 20,
          ),
        ),
        title: Text(
          title,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: Theme.of(context).colorScheme.outline,
          ),
        ),
        subtitle: Text(
          value,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
            color: valueColor,
          ),
        ),
      ),
    ).animate().fadeIn(delay: delay.ms, duration: 300.ms);
  }

  Widget _buildMetadataRow(BuildContext context, String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: Theme.of(context).colorScheme.outline,
          ),
        ),
        Text(value, style: Theme.of(context).textTheme.bodyMedium),
      ],
    );
  }

  Color _getSplitTypeColor(SplitType splitType) {
    switch (splitType) {
      case SplitType.equal:
        return AppColors.equalSplit;
      case SplitType.percentage:
        return AppColors.percentageSplit;
      case SplitType.custom:
        return AppColors.customSplit;
    }
  }

  IconData _getSplitTypeIcon(SplitType splitType) {
    switch (splitType) {
      case SplitType.equal:
        return Icons.balance;
      case SplitType.percentage:
        return Icons.pie_chart;
      case SplitType.custom:
        return Icons.tune;
    }
  }

  String _getSplitTypeName(SplitType splitType) {
    switch (splitType) {
      case SplitType.equal:
        return 'Equal Split';
      case SplitType.percentage:
        return 'Percentage Split';
      case SplitType.custom:
        return 'Custom Split';
    }
  }

  void _showPaymentDialog(
    BuildContext context,
    ExpenseModel expense,
    Participant participant,
    String userName,
    ExpenseProvider expenseProvider,
  ) {
    final amountController = TextEditingController(
      text: participant.remainingAmount.round().toString(),
    );
    final noteController = TextEditingController(text: participant.note ?? '');

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Mark Payment - $userName'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Amount left to pay: ${CurrencyFormatter.format(participant.remainingAmount)}',
                style: Theme.of(
                  context,
                ).textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              const Text('How much did they pay?'),
              const SizedBox(height: 8),
              TextField(
                controller: amountController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Amount Paid (₹)',
                  border: OutlineInputBorder(),
                  prefixText: '₹ ',
                ),
                autofocus: true,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        amountController.text = participant.remainingAmount
                            .round()
                            .toString();
                      },
                      child: const Text('Remaining Amount'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              TextField(
                controller: noteController,
                decoration: const InputDecoration(
                  labelText: 'Note (optional)',
                  hintText: 'e.g., Paid via UPI, Cash, etc.',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.note_outlined),
                ),
                textCapitalization: TextCapitalization.sentences,
                maxLines: 2,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              final paidAmount = double.tryParse(
                amountController.text,
              )?.floor().toDouble();

              if (paidAmount == null || paidAmount <= 0) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Please enter a valid amount')),
                );
                return;
              }

              final remainingToPayNow = participant.remainingAmount;
              if (paidAmount > remainingToPayNow) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'Amount cannot be more than remaining ₹${remainingToPayNow.round()}',
                    ),
                  ),
                );
                return;
              }

              final noteText = noteController.text.trim();
              final newTotalPaid = participant.paidAmount + paidAmount;
              final isFullyPaid = newTotalPaid >= participant.amount;

              // Update participant with new paid amount
              final updatedParticipants = expense.participants.map((p) {
                if (p.userId == participant.userId) {
                  return p.copyWith(
                    isPaid: isFullyPaid,
                    paidAmount: newTotalPaid,
                    note: noteText.isNotEmpty ? noteText : null,
                  );
                }
                return p;
              }).toList();

              final updatedExpense = expense.copyWith(
                participants: updatedParticipants,
                updatedAt: DateTime.now(),
              );

              await expenseProvider.updateExpense(updatedExpense);

              if (context.mounted) {
                Navigator.pop(dialogContext);
                _refreshExpense(); // Refresh the detail screen
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      isFullyPaid
                          ? '$userName marked as fully paid!'
                          : 'Partial payment of ${CurrencyFormatter.format(paidAmount)} recorded. Remaining: ${CurrencyFormatter.format(participant.amount - newTotalPaid)}',
                    ),
                    backgroundColor: AppColors.success,
                  ),
                );
              }
            },
            style: FilledButton.styleFrom(backgroundColor: AppColors.success),
            child: const Text('Mark as Paid'),
          ),
        ],
      ),
    );
  }

  void _showEditNoteDialog(
    BuildContext context,
    ExpenseModel expense,
    Participant participant,
    String userName,
    ExpenseProvider expenseProvider,
  ) {
    final noteController = TextEditingController(text: participant.note ?? '');

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Note for $userName'),
        content: TextField(
          controller: noteController,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Note',
            hintText: 'e.g., Paid via UPI, Cash, etc.',
            border: OutlineInputBorder(),
            prefixIcon: Icon(Icons.note_outlined),
          ),
          textCapitalization: TextCapitalization.sentences,
          maxLines: 3,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          if (participant.note != null && participant.note!.isNotEmpty)
            TextButton(
              onPressed: () async {
                // Clear the note
                final updatedParticipants = expense.participants.map((p) {
                  if (p.userId == participant.userId) {
                    return Participant(
                      userId: p.userId,
                      amount: p.amount,
                      percentage: p.percentage,
                      isPaid: p.isPaid,
                      note: null,
                    );
                  }
                  return p;
                }).toList();

                final updatedExpense = expense.copyWith(
                  participants: updatedParticipants,
                  updatedAt: DateTime.now(),
                );

                await expenseProvider.updateExpense(updatedExpense);

                if (context.mounted) {
                  Navigator.pop(dialogContext);
                  _refreshExpense();
                  ScaffoldMessenger.of(
                    context,
                  ).showSnackBar(const SnackBar(content: Text('Note removed')));
                }
              },
              child: Text(
                'Remove',
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          FilledButton(
            onPressed: () async {
              final noteText = noteController.text.trim();

              final updatedParticipants = expense.participants.map((p) {
                if (p.userId == participant.userId) {
                  return p.copyWith(
                    note: noteText.isNotEmpty ? noteText : null,
                  );
                }
                return p;
              }).toList();

              final updatedExpense = expense.copyWith(
                participants: updatedParticipants,
                updatedAt: DateTime.now(),
              );

              await expenseProvider.updateExpense(updatedExpense);

              if (context.mounted) {
                Navigator.pop(dialogContext);
                _refreshExpense();
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      noteText.isNotEmpty ? 'Note saved' : 'Note removed',
                    ),
                  ),
                );
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _showDeleteDialog(
    BuildContext context,
    ExpenseProvider expenseProvider,
  ) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Expense'),
        content: const Text(
          'Are you sure you want to delete this expense? This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              await expenseProvider.deleteExpense(_expense.id);
              if (context.mounted) {
                Navigator.pop(dialogContext);
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Expense deleted')),
                );
              }
            },
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
}
