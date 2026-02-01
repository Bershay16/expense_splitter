import 'package:hive/hive.dart';
import '../models/expense_model.dart';
import '../../core/constants/app_constants.dart';

/// Repository for managing expense data with Hive
class ExpenseRepository {
  late Box<ExpenseModel> _expenseBox;

  /// Initialize the repository
  Future<void> init() async {
    _expenseBox = await Hive.openBox<ExpenseModel>(AppConstants.expenseBoxName);
  }

  /// Get all expenses
  List<ExpenseModel> getAllExpenses() {
    return _expenseBox.values.toList();
  }

  /// Get expense by ID
  ExpenseModel? getExpenseById(String id) {
    return _expenseBox.get(id);
  }

  /// Get expenses by group ID
  List<ExpenseModel> getExpensesByGroupId(String groupId) {
    return _expenseBox.values
        .where((expense) => expense.groupId == groupId)
        .toList();
  }

  /// Get expenses paid by user
  List<ExpenseModel> getExpensesPaidBy(String userId) {
    return _expenseBox.values
        .where((expense) => expense.paidBy == userId)
        .toList();
  }

  /// Get expenses where user is a participant
  List<ExpenseModel> getExpensesByParticipant(String userId) {
    return _expenseBox.values
        .where((expense) => expense.participants.any((p) => p.userId == userId))
        .toList();
  }

  /// Get expenses by date range
  List<ExpenseModel> getExpensesByDateRange(DateTime start, DateTime end) {
    return _expenseBox.values
        .where(
          (expense) =>
              expense.date.isAfter(start.subtract(const Duration(days: 1))) &&
              expense.date.isBefore(end.add(const Duration(days: 1))),
        )
        .toList();
  }

  /// Get expenses by category
  List<ExpenseModel> getExpensesByCategory(String category) {
    return _expenseBox.values
        .where((expense) => expense.category == category)
        .toList();
  }

  /// Get expenses by split type
  List<ExpenseModel> getExpensesBySplitType(SplitType splitType) {
    return _expenseBox.values
        .where((expense) => expense.splitType == splitType)
        .toList();
  }

  /// Create a new expense
  Future<void> createExpense(ExpenseModel expense) async {
    await _expenseBox.put(expense.id, expense);
  }

  /// Update an existing expense
  Future<void> updateExpense(ExpenseModel expense) async {
    await _expenseBox.put(expense.id, expense);
  }

  /// Delete an expense
  Future<void> deleteExpense(String id) async {
    await _expenseBox.delete(id);
  }

  /// Search expenses by title or description
  List<ExpenseModel> searchExpenses(String query) {
    if (query.isEmpty) return getAllExpenses();

    final lowerQuery = query.toLowerCase();
    return _expenseBox.values
        .where(
          (expense) =>
              expense.title.toLowerCase().contains(lowerQuery) ||
              (expense.description?.toLowerCase().contains(lowerQuery) ??
                  false) ||
              (expense.category?.toLowerCase().contains(lowerQuery) ?? false),
        )
        .toList();
  }

  /// Get expenses sorted by date
  List<ExpenseModel> getExpensesSortedByDate({bool descending = true}) {
    final expenses = getAllExpenses();
    expenses.sort(
      (a, b) =>
          descending ? b.date.compareTo(a.date) : a.date.compareTo(b.date),
    );
    return expenses;
  }

  /// Get expenses sorted by amount
  List<ExpenseModel> getExpensesSortedByAmount({bool descending = true}) {
    final expenses = getAllExpenses();
    expenses.sort(
      (a, b) => descending
          ? b.amount.compareTo(a.amount)
          : a.amount.compareTo(b.amount),
    );
    return expenses;
  }

  /// Get total expense amount
  double getTotalExpenseAmount() {
    return _expenseBox.values.fold(0.0, (sum, expense) => sum + expense.amount);
  }

  /// Get total expense amount for a user
  double getTotalExpenseAmountForUser(String userId) {
    return _expenseBox.values
        .where((expense) => expense.paidBy == userId)
        .fold(0.0, (sum, expense) => sum + expense.amount);
  }

  /// Get total amount owed by a user
  double getTotalAmountOwedByUser(String userId) {
    return _expenseBox.values
        .where((expense) => expense.participants.any((p) => p.userId == userId))
        .fold(0.0, (sum, expense) {
          final participant = expense.participants.firstWhere(
            (p) => p.userId == userId,
          );
          return sum + (participant.isPaid ? 0 : participant.amount);
        });
  }

  /// Get all unique categories
  List<String> getAllCategories() {
    final categories = _expenseBox.values
        .where((expense) => expense.category != null)
        .map((expense) => expense.category!)
        .toSet()
        .toList();
    categories.sort();
    return categories;
  }

  /// Check if expense exists
  bool expenseExists(String id) {
    return _expenseBox.containsKey(id);
  }

  /// Get total expense count
  int getExpenseCount() {
    return _expenseBox.length;
  }

  /// Clear all expenses (use with caution)
  Future<void> clearAll() async {
    await _expenseBox.clear();
  }

  /// Close the box
  Future<void> close() async {
    await _expenseBox.close();
  }
}
