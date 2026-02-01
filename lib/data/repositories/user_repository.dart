import 'package:hive/hive.dart';
import '../models/user_model.dart';
import '../../core/constants/app_constants.dart';

/// Repository for managing user data with Hive
class UserRepository {
  late Box<UserModel> _userBox;

  /// Initialize the repository
  Future<void> init() async {
    _userBox = await Hive.openBox<UserModel>(AppConstants.userBoxName);
  }

  /// Get all users
  List<UserModel> getAllUsers() {
    return _userBox.values.toList();
  }

  /// Get user by ID
  UserModel? getUserById(String id) {
    return _userBox.get(id);
  }

  /// Get users by IDs
  List<UserModel> getUsersByIds(List<String> ids) {
    return ids
        .map((id) => _userBox.get(id))
        .where((user) => user != null)
        .cast<UserModel>()
        .toList();
  }

  /// Create a new user
  Future<void> createUser(UserModel user) async {
    await _userBox.put(user.id, user);
  }

  /// Update an existing user
  Future<void> updateUser(UserModel user) async {
    await _userBox.put(user.id, user);
  }

  /// Delete a user
  Future<void> deleteUser(String id) async {
    await _userBox.delete(id);
  }

  /// Search users by name
  List<UserModel> searchUsers(String query) {
    if (query.isEmpty) return getAllUsers();

    final lowerQuery = query.toLowerCase();
    return _userBox.values
        .where(
          (user) =>
              user.name.toLowerCase().contains(lowerQuery) ||
              (user.email?.toLowerCase().contains(lowerQuery) ?? false) ||
              (user.phoneNumber?.contains(query) ?? false),
        )
        .toList();
  }

  /// Check if user exists
  bool userExists(String id) {
    return _userBox.containsKey(id);
  }

  /// Get total user count
  int getUserCount() {
    return _userBox.length;
  }

  /// Clear all users (use with caution)
  Future<void> clearAll() async {
    await _userBox.clear();
  }

  /// Close the box
  Future<void> close() async {
    await _userBox.close();
  }
}
