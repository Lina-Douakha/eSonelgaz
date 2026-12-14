import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import '../../models/app_user.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:uuid/uuid.dart';

class AddUserScreen extends StatefulWidget {
  const AddUserScreen({Key? key}) : super(key: key);

  @override
  State<AddUserScreen> createState() => _AddUserScreenState();
}

class _AddUserScreenState extends State<AddUserScreen> {
  static const Color _blueSonelgaz = Color(0xFF003DA5);
  static const Color _lightBlueBg = Color(0xFFF0F4FF);

  final _formKey = GlobalKey<FormState>();

  late TextEditingController _nameController;
  late TextEditingController _emailController;
  late TextEditingController _phoneController;
  late TextEditingController _addressController;
  late TextEditingController _signupMethodController;
  late TextEditingController _profilePictureController;

  String _selectedRole = 'client';
  bool _isBlocked = false;
  bool _isVerified = false;
  bool _emailVerified = false;
  bool _isSaving = false;

  static const List<String> _roles = ['client', 'admin'];

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
    _emailController = TextEditingController();
    _phoneController = TextEditingController();
    _addressController = TextEditingController();
    _signupMethodController = TextEditingController();
    _profilePictureController = TextEditingController();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _signupMethodController.dispose();
    _profilePictureController.dispose();
    super.dispose();
  }

  Future<void> _saveUser() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() => _isSaving = true);

    try {
      final userId = const Uuid().v4();
      final now = DateTime.now();

      final newUser = AppUser(
        userId: userId,
        name: _nameController.text.trim(),
        email: _emailController.text.trim(),
        phone: _phoneController.text.trim(),
        address: _addressController.text.trim(),
        role: _selectedRole,
        signupMethod: _signupMethodController.text.trim(),
        profilePicture: _profilePictureController.text.trim(),
        isBlocked: _isBlocked,
        isVerified: _isVerified,
        emailVerified: _emailVerified,
        isDeleted: false,
        createdAt: now,
        updatedAt: now,
        lastLogin: null,
        verifiedAt: _isVerified ? now : null,
      );



      final emailExists = await _emailAlreadyExists(_emailController.text.trim());
      if (emailExists) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('email_already_exists'.tr()),
            backgroundColor: Colors.red,
          ),
        );
        setState(() => _isSaving = false);
        return;
      }


      await FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .set({
        'userId': newUser.userId,
        'name': newUser.name,
        'email': newUser.email,
        'phone': newUser.phone,
        'address': newUser.address,
        'role': newUser.role,
        'signupMethod': newUser.signupMethod,
        'profilePicture': newUser.profilePicture,
        'isBlocked': newUser.isBlocked,
        'isVerified': newUser.isVerified,
        'emailVerified': newUser.emailVerified,
        'isDeleted': newUser.isDeleted,
        'createdAt': Timestamp.fromDate(newUser.createdAt ?? now),
        'updatedAt': Timestamp.fromDate(newUser.updatedAt ?? now),
        'lastLogin': null,
        'verifiedAt': newUser.verifiedAt != null ? Timestamp.fromDate(newUser.verifiedAt!) : null,
      });

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('user_created_success'.tr()),
          backgroundColor: Colors.green,
        ),
      );

      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('user_creation_error'.tr()),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  Future<bool> _emailAlreadyExists(String email) async {
    final snapshot = await FirebaseFirestore.instance
        .collection('users')
        .where('email', isEqualTo: email)
        .limit(1)
        .get();
    return snapshot.docs.isNotEmpty;
  }

  String _getRoleEmoji(String role) {
    switch (role) {
      case 'admin':
        return '🛠️';
      case 'client':
        return '👤';
      default:
        return '❓';
    }
  }

  Color _getRoleColor(String role) {
    switch (role) {
      case 'admin':
        return const Color(0xFF946990);
      case 'client':
        return Colors.green;
      default:
        return Colors.grey;
    }
  }

  String _roleLabel(String role) {
    switch (role) {
      case 'client':
        return 'role_client'.tr();
      case 'admin':
        return 'role_admin'.tr();
      default:
        return role;
    }
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    TextInputType keyboardType = TextInputType.text,
    String? Function(String?)? validator,
    int maxLines = 1,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: controller,
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: Colors.grey.shade300),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: Colors.grey.shade300, width: 1.5),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: _blueSonelgaz, width: 2),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Colors.red, width: 1.5),
          ),
          focusedErrorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Colors.red, width: 2),
          ),
        ),
        keyboardType: keyboardType,
        maxLines: maxLines,
        validator: validator,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: _blueSonelgaz,
        foregroundColor: Colors.white,
        elevation: 0,
        title: Text('add_user_title'.tr()),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          tooltip: 'back'.tr(),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.center,
            colors: [_lightBlueBg, Colors.white],
          ),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 8),
                _buildTextField(
                  controller: _nameController,
                  label: 'name_label'.tr(),
                  hint: 'name_hint'.tr(),
                  validator: (value) {
                    if (value?.trim().isEmpty ?? true) {
                      return 'name_required'.tr();
                    }
                    return null;
                  },
                ),
                _buildTextField(
                  controller: _emailController,
                  label: 'email_label'.tr(),
                  hint: 'email_hint'.tr(),
                  keyboardType: TextInputType.emailAddress,
                  validator: (value) {
                    if (value?.trim().isEmpty ?? true) {
                      return 'email_required'.tr();
                    }
                    if (!value!.contains('@')) {
                      return 'email_invalid'.tr();
                    }
                    return null;
                  },
                ),
                _buildTextField(
                  controller: _phoneController,
                  label: 'phone_label'.tr(),
                  hint: 'phone_hint'.tr(),
                  keyboardType: TextInputType.phone,
                  validator: (value) {
                    if (value?.trim().isEmpty ?? true) {
                      return 'phone_required'.tr();
                    }
                    
                    final phoneNumber = value!.trim().replaceAll(RegExp(r'\D'), '');
                    
                    if (phoneNumber.length != 10) {
                      return 'phone_must_be_10_digits'.tr();
                    }
                    
                    if (!phoneNumber.startsWith('05') && 
                        !phoneNumber.startsWith('06') && 
                        !phoneNumber.startsWith('07')) {
                      return 'phone_must_start_with_05_06_07'.tr();
                    }
                    
                    return null;
                  },
                ),
             
                
                
                const SizedBox(height: 20),
                Text(
                  'role_label'.tr(),
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _roles.map((role) {
                    final isSelected = _selectedRole == role;
                    final color = _getRoleColor(role);
                    return ChoiceChip(
                      label: Text(
                        '${_getRoleEmoji(role)} ${_roleLabel(role)}',
                      ),
                      selected: isSelected,
                      onSelected: (_) => setState(() => _selectedRole = role),
                      selectedColor: color,
                      backgroundColor: Colors.white,
                      labelStyle: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: isSelected ? Colors.white : Colors.grey.shade700,
                      ),
                      side: BorderSide(
                        color: isSelected ? color : Colors.grey.shade300,
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 24),
                Text(
                  'user_status'.tr(),
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey.shade300),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    children: [
                      CheckboxListTile(
                        title: Text('email_verified_label'.tr()),
                        value: _emailVerified,
                        onChanged: (value) {
                          setState(() => _emailVerified = value ?? false);
                        },
                        activeColor: _blueSonelgaz,
                      ),
                      Divider(
                        height: 1,
                        color: Colors.grey.shade300,
                      ),
                      CheckboxListTile(
                        title: Text('account_verified_label'.tr()),
                        value: _isVerified,
                        onChanged: (value) {
                          setState(() => _isVerified = value ?? false);
                        },
                        activeColor: _blueSonelgaz,
                      ),
                      Divider(
                        height: 1,
                        color: Colors.grey.shade300,
                      ),
                      CheckboxListTile(
                        title: Text('block_user'.tr()),
                        value: _isBlocked,
                        onChanged: (value) {
                          setState(() => _isBlocked = value ?? false);
                        },
                        activeColor: Colors.red,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 32),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _isSaving ? null : _saveUser,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _blueSonelgaz,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: _isSaving
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor:
                                  AlwaysStoppedAnimation(Colors.white),
                            ),
                          )
                        : Text('save'.tr()),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: _isSaving ? null : () => Navigator.pop(context),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: _blueSonelgaz,
                      side: const BorderSide(color: _blueSonelgaz),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text('cancel'.tr()),
                  ),
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}