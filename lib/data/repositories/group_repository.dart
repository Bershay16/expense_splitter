import 'package:hive/hive.dart';
import '../models/group_model.dart';
import '../../core/constants/app_constants.dart';

/// Repository for managing group data with Hive
class GroupRepository {
  late Box<GroupModel> _groupBox;

  /// Initialize the repository
  Future<void> init() async {
    _groupBox = await Hive.openBox<GroupModel>(AppConstants.groupBoxName);
  }

  /// Get all groups
  List<GroupModel> getAllGroups() {
    return _groupBox.values.toList();
  }

  /// Get group by ID
  GroupModel? getGroupById(String id) {
    return _groupBox.get(id);
  }

  /// Get groups by user ID (groups where user is a member)
  List<GroupModel> getGroupsByUserId(String userId) {
    return _groupBox.values
        .where((group) => group.memberIds.contains(userId))
        .toList();
  }

  /// Get groups created by user
  List<GroupModel> getGroupsCreatedBy(String userId) {
    return _groupBox.values
        .where((group) => group.createdBy == userId)
        .toList();
  }

  /// Create a new group
  Future<void> createGroup(GroupModel group) async {
    await _groupBox.put(group.id, group);
  }

  /// Update an existing group
  Future<void> updateGroup(GroupModel group) async {
    await _groupBox.put(group.id, group);
  }

  /// Delete a group
  Future<void> deleteGroup(String id) async {
    await _groupBox.delete(id);
  }

  /// Add member to group
  Future<void> addMember(String groupId, String userId) async {
    final group = _groupBox.get(groupId);
    if (group != null && !group.memberIds.contains(userId)) {
      final updatedGroup = group.copyWith(
        memberIds: [...group.memberIds, userId],
        updatedAt: DateTime.now(),
      );
      await _groupBox.put(groupId, updatedGroup);
    }
  }

  /// Remove member from group
  Future<void> removeMember(String groupId, String userId) async {
    final group = _groupBox.get(groupId);
    if (group != null) {
      final updatedMembers = group.memberIds
          .where((id) => id != userId)
          .toList();
      final updatedGroup = group.copyWith(
        memberIds: updatedMembers,
        updatedAt: DateTime.now(),
      );
      await _groupBox.put(groupId, updatedGroup);
    }
  }

  /// Search groups by name
  List<GroupModel> searchGroups(String query) {
    if (query.isEmpty) return getAllGroups();

    final lowerQuery = query.toLowerCase();
    return _groupBox.values
        .where(
          (group) =>
              group.name.toLowerCase().contains(lowerQuery) ||
              (group.description?.toLowerCase().contains(lowerQuery) ?? false),
        )
        .toList();
  }

  /// Check if group exists
  bool groupExists(String id) {
    return _groupBox.containsKey(id);
  }

  /// Get total group count
  int getGroupCount() {
    return _groupBox.length;
  }

  /// Get groups sorted by creation date
  List<GroupModel> getGroupsSortedByDate({bool descending = true}) {
    final groups = getAllGroups();
    groups.sort(
      (a, b) => descending
          ? b.createdAt.compareTo(a.createdAt)
          : a.createdAt.compareTo(b.createdAt),
    );
    return groups;
  }

  /// Clear all groups (use with caution)
  Future<void> clearAll() async {
    await _groupBox.clear();
  }

  /// Close the box
  Future<void> close() async {
    await _groupBox.close();
  }
}
