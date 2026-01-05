import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../shared/models/user.dart';
import '../providers/admin_provider.dart';

class EditUserDialog extends ConsumerStatefulWidget {
  final User user;

  const EditUserDialog({super.key, required this.user});

  @override
  ConsumerState<EditUserDialog> createState() => _EditUserDialogState();
}

class _EditUserDialogState extends ConsumerState<EditUserDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _emailController;
  late final TextEditingController _nameController;

  late UserRole _selectedRole;
  late String? _selectedManagerId;
  late bool _isActive;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _emailController = TextEditingController(text: widget.user.email);
    _nameController = TextEditingController(text: widget.user.name);
    _selectedRole = widget.user.role;
    _selectedManagerId = widget.user.managerId;
    _isActive = widget.user.isActive;
  }

  @override
  void dispose() {
    _emailController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final adminState = ref.watch(adminProvider);

    return AlertDialog(
      title: const Text('Edit User'),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _emailController,
                decoration: const InputDecoration(
                  labelText: 'Email',
                  hintText: 'user@example.com',
                ),
                keyboardType: TextInputType.emailAddress,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter an email';
                  }
                  if (!value.contains('@')) {
                    return 'Please enter a valid email';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Full Name',
                  hintText: 'John Doe',
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter a name';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<UserRole>(
                value: _selectedRole,
                decoration: const InputDecoration(
                  labelText: 'Role',
                ),
                items: UserRole.values.map((role) {
                  return DropdownMenuItem<UserRole>(
                    value: role,
                    child: Text(role.displayName),
                  );
                }).toList(),
                onChanged: (value) {
                  if (value != null) {
                    setState(() {
                      _selectedRole = value;
                      // Reset manager selection if role changes and it's no longer valid
                      if (_selectedManagerId != null &&
                          !_isValidManagerForRole(_selectedManagerId!, _selectedRole, adminState.users)) {
                        _selectedManagerId = null;
                      }
                    });
                  }
                },
                validator: (value) {
                  if (value == null) {
                    return 'Please select a role';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              if (_selectedRole == UserRole.employee || _selectedRole == UserRole.manager)
                _buildManagerDropdown(),
              const SizedBox(height: 16),
              SwitchListTile(
                title: const Text('Active'),
                value: _isActive,
                onChanged: (value) {
                  setState(() {
                    _isActive = value;
                  });
                },
              ),
              if (adminState.error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 16),
                  child: Text(
                    adminState.error!,
                    style: const TextStyle(color: Colors.red),
                  ),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isLoading ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _isLoading ? null : _updateUser,
          child: _isLoading
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Update'),
        ),
      ],
    );
  }

  Widget _buildManagerDropdown() {
    final adminState = ref.watch(adminProvider);
    final availableManagers = _getAvailableManagers(adminState.users);

    return DropdownButtonFormField<String?>(
      value: _selectedManagerId,
      decoration: InputDecoration(
        labelText: _selectedRole == UserRole.employee
            ? 'Reporting Manager *'
            : 'Reporting Senior Manager *',
      ),
      items: [
        const DropdownMenuItem<String?>(
          value: null,
          child: Text('Select Manager'),
        ),
        ...availableManagers.map((manager) {
          return DropdownMenuItem<String?>(
            value: manager.id,
            child: Text('${manager.name} (${manager.role.displayName})'),
          );
        }),
      ],
      onChanged: (value) {
        setState(() {
          _selectedManagerId = value;
        });
      },
      validator: (value) {
        if ((_selectedRole == UserRole.employee || _selectedRole == UserRole.manager) &&
            value == null) {
          return _selectedRole == UserRole.employee
              ? 'Please select a reporting manager'
              : 'Please select a reporting senior manager';
        }
        return null;
      },
    );
  }

  List<User> _getAvailableManagers(List<User> allUsers) {
    if (_selectedRole == UserRole.employee) {
      // Employees can report to managers or senior managers
      return allUsers.where((user) =>
        (user.role == UserRole.manager || user.role == UserRole.seniorManager) &&
        user.isActive &&
        user.id != widget.user.id // Can't report to themselves
      ).toList();
    } else if (_selectedRole == UserRole.manager) {
      // Managers can only report to senior managers
      return allUsers.where((user) =>
        user.role == UserRole.seniorManager &&
        user.isActive &&
        user.id != widget.user.id // Can't report to themselves
      ).toList();
    }
    return [];
  }

  bool _isValidManagerForRole(String managerId, UserRole role, List<User> allUsers) {
    final manager = allUsers.firstWhere((user) => user.id == managerId);
    if (role == UserRole.employee) {
      return manager.role == UserRole.manager || manager.role == UserRole.seniorManager;
    } else if (role == UserRole.manager) {
      return manager.role == UserRole.seniorManager;
    }
    return false;
  }

  Future<void> _updateUser() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final updatedUser = widget.user.copyWith(
        email: _emailController.text.trim(),
        name: _nameController.text.trim(),
        role: _selectedRole,
        managerId: _selectedManagerId,
        isActive: _isActive,
      );

      await ref.read(adminProvider.notifier).updateUser(updatedUser);

      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('User updated successfully')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to update user: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }
}