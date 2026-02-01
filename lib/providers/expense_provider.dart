import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import '../data/models/expense_model.dart';
import '../data/repositories/expense_repository.dart';

/// Provider for managing expenses
class ExpenseProvider extends ChangeNotifier {
  final ExpenseRepository _repository;
  final Uuid _uuid = const Uuid();

  List<ExpenseModel> _expenses = [];
  ExpenseModel? _selectedExpense;
  bool _isLoading = false;
  String? _error;

  // Filters
  String? _selectedGroupId;
  String? _selectedCategory;
  SplitType? _selectedSplitType;
  DateTime? _startDate;
  DateTime? _endDate;

  ExpenseProvider(this._repository);

  // Getters
  List<ExpenseModel> get expenses => _getFilteredExpenses();
  List<ExpenseModel> get allExpenses => _expenses;
  ExpenseModel? get selectedExpense => _selectedExpense;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get hasSelectedExpense => _selectedExpense != null;

  String? get selectedGroupId => _selectedGroupId;
  String? get selectedCategory => _selectedCategory;
  SplitType? get selectedSplitType => _selectedSplitType;
  DateTime? get startDate => _startDate;
  DateTime? get endDate => _endDate;

  /// Initialize provider
  Future<void> init() async {
    await _repository.init();
    await loadExpenses();
  }

  /// Load all expenses
  Future<void> loadExpenses() async {
    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      _expenses = _repository.getExpensesSortedByDate();

      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Get filtered expenses based on current filters
  List<ExpenseModel> _getFilteredExpenses() {
    var filtered = List<ExpenseModel>.from(_expenses);

    if (_selectedGroupId != null) {
      filtered = filtered.where((e) => e.groupId == _selectedGroupId).toList();
    }

    if (_selectedCategory != null) {
      filtered = filtered
          .where((e) => e.category == _selectedCategory)
          .toList();
    }

    if (_selectedSplitType != null) {
      filtered = filtered
          .where((e) => e.splitType == _selectedSplitType)
          .toList();
    }

    if (_startDate != null && _endDate != null) {
      filtered = filtered
          .where(
            (e) =>
                e.date.isAfter(_startDate!.subtract(const Duration(days: 1))) &&
                e.date.isBefore(_endDate!.add(const Duration(days: 1))),
          )
          .toList();
    }

    return filtered;
  }

  /// Set selected expense
  void setSelectedExpense(ExpenseModel? expense) {
    _selectedExpense = expense;
    notifyListeners();
  }

  /// Create a new expense
  Future<ExpenseModel?> createExpense({
    required String title,
    String? description,
    required double amount,
    required String paidBy,
    String? groupId,
    required SplitType splitType,
    required List<Participant> participants,
    DateTime? date,
    String? category,
    String? imageUrl,
    List<String>? tags,
  }) async {
    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      final now = DateTime.now();
      final expense = ExpenseModel(
        id: _uuid.v4(),
        title: title,
        description: description,
        amount: amount,
        paidBy: paidBy,
        groupId: groupId,
        splitType: splitType,
        participants: participants,
        date: date ?? now,
        category: category,
        createdAt: now,
        updatedAt: now,
        imageUrl: imageUrl,
        tags: tags,
      );

      await _repository.createExpense(expense);
      _expenses.insert(0, expense);

      _isLoading = false;
      notifyListeners();
      return expense;
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
      return null;
    }
  }

  /// Update an existing expense
  Future<bool> updateExpense(ExpenseModel expense) async {
    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      final updatedExpense = expense.copyWith(updatedAt: DateTime.now());
      await _repository.updateExpense(updatedExpense);

      // Create a new list to avoid ConcurrentModificationError
      _expenses = _expenses.map((e) {
        return e.id == expense.id ? updatedExpense : e;
      }).toList();

      if (_selectedExpense?.id == expense.id) {
        _selectedExpense = updatedExpense;
      }

      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Delete an expense
  Future<bool> deleteExpense(String id) async {
    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      await _repository.deleteExpense(id);
      _expenses.removeWhere((e) => e.id == id);

      if (_selectedExpense?.id == id) {
        _selectedExpense = null;
      }

      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Calculate balances for a group or all expenses
  Map<String, Map<String, double>> calculateBalances({String? groupId}) {
    final relevantExpenses = groupId != null
        ? _expenses.where((e) => e.groupId == groupId).toList()
        : _expenses;

    // Map of userId -> Map of otherUserId -> amount owed
    final Map<String, Map<String, double>> balances = {};

    for (final expense in relevantExpenses) {
      final payer = expense.paidBy;

      for (final participant in expense.participants) {
        // Skip if it's the payer or if they've already paid
        if (participant.userId == payer || participant.isPaid) continue;

        balances.putIfAbsent(participant.userId, () => {});
        balances[participant.userId]![payer] =
            (balances[participant.userId]![payer] ?? 0) + participant.amount;
      }
    }

    return balances;
  }

  /// Calculate simplified settlements (who owes whom)
  List<Settlement> calculateSettlements({String? groupId}) {
    final balances = calculateBalances(groupId: groupId);
    final settlements = <Settlement>[];

    // Calculate net balances for each user
    final Map<String, double> netBalances = {};

    balances.forEach((debtor, creditors) {
      creditors.forEach((creditor, amount) {
        netBalances[debtor] = (netBalances[debtor] ?? 0) - amount;
        netBalances[creditor] = (netBalances[creditor] ?? 0) + amount;
      });
    });

    // Create settlements using greedy algorithm
    final debtors =
        netBalances.entries
            .where((e) => e.value < -0.01)
            .map((e) => MapEntry(e.key, -e.value))
            .toList()
          ..sort((a, b) => b.value.compareTo(a.value));

    final creditors = netBalances.entries.where((e) => e.value > 0.01).toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    int debtorIndex = 0;
    int creditorIndex = 0;

    while (debtorIndex < debtors.length && creditorIndex < creditors.length) {
      final debtor = debtors[debtorIndex];
      final creditor = creditors[creditorIndex];

      final amount = debtor.value < creditor.value
          ? debtor.value
          : creditor.value;

      settlements.add(
        Settlement(
          fromUserId: debtor.key,
          toUserId: creditor.key,
          amount: amount,
        ),
      );

      debtors[debtorIndex] = MapEntry(debtor.key, debtor.value - amount);
      creditors[creditorIndex] = MapEntry(
        creditor.key,
        creditor.value - amount,
      );

      if (debtors[debtorIndex].value < 0.01) debtorIndex++;
      if (creditors[creditorIndex].value < 0.01) creditorIndex++;
    }

    return settlements;
  }

  /// Get total amount for user (paid)
  double getTotalPaidByUser(String userId) {
    return _repository.getTotalExpenseAmountForUser(userId);
  }

  /// Get total amount owed by user
  double getTotalOwedByUser(String userId) {
    return _repository.getTotalAmountOwedByUser(userId);
  }

  /// Get expenses by group
  List<ExpenseModel> getExpensesByGroup(String groupId) {
    return _repository.getExpensesByGroupId(groupId);
  }

  /// Get all categories
  List<String> getAllCategories() {
    return _repository.getAllCategories();
  }

  /// Search expenses
  List<ExpenseModel> searchExpenses(String query) {
    return _repository.searchExpenses(query);
  }

  /// Set filters
  void setGroupFilter(String? groupId) {
    _selectedGroupId = groupId;
    notifyListeners();
  }

  void setCategoryFilter(String? category) {
    _selectedCategory = category;
    notifyListeners();
  }

  void setSplitTypeFilter(SplitType? splitType) {
    _selectedSplitType = splitType;
    notifyListeners();
  }

  void setDateRangeFilter(DateTime? start, DateTime? end) {
    _startDate = start;
    _endDate = end;
    notifyListeners();
  }

  void clearFilters() {
    _selectedGroupId = null;
    _selectedCategory = null;
    _selectedSplitType = null;
    _startDate = null;
    _endDate = null;
    notifyListeners();
  }

  /// Clear error
  void clearError() {
    _error = null;
    notifyListeners();
  }
}

/// Settlement class for simplified balance calculations
class Settlement {
  final String fromUserId;
  final String toUserId;
  final double amount;

  Settlement({
    required this.fromUserId,
    required this.toUserId,
    required this.amount,
  });
}
