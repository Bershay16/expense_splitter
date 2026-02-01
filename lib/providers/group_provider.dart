import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import '../data/models/group_model.dart';
import '../data/repositories/group_repository.dart';

/// Provider for managing groups
class GroupProvider extends ChangeNotifier {
  final GroupRepository _repository;
  final Uuid _uuid = const Uuid();

  List<GroupModel> _groups = [];
  GroupModel? _selectedGroup;
  bool _isLoading = false;
  String? _error;

  GroupProvider(this._repository);

  // Getters
  List<GroupModel> get groups => _groups;
  GroupModel? get selectedGroup => _selectedGroup;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get hasSelectedGroup => _selectedGroup != null;

  /// Initialize provider
  Future<void> init() async {
    await _repository.init();
    await loadGroups();
  }

  /// Load all groups
  Future<void> loadGroups() async {
    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      _groups = _repository.getGroupsSortedByDate();

      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Set selected group
  void setSelectedGroup(GroupModel? group) {
    _selectedGroup = group;
    notifyListeners();
  }

  /// Create a new group
  Future<GroupModel?> createGroup({
    required String name,
    String? description,
    required List<String> memberIds,
    required String createdBy,
    String? imageUrl,
  }) async {
    try {
      final now = DateTime.now();
      final group = GroupModel(
        id: _uuid.v4(),
        name: name,
        description: description,
        memberIds: memberIds,
        createdBy: createdBy,
        createdAt: now,
        updatedAt: now,
        imageUrl: imageUrl,
      );

      await _repository.createGroup(group);
      _groups.insert(0, group);

      notifyListeners(); // Single notification
      return group;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return null;
    }
  }

  /// Update an existing group
  Future<bool> updateGroup(GroupModel group) async {
    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      final updatedGroup = group.copyWith(updatedAt: DateTime.now());
      await _repository.updateGroup(updatedGroup);

      final index = _groups.indexWhere((g) => g.id == group.id);
      if (index != -1) {
        _groups[index] = updatedGroup;
      }

      if (_selectedGroup?.id == group.id) {
        _selectedGroup = updatedGroup;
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

  /// Delete a group
  Future<bool> deleteGroup(String id) async {
    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      await _repository.deleteGroup(id);
      _groups.removeWhere((g) => g.id == id);

      if (_selectedGroup?.id == id) {
        _selectedGroup = null;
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

  /// Add member to group
  Future<bool> addMember(String groupId, String userId) async {
    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      await _repository.addMember(groupId, userId);
      await loadGroups();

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

  /// Remove member from group
  Future<bool> removeMember(String groupId, String userId) async {
    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      await _repository.removeMember(groupId, userId);
      await loadGroups();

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

  /// Get group by ID
  GroupModel? getGroupById(String id) {
    return _repository.getGroupById(id);
  }

  /// Get groups by user ID
  List<GroupModel> getGroupsByUserId(String userId) {
    return _repository.getGroupsByUserId(userId);
  }

  /// Search groups
  List<GroupModel> searchGroups(String query) {
    return _repository.searchGroups(query);
  }

  /// Clear error
  void clearError() {
    _error = null;
    notifyListeners();
  }
}
