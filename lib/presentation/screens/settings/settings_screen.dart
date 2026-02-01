import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../providers/theme_provider.dart';
import '../../../providers/user_provider.dart';
import '../../../providers/expense_provider.dart';
import '../../widgets/custom_text_field.dart';
import '../../../core/utils/validators.dart';

/// Settings screen with a premium, awesome UI
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          _buildAppBar(context),
          SliverList(
            delegate: SliverChildListDelegate([
              _buildProfileSection(context),
              _buildThemeSection(context),
              _buildStatsSection(context),
              _buildFaqSection(context),
              _buildAppInfoSection(context),
              _buildFooter(context),
            ]),
          ),
        ],
      ),
    );
  }

  Widget _buildAppBar(BuildContext context) {
    return SliverAppBar.large(
      title: const Text(
        'Settings',
        style: TextStyle(fontWeight: FontWeight.bold),
      ),
      expandedHeight: 120,
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      surfaceTintColor: Colors.transparent,
      floating: false,
      pinned: true,
    );
  }

  Widget _buildProfileSection(BuildContext context) {
    return Consumer<UserProvider>(
      builder: (context, userProvider, _) {
        final currentUser = userProvider.currentUser;
        if (currentUser == null) return const SizedBox.shrink();

        return Padding(
          padding: const EdgeInsets.all(16.0),
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  AppColors.primaryBlue,
                  AppColors.primaryBlue.withOpacity(0.8),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primaryBlue.withOpacity(0.3),
                  blurRadius: 20,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 35,
                  backgroundColor: Colors.white.withOpacity(0.2),
                  child: Text(
                    currentUser.name.substring(0, 1).toUpperCase(),
                    style: const TextStyle(
                      fontSize: 30,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(width: 20),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        currentUser.name,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      Text(
                        currentUser.email ?? 'Member since Dec 2025',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.white.withOpacity(0.8),
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () =>
                      _showEditProfileDialog(context, userProvider),
                  icon: const Icon(
                    Icons.edit_note_rounded,
                    color: Colors.white,
                    size: 28,
                  ),
                ),
              ],
            ),
          ),
        ).animate().fadeIn(duration: 600.ms).slideY(begin: 0.2, end: 0);
      },
    );
  }

  Widget _buildThemeSection(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionHeader(context, 'APPEARANCE', Icons.palette_outlined),
          const SizedBox(height: 12),
          Consumer<ThemeProvider>(
            builder: (context, themeProvider, _) {
              return Card(
                elevation: 0,
                color: Theme.of(
                  context,
                ).colorScheme.surfaceContainerHighest.withOpacity(0.3),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Column(
                    children: [
                      _buildThemeOption(
                        context,
                        'Light Mode',
                        Icons.light_mode_outlined,
                        themeProvider.themeMode == ThemeMode.light,
                        () => themeProvider.setThemeMode(ThemeMode.light),
                      ),
                      _buildThemeOption(
                        context,
                        'Dark Mode',
                        Icons.dark_mode_outlined,
                        themeProvider.themeMode == ThemeMode.dark,
                        () => themeProvider.setThemeMode(ThemeMode.dark),
                      ),
                      _buildThemeOption(
                        context,
                        'System Default',
                        Icons.settings_brightness_outlined,
                        themeProvider.themeMode == ThemeMode.system,
                        () => themeProvider.setThemeMode(ThemeMode.system),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildThemeOption(
    BuildContext context,
    String title,
    IconData icon,
    bool isSelected,
    VoidCallback onTap,
  ) {
    return ListTile(
      leading: Icon(icon, color: isSelected ? AppColors.primaryBlue : null),
      title: Text(
        title,
        style: TextStyle(
          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
        ),
      ),
      trailing: isSelected
          ? Icon(Icons.check_circle, color: AppColors.primaryBlue)
          : null,
      onTap: onTap,
    );
  }

  Widget _buildStatsSection(BuildContext context) {
    return Consumer2<ExpenseProvider, UserProvider>(
      builder: (context, expenseProvider, userProvider, _) {
        final totalExpenses = expenseProvider.allExpenses.length;
        final settledCount = expenseProvider.allExpenses
            .where((e) => e.participants.every((p) => p.isPaid))
            .length;
        final pendingCount = totalExpenses - settledCount;

        // Calculate total amount
        final totalAmount = expenseProvider.allExpenses.fold<double>(
          0,
          (sum, e) => sum + e.amount,
        );

        // Calculate pending amount
        final pendingAmount = expenseProvider.allExpenses.fold<double>(0, (
          sum,
          e,
        ) {
          final unpaid = e.participants
              .where((p) => !p.isPaid)
              .fold<double>(0, (s, p) => s + p.amount);
          return sum + unpaid;
        });

        final peopleCount = userProvider.users.length;

        return Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildSectionHeader(
                context,
                'YOUR ACTIVITY',
                Icons.analytics_outlined,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  _buildStatCard(
                    context,
                    'Total Bills',
                    totalExpenses.toString(),
                    Colors.blue,
                  ),
                  const SizedBox(width: 12),
                  _buildStatCard(
                    context,
                    'Settled',
                    settledCount.toString(),
                    Colors.green,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  _buildStatCard(
                    context,
                    'Pending',
                    pendingCount.toString(),
                    Colors.orange,
                  ),
                  const SizedBox(width: 12),
                  _buildStatCard(
                    context,
                    'People',
                    peopleCount.toString(),
                    Colors.purple,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  _buildStatCard(
                    context,
                    'Total Spent',
                    '₹${totalAmount.toStringAsFixed(0)}',
                    Colors.teal,
                  ),
                  const SizedBox(width: 12),
                  _buildStatCard(
                    context,
                    'Pending Amt',
                    '₹${pendingAmount.toStringAsFixed(0)}',
                    Colors.red,
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildStatCard(
    BuildContext context,
    String label,
    String value,
    Color color,
  ) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: color.withOpacity(0.2)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                color: color,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              value,
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFaqSection(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionHeader(
            context,
            'HELP & FAQ',
            Icons.help_outline_rounded,
          ),
          const SizedBox(height: 12),
          _buildFaqItem(
            context,
            'How to add split expenses?',
            'When creating an expense, toggle "Split Among All" to add multiple participants and set individual amounts or percentages.',
          ),
          _buildFaqItem(
            context,
            'What is "Un-splittable" amount?',
            'When an amount cannot be divided equally (e.g., ₹100 split 3 ways), the app highlights the remainder so you can adjust it.',
          ),
          _buildFaqItem(
            context,
            'How to settle balances?',
            'Go to the expense details and tap "Paid" next to a participant to mark their amount as settled.',
          ),
          _buildFaqItem(
            context,
            'How to use swipe actions?',
            'On the Expenses screen, swipe a card to the Right to Edit and to the Left to Delete quickly.',
          ),
          _buildFaqItem(
            context,
            'How to quick edit expense name?',
            'Long-press on any expense card to quickly edit just the expense title without opening the full form.',
          ),
        ],
      ),
    );
  }

  Widget _buildFaqItem(BuildContext context, String question, String answer) {
    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      clipBehavior: Clip.antiAlias, // Clip content to border radius
      child: Theme(
        // Remove the default ExpansionTile divider
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          title: Text(
            question,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
          ),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Text(
                answer,
                style: const TextStyle(fontSize: 13, color: Colors.grey),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAppInfoSection(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionHeader(
            context,
            'APPLICATION',
            Icons.info_outline_rounded,
          ),
          const SizedBox(height: 12),
          Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              children: [
                ListTile(
                  title: const Text('Version'),
                  trailing: Text(
                    AppConstants.appVersion,
                    style: const TextStyle(color: Colors.grey),
                  ),
                ),
                ListTile(
                  title: const Text('Developer'),
                  trailing: const Text(
                    'Bershay',
                    style: TextStyle(
                      color: Colors.blue,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFooter(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 32, 16, 48),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.grey.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.rocket_launch_rounded, color: Colors.blue),
          ),
          const SizedBox(height: 12),
          const Text(
            'Expense Splitter',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
          Text(
            'Simplified splitting for everyone',
            style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
          ),
          const SizedBox(height: 24),
          Text(
            'Made with ❤️ by Bershay',
            style: TextStyle(color: Colors.grey.withOpacity(0.5), fontSize: 10),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(
    BuildContext context,
    String title,
    IconData icon,
  ) {
    return Row(
      children: [
        Icon(icon, size: 16, color: Colors.grey),
        const SizedBox(width: 8),
        Text(
          title,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.bold,
            letterSpacing: 1.5,
            color: Colors.grey,
          ),
        ),
      ],
    );
  }

  void _showEditProfileDialog(BuildContext context, UserProvider userProvider) {
    final nameController = TextEditingController(
      text: userProvider.currentUser?.name,
    );
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Edit Profile'),
        content: Form(
          key: formKey,
          child: CustomTextField(
            label: 'Your Name',
            controller: nameController,
            validator: (val) => Validators.validateName(val),
            prefixIcon: const Icon(Icons.person_outline),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              if (formKey.currentState!.validate()) {
                final user = userProvider.currentUser!;
                await userProvider.updateUser(
                  user.copyWith(name: nameController.text.trim()),
                );
                if (context.mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Name updated successfully!')),
                  );
                }
              }
            },
            child: const Text('Save Changes'),
          ),
        ],
      ),
    );
  }
}
