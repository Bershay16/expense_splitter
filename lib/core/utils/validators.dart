import '../../data/models/expense_model.dart';

/// Validator class for input validation
class Validators {
  /// Validate name (user, group, expense title)
  static String? validateName(String? value, {String fieldName = 'Name'}) {
    if (value == null || value.trim().isEmpty) {
      return '$fieldName is required';
    }
    final trimmedValue = value.trim();
    if (trimmedValue.length < 2) {
      return '$fieldName must be at least 2 characters';
    }
    if (trimmedValue.length > 50) {
      return '$fieldName must not exceed 50 characters';
    }
    return null;
  }

  /// Validate email
  static String? validateEmail(String? value) {
    if (value == null || value.trim().isEmpty) {
      return null; // Email is optional
    }

    final emailRegex = RegExp(
      r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
    );

    if (!emailRegex.hasMatch(value)) {
      return 'Please enter a valid email';
    }
    return null;
  }

  /// Validate phone number
  static String? validatePhoneNumber(String? value) {
    if (value == null || value.trim().isEmpty) {
      return null; // Phone is optional
    }

    final phoneRegex = RegExp(r'^\+?[\d\s-()]+$');

    if (!phoneRegex.hasMatch(value)) {
      return 'Please enter a valid phone number';
    }
    if (value.replaceAll(RegExp(r'[^\d]'), '').length < 10) {
      return 'Phone number must be at least 10 digits';
    }
    return null;
  }

  /// Validate amount
  static String? validateAmount(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Amount is required';
    }

    final amount = double.tryParse(value.replaceAll(',', ''));
    if (amount == null) {
      return 'Please enter a valid amount';
    }
    if (amount <= 0) {
      return 'Amount must be greater than 0';
    }
    if (amount > 999999999.99) {
      return 'Amount is too large';
    }
    return null;
  }

  /// Validate description
  static String? validateDescription(String? value) {
    if (value == null || value.trim().isEmpty) {
      return null; // Description is optional
    }
    if (value.length > 200) {
      return 'Description must not exceed 200 characters';
    }
    return null;
  }

  /// Validate percentage split
  static String? validatePercentageSplit(List<Participant> participants) {
    final totalPercentage = participants.fold<double>(
      0.0,
      (sum, p) => sum + (p.percentage ?? 0),
    );

    if ((totalPercentage - 100).abs() > 0.01) {
      return 'Total percentage must equal 100%';
    }
    return null;
  }

  /// Validate custom split
  static String? validateCustomSplit(
    List<Participant> participants,
    double totalAmount,
  ) {
    final totalSplit = participants.fold<double>(
      0.0,
      (sum, p) => sum + p.amount,
    );

    if ((totalSplit - totalAmount).abs() > 0.01) {
      return 'Total split must equal the expense amount';
    }
    return null;
  }

  /// Validate participant count
  static String? validateParticipants(List<Participant> participants) {
    if (participants.isEmpty) {
      return 'At least one participant is required';
    }
    if (participants.length > 50) {
      return 'Too many participants (max 50)';
    }
    return null;
  }
}
