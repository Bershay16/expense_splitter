import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../data/models/user_model.dart';
import '../data/repositories/user_repository.dart';
import '../core/constants/app_constants.dart';

/// Provider for managing users
class UserProvider extends ChangeNotifier {
  final UserRepository _repository;
  final Uuid _uuid = const Uuid();

  List<UserModel> _users = [];
  UserModel? _currentUser;
  bool _isLoading = false;
  String? _error;
  late Box _settingsBox;

  UserProvider(this._repository);

  // Getters
  List<UserModel> get users => _users;
  UserModel? get currentUser => _currentUser;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get hasCurrentUser => _currentUser != null;

  /// Initialize provider
  Future<void> init() async {
    await _repository.init();
    _settingsBox = await Hive.openBox(AppConstants.settingsBoxName);
    await loadUsers();
    await _loadCurrentUser();
  }

  /// Load current user from storage
  Future<void> _loadCurrentUser() async {
    final savedUserId =
        _settingsBox.get(AppConstants.currentUserIdKey) as String?;
    if (savedUserId != null) {
      _currentUser = getUserById(savedUserId);
      if (_currentUser != null) {
        notifyListeners();
      }
    }
  }

  /// Load all users
  Future<void> loadUsers() async {
    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      _users = _repository.getAllUsers();

      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Set current user
  Future<void> setCurrentUser(UserModel user) async {
    _currentUser = user;
    await _settingsBox.put(AppConstants.currentUserIdKey, user.id);
    notifyListeners();
  }

  /// Create a new user
  Future<UserModel?> createUser({
    required String name,
    String? email,
    String? phoneNumber,
  }) async {
    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      final now = DateTime.now();
      final user = UserModel(
        id: _uuid.v4(),
        name: name,
        email: email,
        phoneNumber: phoneNumber,
        createdAt: now,
        updatedAt: now,
      );

      await _repository.createUser(user);
      _users.add(user);

      _isLoading = false;
      notifyListeners();
      return user;
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
      return null;
    }
  }

  /// Update an existing user
  Future<bool> updateUser(UserModel user) async {
    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      final updatedUser = user.copyWith(updatedAt: DateTime.now());
      await _repository.updateUser(updatedUser);

      final index = _users.indexWhere((u) => u.id == user.id);
      if (index != -1) {
        _users[index] = updatedUser;
      }

      if (_currentUser?.id == user.id) {
        _currentUser = updatedUser;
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

  /// Delete a user
  /// Note: This does not cascade delete related expenses/groups.
  /// Expenses where this user is paidBy or a participant will show "Unknown".
  Future<bool> deleteUser(String id) async {
    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      await _repository.deleteUser(id);
      _users.removeWhere((u) => u.id == id);

      if (_currentUser?.id == id) {
        _currentUser = null;
        // Also clear from settings storage
        await _settingsBox.delete(AppConstants.currentUserIdKey);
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

  /// Get user by ID
  UserModel? getUserById(String id) {
    return _repository.getUserById(id);
  }

  /// Get users by IDs
  List<UserModel> getUsersByIds(List<String> ids) {
    return _repository.getUsersByIds(ids);
  }

  /// Search users
  List<UserModel> searchUsers(String query) {
    return _repository.searchUsers(query);
  }

  /// Clear error
  void clearError() {
    _error = null;
    notifyListeners();
  }
}
