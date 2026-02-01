import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../core/utils/validators.dart';
import '../../../providers/user_provider.dart';
import '../../widgets/custom_text_field.dart';
import '../../widgets/empty_state.dart';

/// People/Friends management screen
class PeopleScreen extends StatefulWidget {
  const PeopleScreen({super.key});

  @override
  State<PeopleScreen> createState() => _PeopleScreenState();
}

class _PeopleScreenState extends State<PeopleScreen> {
  String _searchQuery = '';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('People'),
        actions: [
          IconButton(
            icon: const Icon(Icons.search),
            onPressed: () => _showSearchDialog(),
          ),
        ],
      ),
      body: Consumer<UserProvider>(
        builder: (context, userProvider, _) {
          var people = userProvider.users;

          // Apply search filter
          if (_searchQuery.isNotEmpty) {
            people = userProvider.searchUsers(_searchQuery);
          }

          if (people.isEmpty) {
            return EmptyState(
              icon: Icons.people_outline,
              title: 'No People Added',
              message: 'Add friends and family to split expenses with',
              actionLabel: 'Add Person',
              onAction: () => _showAddPersonDialog(),
            );
          }

          return Column(
            children: [
              Expanded(
                child: RefreshIndicator(
                  onRefresh: () => userProvider.loadUsers(),
                  child: ListView.builder(
                    padding: const EdgeInsets.only(bottom: 16, top: 8),
                    itemCount: people.length + 1,
                    itemBuilder: (context, index) {
                      if (index == people.length) {
                        // Watermark at the end
                        return Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: Center(
                            child: Text(
                              '© Developed by Bershay',
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.outline.withOpacity(0.6),
                                    fontSize: 11,
                                  ),
                            ),
                          ),
                        );
                      }

                      final person = people[index];
                      final isCurrentUser =
                          person.id == userProvider.currentUser?.id;

                      // Don't allow swipe actions on current user
                      if (isCurrentUser) {
                        return _buildPersonCard(person, isCurrentUser, index);
                      }

                      return Dismissible(
                        key: Key(person.id),
                        background: _buildSwipeBackground(
                          alignment: Alignment.centerLeft,
                          color: Theme.of(context).colorScheme.primary,
                          icon: Icons.edit,
                          label: 'Edit',
                        ),
                        secondaryBackground: _buildSwipeBackground(
                          alignment: Alignment.centerRight,
                          color: Theme.of(context).colorScheme.error,
                          icon: Icons.delete,
                          label: 'Delete',
                        ),
                        confirmDismiss: (direction) async {
                          if (direction == DismissDirection.startToEnd) {
                            // Edit
                            _showEditPersonDialog(person);
                            return false;
                          } else {
                            // Delete
                            _showDeleteDialog(person);
                            return false;
                          }
                        },
                        child: _buildPersonCard(person, isCurrentUser, index),
                      );
                    },
                  ),
                ),
              ),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'add_person_fab',
        onPressed: () => _showAddPersonDialog(),
        icon: const Icon(Icons.person_add),
        label: const Text('Add Person'),
      ),
    );
  }

  Widget _buildPersonCard(person, bool isCurrentUser, int index) {
    return GestureDetector(
      onLongPress: () => _showQuickEditNameDialog(person, isCurrentUser),
      child: Card(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        child: ListTile(
          leading: CircleAvatar(
            backgroundColor: isCurrentUser
                ? Theme.of(context).colorScheme.primary
                : Theme.of(context).colorScheme.primaryContainer,
            child: Text(
              person.name.substring(0, 1).toUpperCase(),
              style: TextStyle(
                color: isCurrentUser
                    ? Colors.white
                    : Theme.of(context).colorScheme.primary,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          title: Row(
            children: [
              Expanded(
                child: Text(
                  person.name,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (isCurrentUser) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: Theme.of(
                      context,
                    ).colorScheme.primary.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    'You',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                ),
              ],
            ],
          ),
          subtitle: person.email != null || person.phoneNumber != null
              ? Text(
                  person.email ?? person.phoneNumber ?? '',
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.outline,
                  ),
                )
              : const Text(
                  'Long-press to edit name',
                  style: TextStyle(fontSize: 11, fontStyle: FontStyle.italic),
                ),
        ),
      ),
    ).animate().fadeIn(delay: (index * 50).ms, duration: 300.ms);
  }

  void _showQuickEditNameDialog(person, bool isCurrentUser) {
    final nameController = TextEditingController(text: person.name);

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(isCurrentUser ? 'Edit Your Name' : 'Edit Name'),
        content: TextField(
          controller: nameController,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(
            labelText: 'Name',
            prefixIcon: Icon(Icons.person_outline),
            border: OutlineInputBorder(),
          ),
          onSubmitted: (_) async {
            final newName = nameController.text.trim();
            if (newName.isNotEmpty && newName.length >= 2) {
              final userProvider = context.read<UserProvider>();
              await userProvider.updateUser(person.copyWith(name: newName));
              if (dialogContext.mounted) {
                Navigator.pop(dialogContext);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Name updated to "$newName"')),
                );
              }
            }
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              final newName = nameController.text.trim();
              if (newName.isEmpty || newName.length < 2) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Name must be at least 2 characters'),
                  ),
                );
                return;
              }
              final userProvider = context.read<UserProvider>();
              await userProvider.updateUser(person.copyWith(name: newName));
              if (dialogContext.mounted) {
                Navigator.pop(dialogContext);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Name updated to "$newName"')),
                );
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  Widget _buildSwipeBackground({
    required Alignment alignment,
    required Color color,
    required IconData icon,
    required String label,
  }) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      alignment: alignment,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color),
          const SizedBox(width: 8),
          Text(
            label,
            style: TextStyle(color: color, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  void _showSearchDialog() {
    showDialog(
      context: context,
      builder: (context) {
        String query = _searchQuery;
        return AlertDialog(
          title: const Text('Search People'),
          content: TextField(
            autofocus: true,
            decoration: const InputDecoration(
              hintText: 'Enter name...',
              prefixIcon: Icon(Icons.search),
            ),
            onChanged: (value) => query = value,
            onSubmitted: (value) {
              setState(() => _searchQuery = value);
              Navigator.pop(context);
            },
          ),
          actions: [
            TextButton(
              onPressed: () {
                setState(() => _searchQuery = '');
                Navigator.pop(context);
              },
              child: const Text('Clear'),
            ),
            TextButton(
              onPressed: () {
                setState(() => _searchQuery = query);
                Navigator.pop(context);
              },
              child: const Text('Search'),
            ),
          ],
        );
      },
    );
  }

  void _showAddPersonDialog() {
    final nameController = TextEditingController();
    final emailController = TextEditingController();
    final phoneController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Add Person'),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CustomTextField(
                    label: 'Name',
                    hint: 'Enter name',
                    controller: nameController,
                    validator: (value) => Validators.validateName(value),
                    prefixIcon: const Icon(Icons.person),
                    textCapitalization: TextCapitalization.words,
                  ),
                  const SizedBox(height: 16),
                  CustomTextField(
                    label: 'Email (Optional)',
                    hint: 'Enter email',
                    controller: emailController,
                    validator: Validators.validateEmail,
                    keyboardType: TextInputType.emailAddress,
                    prefixIcon: const Icon(Icons.email),
                  ),
                  const SizedBox(height: 16),
                  CustomTextField(
                    label: 'Phone (Optional)',
                    hint: 'Enter phone',
                    controller: phoneController,
                    validator: Validators.validatePhoneNumber,
                    keyboardType: TextInputType.phone,
                    prefixIcon: const Icon(Icons.phone),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                if (formKey.currentState!.validate()) {
                  final userProvider = context.read<UserProvider>();
                  await userProvider.createUser(
                    name: nameController.text.trim(),
                    email: emailController.text.trim().isEmpty
                        ? null
                        : emailController.text.trim(),
                    phoneNumber: phoneController.text.trim().isEmpty
                        ? null
                        : phoneController.text.trim(),
                  );
                  if (dialogContext.mounted) {
                    Navigator.pop(dialogContext);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Person added successfully'),
                      ),
                    );
                  }
                }
              },
              child: const Text('Add'),
            ),
          ],
        );
      },
    );
  }

  void _showEditPersonDialog(person) {
    final nameController = TextEditingController(text: person.name);
    final emailController = TextEditingController(text: person.email ?? '');
    final phoneController = TextEditingController(
      text: person.phoneNumber ?? '',
    );
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Edit Person'),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CustomTextField(
                    label: 'Name',
                    hint: 'Enter name',
                    controller: nameController,
                    validator: (value) => Validators.validateName(value),
                    prefixIcon: const Icon(Icons.person),
                    textCapitalization: TextCapitalization.words,
                  ),
                  const SizedBox(height: 16),
                  CustomTextField(
                    label: 'Email (Optional)',
                    hint: 'Enter email',
                    controller: emailController,
                    validator: Validators.validateEmail,
                    keyboardType: TextInputType.emailAddress,
                    prefixIcon: const Icon(Icons.email),
                  ),
                  const SizedBox(height: 16),
                  CustomTextField(
                    label: 'Phone (Optional)',
                    hint: 'Enter phone',
                    controller: phoneController,
                    validator: Validators.validatePhoneNumber,
                    keyboardType: TextInputType.phone,
                    prefixIcon: const Icon(Icons.phone),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                if (formKey.currentState!.validate()) {
                  final userProvider = context.read<UserProvider>();
                  await userProvider.updateUser(
                    person.copyWith(
                      name: nameController.text.trim(),
                      email: emailController.text.trim().isEmpty
                          ? null
                          : emailController.text.trim(),
                      phoneNumber: phoneController.text.trim().isEmpty
                          ? null
                          : phoneController.text.trim(),
                    ),
                  );
                  if (dialogContext.mounted) {
                    Navigator.pop(dialogContext);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Person updated successfully'),
                      ),
                    );
                  }
                }
              },
              child: const Text('Update'),
            ),
          ],
        );
      },
    );
  }

  void _showDeleteDialog(person) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Person'),
        content: Text(
          'Are you sure you want to delete ${person.name}? This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              final userProvider = context.read<UserProvider>();
              await userProvider.deleteUser(person.id);
              if (dialogContext.mounted) {
                Navigator.pop(dialogContext);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('${person.name} deleted')),
                );
              }
            },
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
}
