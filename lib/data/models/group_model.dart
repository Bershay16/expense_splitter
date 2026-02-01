import 'package:hive/hive.dart';
import 'package:equatable/equatable.dart';
import '../../core/constants/app_constants.dart';

part 'group_model.g.dart';

/// Group model for storing group information
@HiveType(typeId: AppConstants.groupTypeId)
class GroupModel extends Equatable {
  @HiveField(0)
  final String id;

  @HiveField(1)
  final String name;

  @HiveField(2)
  final String? description;

  @HiveField(3)
  final List<String> memberIds;

  @HiveField(4)
  final String createdBy;

  @HiveField(5)
  final DateTime createdAt;

  @HiveField(6)
  final DateTime updatedAt;

  @HiveField(7)
  final String? imageUrl;

  const GroupModel({
    required this.id,
    required this.name,
    this.description,
    required this.memberIds,
    required this.createdBy,
    required this.createdAt,
    required this.updatedAt,
    this.imageUrl,
  });

  GroupModel copyWith({
    String? id,
    String? name,
    String? description,
    List<String>? memberIds,
    String? createdBy,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? imageUrl,
  }) {
    return GroupModel(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      memberIds: memberIds ?? this.memberIds,
      createdBy: createdBy ?? this.createdBy,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      imageUrl: imageUrl ?? this.imageUrl,
    );
  }

  @override
  List<Object?> get props => [
    id,
    name,
    description,
    memberIds,
    createdBy,
    createdAt,
    updatedAt,
    imageUrl,
  ];
}
