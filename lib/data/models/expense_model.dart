import 'package:hive/hive.dart';
import 'package:equatable/equatable.dart';
import '../../core/constants/app_constants.dart';

part 'expense_model.g.dart';

/// Enum for split types
@HiveType(typeId: AppConstants.splitTypeId)
enum SplitType {
  @HiveField(0)
  equal,

  @HiveField(1)
  percentage,

  @HiveField(2)
  custom,
}

/// Participant in an expense with their split details
@HiveType(typeId: AppConstants.participantTypeId)
class Participant extends Equatable {
  @HiveField(0)
  final String userId;

  @HiveField(1)
  final double amount;

  @HiveField(2)
  final double? percentage;

  @HiveField(3)
  final bool isPaid;

  @HiveField(4)
  final String? note; // Comment/note for this participant (e.g., payment method)

  @HiveField(5)
  final double paidAmount; // Amount already paid (for partial payments)

  const Participant({
    required this.userId,
    required this.amount,
    this.percentage,
    this.isPaid = false,
    this.note,
    this.paidAmount = 0,
  });

  /// Get remaining amount to be paid
  double get remainingAmount => amount - paidAmount;

  Participant copyWith({
    String? userId,
    double? amount,
    double? percentage,
    bool? isPaid,
    String? note,
    double? paidAmount,
  }) {
    return Participant(
      userId: userId ?? this.userId,
      amount: amount ?? this.amount,
      percentage: percentage ?? this.percentage,
      isPaid: isPaid ?? this.isPaid,
      note: note ?? this.note,
      paidAmount: paidAmount ?? this.paidAmount,
    );
  }

  @override
  List<Object?> get props => [
    userId,
    amount,
    percentage,
    isPaid,
    note,
    paidAmount,
  ];
}

/// Expense model for storing expense information
@HiveType(typeId: AppConstants.expenseTypeId)
class ExpenseModel extends Equatable {
  @HiveField(0)
  final String id;

  @HiveField(1)
  final String title;

  @HiveField(2)
  final String? description;

  @HiveField(3)
  final double amount;

  @HiveField(4)
  final String paidBy;

  @HiveField(5)
  final String? groupId;

  @HiveField(6)
  final SplitType splitType;

  @HiveField(7)
  final List<Participant> participants;

  @HiveField(8)
  final DateTime date;

  @HiveField(9)
  final String? category;

  @HiveField(10)
  final DateTime createdAt;

  @HiveField(11)
  final DateTime updatedAt;

  @HiveField(12)
  final String? imageUrl;

  @HiveField(13)
  final List<String>? tags;

  const ExpenseModel({
    required this.id,
    required this.title,
    this.description,
    required this.amount,
    required this.paidBy,
    this.groupId,
    required this.splitType,
    required this.participants,
    required this.date,
    this.category,
    required this.createdAt,
    required this.updatedAt,
    this.imageUrl,
    this.tags,
  });

  ExpenseModel copyWith({
    String? id,
    String? title,
    String? description,
    double? amount,
    String? paidBy,
    String? groupId,
    SplitType? splitType,
    List<Participant>? participants,
    DateTime? date,
    String? category,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? imageUrl,
    List<String>? tags,
  }) {
    return ExpenseModel(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      amount: amount ?? this.amount,
      paidBy: paidBy ?? this.paidBy,
      groupId: groupId ?? this.groupId,
      splitType: splitType ?? this.splitType,
      participants: participants ?? this.participants,
      date: date ?? this.date,
      category: category ?? this.category,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      imageUrl: imageUrl ?? this.imageUrl,
      tags: tags ?? this.tags,
    );
  }

  @override
  List<Object?> get props => [
    id,
    title,
    description,
    amount,
    paidBy,
    groupId,
    splitType,
    participants,
    date,
    category,
    createdAt,
    updatedAt,
    imageUrl,
    tags,
  ];
}
