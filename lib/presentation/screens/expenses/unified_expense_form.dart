import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/validators.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/expense_model.dart';
import '../../../data/models/user_model.dart';
import '../../../providers/expense_provider.dart';
import '../../../providers/user_provider.dart';
import '../../widgets/custom_text_field.dart';
import '../../widgets/custom_button.dart';

/// Unified Expense Form - Handles both single payer and split expenses
class UnifiedExpenseForm extends StatefulWidget {
  final ExpenseModel? expense; // For editing

  const UnifiedExpenseForm({super.key, this.expense});

  @override
  State<UnifiedExpenseForm> createState() => _UnifiedExpenseFormState();
}

enum SplitMode { equal, percentage, custom }

class _UnifiedExpenseFormState extends State<UnifiedExpenseForm> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _amountController = TextEditingController();

  bool _isSplitMode = false; // Single payer vs Split among all
  SplitMode _splitMode = SplitMode.equal;
  String? _selectedPayerId;
  String? _selectedCategory;
  DateTime _selectedDate = DateTime.now();
  bool _isLoading = false;

  // For single payer mode
  int _numberOfPeople = 1;
  List<TextEditingController> _personNameControllers = [];

  // For split mode
  List<ParticipantInput> _participantInputs = [];

  final List<String> _categories = [
    'Food',
    'Transport',
    'Shopping',
    'Entertainment',
    'Utilities',
    'Health',
    'Other',
  ];

  @override
  void initState() {
    super.initState();

    if (widget.expense != null) {
      // Load existing expense for editing
      _loadExpenseData(widget.expense!);
    } else {
      // Initialize for new expense
      _personNameControllers = [TextEditingController(text: 'Person 1')];
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final userProvider = context.read<UserProvider>();
        if (userProvider.currentUser != null) {
          setState(() {
            _selectedPayerId = userProvider.currentUser!.id;
          });
        }
      });
    }
  }

  void _loadExpenseData(ExpenseModel expense) {
    _titleController.text = expense.title;
    _descriptionController.text = expense.description ?? '';
    _amountController.text = expense.amount.toString();
    _selectedPayerId = expense.paidBy;
    _selectedCategory = expense.category;
    _selectedDate = expense.date;

    // Detect if it's a split expense (multiple real users)
    final realParticipants = expense.participants
        .where((p) => !p.userId.startsWith('anonymous_'))
        .toList();
    _isSplitMode = realParticipants.length > 1;

    if (_isSplitMode) {
      // Determine split mode
      if (expense.splitType == SplitType.percentage) {
        _splitMode = SplitMode.percentage;
      } else if (expense.splitType == SplitType.equal) {
        _splitMode = SplitMode.equal;
      } else {
        _splitMode = SplitMode.custom;
      }

      // Load participants for editing
      final userProvider = context.read<UserProvider>();
      _participantInputs = realParticipants.map((p) {
        final user = userProvider.getUserById(p.userId);
        return ParticipantInput(
          user:
              user ??
              UserModel(
                id: p.userId,
                name: 'Unknown',
                createdAt: DateTime.now(),
                updatedAt: DateTime.now(),
              ),
          amount: p.amount,
          percentage: p.percentage ?? 0,
          isPaid: p.isPaid,
        );
      }).toList();
    } else {
      // Single payer mode
      _numberOfPeople = expense.participants.length - 1; // Exclude payer
      _personNameControllers = List.generate(
        _numberOfPeople,
        (i) => TextEditingController(text: 'Person ${i + 1}'),
      );
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _amountController.dispose();
    for (var controller in _personNameControllers) {
      controller.dispose();
    }
    super.dispose();
  }

  double get _totalAmount => double.tryParse(_amountController.text) ?? 0;

  Future<void> _saveExpense() async {
    if (!_formKey.currentState!.validate()) return;

    if (_selectedPayerId == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Please select who paid')));
      return;
    }

    if (!_isSplitMode && _numberOfPeople < 1) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Number of people must be at least 1')),
      );
      return;
    }

    // Validate split mode participants
    if (_isSplitMode) {
      if (_participantInputs.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please add at least one participant')),
        );
        return;
      }

      final totalAllocated = _participantInputs.fold<double>(
        0,
        (sum, input) => sum + input.amount,
      );
      final unsplittable = (_totalAmount - totalAllocated).round().toDouble();

      // Don't allow over-allocation, but any positive unsplittable is fine
      if (unsplittable < 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Over-allocated by ${CurrencyFormatter.format(unsplittable.abs())}',
            ),
          ),
        );
        return;
      }

      if (_splitMode == SplitMode.percentage) {
        final totalPercentage = _participantInputs.fold<double>(
          0,
          (sum, input) => sum + input.percentage,
        );
        if ((totalPercentage - 100).abs() > 0.1) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Percentages must total 100%')),
          );
          return;
        }
      }
    }

    setState(() => _isLoading = true);

    try {
      final participants = _isSplitMode
          ? _buildSplitParticipants()
          : _buildSinglePayerParticipants();

      final expenseProvider = context.read<ExpenseProvider>();

      if (widget.expense != null) {
        // Update existing expense
        final updatedExpense = widget.expense!.copyWith(
          title: _titleController.text.trim(),
          description: _descriptionController.text.trim().isEmpty
              ? null
              : _descriptionController.text.trim(),
          amount: _totalAmount,
          paidBy: _selectedPayerId!,
          splitType: _isSplitMode
              ? (_splitMode == SplitMode.percentage
                    ? SplitType.percentage
                    : _splitMode == SplitMode.equal
                    ? SplitType.equal
                    : SplitType.custom)
              : SplitType.equal,
          participants: participants,
          date: _selectedDate,
          category: _selectedCategory,
          updatedAt: DateTime.now(),
        );

        await expenseProvider.updateExpense(updatedExpense);
      } else {
        // Create new expense
        await expenseProvider.createExpense(
          title: _titleController.text.trim(),
          description: _descriptionController.text.trim().isEmpty
              ? null
              : _descriptionController.text.trim(),
          amount: _totalAmount,
          paidBy: _selectedPayerId!,
          groupId: null,
          splitType: _isSplitMode
              ? (_splitMode == SplitMode.percentage
                    ? SplitType.percentage
                    : _splitMode == SplitMode.equal
                    ? SplitType.equal
                    : SplitType.custom)
              : SplitType.equal,
          participants: participants,
          date: _selectedDate,
          category: _selectedCategory,
        );
      }

      setState(() => _isLoading = false);

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              widget.expense != null
                  ? 'Expense updated successfully'
                  : 'Expense added successfully',
            ),
          ),
        );
      }
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  List<Participant> _buildSinglePayerParticipants() {
    final participants = <Participant>[];
    final totalPeople = _numberOfPeople + 1; // Include payer

    // Guard against division by zero
    if (totalPeople <= 0 || _totalAmount <= 0) {
      return [
        Participant(
          userId: _selectedPayerId!,
          amount: _totalAmount,
          isPaid: true,
        ),
      ];
    }

    // Floor to whole number - remainder stays as "unsplittable"
    final amountPerPerson = (_totalAmount / totalPeople).floor().toDouble();

    // Add payer (gets the same floored amount - remainder is unsplittable)
    participants.add(
      Participant(
        userId: _selectedPayerId!,
        amount: amountPerPerson,
        isPaid: true,
      ),
    );

    // Add others with anonymous IDs that encode their name
    for (int i = 0; i < _numberOfPeople; i++) {
      // Encode the name in the userId for display purposes
      final personName = _personNameControllers[i].text.trim();
      final encodedName = personName.isNotEmpty
          ? personName
          : 'Person ${i + 1}';
      participants.add(
        Participant(
          userId: 'anonymous_${Uri.encodeComponent(encodedName)}',
          amount: amountPerPerson,
          isPaid: false,
        ),
      );
    }

    return participants;
  }

  List<Participant> _buildSplitParticipants() {
    return _participantInputs.map((input) {
      return Participant(
        userId: input.user.id,
        amount: input.amount,
        percentage: _splitMode == SplitMode.percentage
            ? input.percentage
            : null,
        isPaid: input.isPaid,
      );
    }).toList();
  }

  void _updateNumberOfPeople(int newCount) {
    if (newCount < 1) return;

    setState(() {
      if (newCount > _numberOfPeople) {
        // Add controllers
        for (int i = _numberOfPeople; i < newCount; i++) {
          _personNameControllers.add(
            TextEditingController(text: 'Person ${i + 1}'),
          );
        }
      } else if (newCount < _numberOfPeople) {
        // Remove controllers
        for (int i = newCount; i < _numberOfPeople; i++) {
          _personNameControllers[i].dispose();
        }
        _personNameControllers = _personNameControllers.sublist(0, newCount);
      }
      _numberOfPeople = newCount;
    });
  }

  void _recalculateSplitAmounts() {
    if (_totalAmount <= 0 || _participantInputs.isEmpty) return;

    setState(() {
      if (_splitMode == SplitMode.equal) {
        final count = _participantInputs.length;
        // Floor to whole number - remainder is unsplittable
        final amountPerPerson = (_totalAmount / count).floor().toDouble();
        final percentagePerPerson = (100.0 / count).floor().toDouble();

        for (int i = 0; i < count; i++) {
          _participantInputs[i] = _participantInputs[i].copyWith(
            amount: amountPerPerson,
            percentage: percentagePerPerson,
          );
        }
      } else if (_splitMode == SplitMode.percentage) {
        // Calculate floored amounts - remainder is unsplittable
        for (int i = 0; i < _participantInputs.length; i++) {
          final rawAmount =
              (_totalAmount * _participantInputs[i].percentage) / 100;
          // Floor to whole number
          final flooredAmount = rawAmount.floor().toDouble();
          _participantInputs[i] = _participantInputs[i].copyWith(
            amount: flooredAmount,
          );
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.expense != null ? 'Edit Expense' : 'Add Expense'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Basic Info
            CustomTextField(
              label: 'Title',
              hint: 'Enter expense title',
              controller: _titleController,
              validator: (value) =>
                  Validators.validateName(value, fieldName: 'Title'),
              prefixIcon: const Icon(Icons.title),
              textCapitalization: TextCapitalization.words,
            ),

            const SizedBox(height: 16),

            CustomTextField(
              label: 'Total Amount',
              hint: 'Enter amount',
              controller: _amountController,
              validator: Validators.validateAmount,
              keyboardType: TextInputType.number,
              prefixIcon: const Icon(Icons.currency_rupee),
              onChanged: (_) {
                setState(() {});
                if (_isSplitMode) {
                  _recalculateSplitAmounts();
                }
              },
            ),

            const SizedBox(height: 16),

            CustomTextField(
              label: 'Description (Optional)',
              hint: 'Add note',
              controller: _descriptionController,
              validator: Validators.validateDescription,
              maxLines: 2,
              prefixIcon: const Icon(Icons.description),
            ),

            const SizedBox(height: 24),

            // Mode Toggle
            _buildModeToggle(),

            const SizedBox(height: 24),

            // Payer Selection
            _buildPayerSelection(),

            const SizedBox(height: 24),

            // Mode-specific content
            if (_isSplitMode) _buildSplitMode() else _buildSinglePayerMode(),

            const SizedBox(height: 16),

            // Category & Date
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    value: _selectedCategory,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Category',
                      prefixIcon: Icon(Icons.category, size: 20),
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 10,
                      ),
                    ),
                    items: _categories.map((cat) {
                      return DropdownMenuItem(
                        value: cat,
                        child: Text(
                          cat,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 14),
                        ),
                      );
                    }).toList(),
                    onChanged: (value) =>
                        setState(() => _selectedCategory = value),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: InkWell(
                    onTap: () async {
                      final date = await showDatePicker(
                        context: context,
                        initialDate: _selectedDate,
                        firstDate: DateTime(2020),
                        // Allow future dates for scheduled expenses
                        lastDate: DateTime.now().add(const Duration(days: 365)),
                      );
                      if (date != null) {
                        setState(() => _selectedDate = date);
                      }
                    },
                    child: InputDecorator(
                      decoration: const InputDecoration(
                        labelText: 'Date',
                        prefixIcon: Icon(Icons.calendar_today, size: 20),
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 10,
                        ),
                      ),
                      child: Text(
                        DateFormatter.formatDate(_selectedDate),
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 14),
                      ),
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 24),

            // Save Button
            CustomButton(
              text: widget.expense != null ? 'Update Expense' : 'Add Expense',
              onPressed: _saveExpense,
              isLoading: _isLoading,
              icon: Icons.check,
            ),

            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Widget _buildModeToggle() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Expense Type',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(
                  value: false,
                  label: Text('Single Payer'),
                  icon: Icon(Icons.person),
                ),
                ButtonSegment(
                  value: true,
                  label: Text('Split Among All'),
                  icon: Icon(Icons.group),
                ),
              ],
              selected: {_isSplitMode},
              onSelectionChanged: (Set<bool> newSelection) {
                setState(() {
                  _isSplitMode = newSelection.first;
                  if (_isSplitMode && _participantInputs.isEmpty) {
                    _initializeSplitParticipants();
                  }
                });
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPayerSelection() {
    return Consumer<UserProvider>(
      builder: (context, userProvider, _) {
        final allUsers = userProvider.users;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Who Paid?',
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: _selectedPayerId,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Select Payer',
                prefixIcon: Icon(Icons.person),
                border: OutlineInputBorder(),
              ),
              validator: (value) =>
                  value == null ? 'Please select who paid' : null,
              items: allUsers.map((user) {
                return DropdownMenuItem(value: user.id, child: Text(user.name));
              }).toList(),
              onChanged: (value) => setState(() => _selectedPayerId = value),
            ),
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: () => _showAddPersonDialog(),
              icon: const Icon(Icons.add),
              label: const Text('Create New Person'),
            ),
          ],
        );
      },
    );
  }

  Widget _buildSinglePayerMode() {
    final totalPeople = _numberOfPeople + 1; // Include payer
    // Floor to whole number - remainder is unsplittable
    final amountPerPerson = _totalAmount > 0
        ? (_totalAmount / totalPeople).floor().toDouble()
        : 0.0;
    // Calculate unsplittable remainder
    final allocatedTotal = amountPerPerson * totalPeople;
    final unsplittableAmount = (_totalAmount - allocatedTotal)
        .round()
        .toDouble();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Single Payer Split',
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
            ),
            Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.remove_circle_outline),
                  onPressed: _numberOfPeople > 1
                      ? () => _updateNumberOfPeople(_numberOfPeople - 1)
                      : null,
                ),
                Text(
                  '$_numberOfPeople',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                IconButton(
                  icon: const Icon(Icons.add_circle_outline),
                  onPressed: () => _updateNumberOfPeople(_numberOfPeople + 1),
                ),
              ],
            ),
          ],
        ),

        const SizedBox(height: 16),

        // Person name fields
        ...List.generate(_numberOfPeople, (index) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _personNameControllers[index],
                    decoration: InputDecoration(
                      labelText: 'Person ${index + 1}',
                      prefixIcon: const Icon(Icons.person_outline),
                      border: const OutlineInputBorder(),
                      suffixText: _totalAmount > 0
                          ? CurrencyFormatter.format(amountPerPerson)
                          : null,
                    ),
                  ),
                ),
              ],
            ),
          );
        }),

        if (_totalAmount > 0) ...[
          const SizedBox(height: 16),
          Card(
            color: AppColors.primaryBlue.withOpacity(0.1),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Per Person:',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      Text(
                        CurrencyFormatter.format(amountPerPerson),
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: AppColors.primaryBlue,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Total people: $totalPeople (including payer)',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Colors.grey.shade700,
                    ),
                  ),
                  if (unsplittableAmount > 0) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.warning.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: AppColors.warning.withOpacity(0.3),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.info_outline,
                            color: AppColors.warning,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Unsplittable: ${CurrencyFormatter.format(unsplittableAmount)}',
                              style: TextStyle(
                                color: AppColors.warning,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildSplitMode() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Split Among All',
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
            ),
            TextButton.icon(
              onPressed: () => _showAddParticipantDialog(),
              icon: const Icon(Icons.add),
              label: const Text('Add Person'),
            ),
          ],
        ),

        const SizedBox(height: 12),

        // Split mode selector
        SegmentedButton<SplitMode>(
          segments: const [
            ButtonSegment(
              value: SplitMode.equal,
              label: Text('Equal'),
              icon: Icon(Icons.balance, size: 16),
            ),
            ButtonSegment(
              value: SplitMode.percentage,
              label: Text('%'),
              icon: Icon(Icons.pie_chart, size: 16),
            ),
            ButtonSegment(
              value: SplitMode.custom,
              label: Text('Custom'),
              icon: Icon(Icons.tune, size: 16),
            ),
          ],
          selected: {_splitMode},
          onSelectionChanged: (Set<SplitMode> newSelection) {
            setState(() {
              _splitMode = newSelection.first;
              _recalculateSplitAmounts();
            });
          },
        ),

        const SizedBox(height: 16),

        if (_participantInputs.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Center(
                child: Column(
                  children: [
                    Icon(
                      Icons.group_add,
                      size: 48,
                      color: Colors.grey.shade400,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'No participants yet',
                      style: TextStyle(color: Colors.grey.shade600),
                    ),
                    const SizedBox(height: 4),
                    TextButton(
                      onPressed: () => _showAddParticipantDialog(),
                      child: const Text('Add First Participant'),
                    ),
                  ],
                ),
              ),
            ),
          )
        else
          ..._participantInputs.asMap().entries.map((entry) {
            final index = entry.key;
            final input = entry.value;

            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          child: Text(
                            input.user.name.substring(0, 1).toUpperCase(),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                input.user.name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Text(
                                input.isPaid ? 'Paid' : 'Owes',
                                style: TextStyle(
                                  color: input.isPaid
                                      ? AppColors.success
                                      : AppColors.warning,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Switch(
                          value: input.isPaid,
                          onChanged: (value) {
                            setState(() {
                              _participantInputs[index] = input.copyWith(
                                isPaid: value,
                              );
                            });
                          },
                        ),
                        IconButton(
                          icon: const Icon(Icons.close, color: Colors.grey),
                          onPressed: () {
                            setState(() {
                              _participantInputs.removeAt(index);
                              _recalculateSplitAmounts();
                            });
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (_splitMode == SplitMode.percentage)
                      TextFormField(
                        initialValue: input.percentage.toStringAsFixed(1),
                        decoration: const InputDecoration(
                          labelText: 'Percentage',
                          suffixText: '%',
                          border: OutlineInputBorder(),
                        ),
                        keyboardType: TextInputType.number,
                        onChanged: (value) {
                          var percentage = double.tryParse(value) ?? 0;
                          // Clamp percentage to valid range
                          if (percentage < 0) percentage = 0;
                          if (percentage > 100) percentage = 100;
                          setState(() {
                            _participantInputs[index] = input.copyWith(
                              percentage: percentage,
                              amount: ((_totalAmount * percentage) / 100)
                                  .floor()
                                  .toDouble(),
                            );
                          });
                        },
                      )
                    else if (_splitMode == SplitMode.custom)
                      TextFormField(
                        initialValue: input.amount.round().toString(),
                        decoration: const InputDecoration(
                          labelText: 'Amount',
                          prefixText: '₹ ',
                          border: OutlineInputBorder(),
                        ),
                        keyboardType: TextInputType.number,
                        onChanged: (value) {
                          var amount = double.tryParse(value) ?? 0;
                          // Prevent negative amounts and floor to whole number
                          if (amount < 0) amount = 0;
                          amount = amount.floor().toDouble();
                          setState(() {
                            _participantInputs[index] = input.copyWith(
                              amount: amount,
                            );
                          });
                        },
                      )
                    else
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.primaryBlue.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('Amount:'),
                            Text(
                              CurrencyFormatter.format(input.amount),
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            );
          }).toList(),

        if (_participantInputs.isNotEmpty && _totalAmount > 0) ...[
          const SizedBox(height: 16),
          _buildSplitSummary(),
        ],
      ],
    );
  }

  Widget _buildSplitSummary() {
    final totalAllocated = _participantInputs.fold<double>(
      0,
      (sum, input) => sum + input.amount,
    );
    final totalPercentage = _participantInputs.fold<double>(
      0,
      (sum, input) => sum + input.percentage,
    );
    final unsplittable = (_totalAmount - totalAllocated).round().toDouble();
    final isValid = unsplittable >= 0; // Any positive unsplittable is valid
    final percentageValid = (totalPercentage - 100).abs() < 0.1;

    return Card(
      color: isValid
          ? AppColors.success.withOpacity(0.1)
          : AppColors.error.withOpacity(0.1),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Total Allocated:'),
                Text(
                  CurrencyFormatter.format(totalAllocated),
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ],
            ),
            if (_splitMode == SplitMode.percentage) ...[
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Total Percentage:'),
                  Text(
                    '${totalPercentage.toStringAsFixed(1)}%',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: percentageValid
                          ? AppColors.success
                          : AppColors.error,
                    ),
                  ),
                ],
              ),
            ],
            if (unsplittable > 0) ...[
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.info_outline,
                        size: 16,
                        color: AppColors.warning,
                      ),
                      const SizedBox(width: 4),
                      const Text('Unsplittable:'),
                    ],
                  ),
                  Text(
                    CurrencyFormatter.format(unsplittable),
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: AppColors.warning,
                    ),
                  ),
                ],
              ),
            ],
            if (unsplittable < 0) ...[
              const SizedBox(height: 8),
              Text(
                'Over-allocated by ${CurrencyFormatter.format(unsplittable.abs())}!',
                style: TextStyle(color: AppColors.error, fontSize: 12),
              ),
            ],
            if (_splitMode == SplitMode.percentage && !percentageValid) ...[
              const SizedBox(height: 8),
              Text(
                'Percentages must total 100%',
                style: TextStyle(color: AppColors.error, fontSize: 12),
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _initializeSplitParticipants() {
    final userProvider = context.read<UserProvider>();
    final currentUser = userProvider.currentUser;

    if (currentUser != null && _totalAmount > 0) {
      setState(() {
        _participantInputs = [
          ParticipantInput(
            user: currentUser,
            amount: _totalAmount,
            percentage: 100,
            isPaid: true,
          ),
        ];
      });
    }
  }

  void _showAddParticipantDialog() {
    final userProvider = context.read<UserProvider>();
    final availableUsers = userProvider.users
        .where((u) => !_participantInputs.any((p) => p.user.id == u.id))
        .toList();

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Add Participant'),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: availableUsers.length,
            itemBuilder: (context, index) {
              final user = availableUsers[index];
              return ListTile(
                leading: CircleAvatar(
                  child: Text(user.name.substring(0, 1).toUpperCase()),
                ),
                title: Text(user.name),
                onTap: () {
                  setState(() {
                    _participantInputs.add(
                      ParticipantInput(
                        user: user,
                        amount: 0,
                        percentage: 0,
                        isPaid: false,
                      ),
                    );
                    _recalculateSplitAmounts();
                  });
                  Navigator.pop(dialogContext);
                },
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
  }

  void _showAddPersonDialog() {
    final nameController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Add Person'),
        content: Form(
          key: formKey,
          child: CustomTextField(
            label: 'Name',
            hint: 'Enter name',
            controller: nameController,
            validator: (value) => Validators.validateName(value),
            prefixIcon: const Icon(Icons.person),
            textCapitalization: TextCapitalization.words,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              if (formKey.currentState!.validate()) {
                final userProvider = context.read<UserProvider>();
                final user = await userProvider.createUser(
                  name: nameController.text.trim(),
                );
                if (dialogContext.mounted && user != null) {
                  Navigator.pop(dialogContext);
                  setState(() {
                    _selectedPayerId = user.id;
                  });
                  ScaffoldMessenger.of(
                    context,
                  ).showSnackBar(const SnackBar(content: Text('Person added')));
                }
              }
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }
}

/// Helper class for participant input
class ParticipantInput {
  final UserModel user;
  final double amount;
  final double percentage;
  final bool isPaid;

  ParticipantInput({
    required this.user,
    required this.amount,
    required this.percentage,
    required this.isPaid,
  });

  ParticipantInput copyWith({
    UserModel? user,
    double? amount,
    double? percentage,
    bool? isPaid,
  }) {
    return ParticipantInput(
      user: user ?? this.user,
      amount: amount ?? this.amount,
      percentage: percentage ?? this.percentage,
      isPaid: isPaid ?? this.isPaid,
    );
  }
}
