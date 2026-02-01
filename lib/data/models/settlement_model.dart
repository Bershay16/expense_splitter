import 'package:hive/hive.dart';
import 'package:equatable/equatable.dart';
import '../../core/constants/app_constants.dart';

part 'settlement_model.g.dart';

/// Settlement model for tracking who owes whom
@HiveType(typeId: AppConstants.settlementTypeId)
class SettlementModel extends Equatable {
  @HiveField(0)
  final String id;

  @HiveField(1)
  final String fromUserId;

  @HiveField(2)
  final String toUserId;

  @HiveField(3)
  final double amount;

  @HiveField(4)
  final String? groupId;

  @HiveField(5)
  final bool isSettled;

  @HiveField(6)
  final DateTime? settledAt;

  @HiveField(7)
  final DateTime createdAt;

  @HiveField(8)
  final DateTime updatedAt;

  @HiveField(9)
  final String? notes;

  const SettlementModel({
    required this.id,
    required this.fromUserId,
    required this.toUserId,
    required this.amount,
    this.groupId,
    this.isSettled = false,
    this.settledAt,
    required this.createdAt,
    required this.updatedAt,
    this.notes,
  });

  SettlementModel copyWith({
    String? id,
    String? fromUserId,
    String? toUserId,
    double? amount,
    String? groupId,
    bool? isSettled,
    DateTime? settledAt,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? notes,
  }) {
    return SettlementModel(
      id: id ?? this.id,
      fromUserId: fromUserId ?? this.fromUserId,
      toUserId: toUserId ?? this.toUserId,
      amount: amount ?? this.amount,
      groupId: groupId ?? this.groupId,
      isSettled: isSettled ?? this.isSettled,
      settledAt: settledAt ?? this.settledAt,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      notes: notes ?? this.notes,
    );
  }

  @override
  List<Object?> get props => [
    id,
    fromUserId,
    toUserId,
    amount,
    groupId,
    isSettled,
    settledAt,
    createdAt,
    updatedAt,
    notes,
  ];
}
