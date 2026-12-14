import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../services/auth_service.dart';

class AdminSettingsScreen extends StatefulWidget {
  const AdminSettingsScreen({Key? key}) : super(key: key);

  @override
  State<AdminSettingsScreen> createState() => _AdminSettingsScreenState();
}

class _AdminSettingsScreenState extends State<AdminSettingsScreen> {
  static const Color _blueSonelgaz = Color(0xFF003DA5);
  static const Color _orangeSonelgaz = Color(0xFFFF8C00);
  static const Color _lightGrayBg = Color(0xFFF5F5F5);

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final AuthService _authService = AuthService();

  
  bool _isEditProfileMode = false;
  bool _isEditPasswordMode = false;
  bool _isLoading = false;
  bool _isFetching = true;

  
  late TextEditingController _nameController;
  late TextEditingController _emailController;

  
  late TextEditingController _currentPasswordController;
  late TextEditingController _newPasswordController;
  late TextEditingController _confirmPasswordController;

  
  String _adminName = '';
  String _adminEmail = '';

  
  bool _obscureCurrent = true;
  bool _obscureNew = true;
  bool _obscureConfirm = true;

  
  String? _nameError;
  String? _passwordError;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
    _emailController = TextEditingController();
    _currentPasswordController = TextEditingController();
    _newPasswordController = TextEditingController();
    _confirmPasswordController = TextEditingController();
    _loadAdminData();
  }

  Future<void> _loadAdminData() async {
    setState(() => _isFetching = true);

    try {
      final userId = _auth.currentUser?.uid;

      if (userId == null) {
        setState(() => _isFetching = false);
        return;
      }

      final doc = await _firestore.collection('users').doc(userId).get();

      if (!doc.exists) {
        setState(() => _isFetching = false);
        return;
      }

      final data = doc.data()!;

      setState(() {
        _adminName = data['name'] ?? data['fullName'] ?? '';
        _adminEmail = _auth.currentUser?.email ?? '';

        _nameController.text = _adminName;
        _emailController.text = _adminEmail;

        _isFetching = false;
      });
    } catch (e) {
      print('Erreur chargement profil admin: $e');
      if (mounted) setState(() => _isFetching = false);
    }
  }

  
  void _validateName(String value) {
    setState(() {
      if (value.trim().isEmpty) {
        _nameError = 'err_name_empty'.tr();
      } else if (value.trim().length < 3) {
        _nameError = 'err_name_min'.tr();
      } else if (value.trim().length > 50) {
        _nameError = 'err_name_max'.tr();
      } else {
        _nameError = null;
      }
    });
  }

  void _validatePassword(String value) {
    setState(() {
      if (value.trim().isEmpty) {
        _passwordError = 'err_password_empty'.tr();
      } else if (value.trim().length < 6) {
        _passwordError = 'err_password_min'.tr();
      } else if (_newPasswordController.text != _confirmPasswordController.text) {
        _passwordError = 'err_passwords_mismatch'.tr();
      } else {
        _passwordError = null;
      }
    });
  }

  bool _isProfileFormValid() {
    return _nameError == null &&
        _nameController.text.trim().isNotEmpty;
  }

  bool _isPasswordFormValid() {
    return _newPasswordController.text.trim().isNotEmpty &&
        _confirmPasswordController.text.trim().isNotEmpty &&
        _newPasswordController.text == _confirmPasswordController.text &&
        _newPasswordController.text.trim().length >= 6;
  }

  
  bool _isGoogleUser() {
    final user = _auth.currentUser;
    if (user == null) return false;

    return user.providerData.any((provider) => provider.providerId == 'google.com');
  }

  
 Future<void> _updateAdminProfile() async {
  _validateName(_nameController.text);

  if (!_isProfileFormValid()) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('form_fix_errors'.tr()),
        backgroundColor: _orangeSonelgaz,
      ),
    );
    return;
  }

  setState(() => _isLoading = true);

  try {
    final userId = _auth.currentUser?.uid;
    if (userId == null) throw Exception('user_not_found'.tr());

    
    await _firestore.collection('users').doc(userId).update({
      'name': _nameController.text.trim(),
      'updatedAt': Timestamp.now(),
    });

    setState(() {
      _adminName = _nameController.text.trim();
      _isEditProfileMode = false;
      _nameError = null;
    });

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('profile_updated'.tr()),
          backgroundColor: Colors.green,
        ),
      );
      Navigator.pop(context, true);
    }
  } catch (e) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('error_with_msg'.tr(namedArgs: {'msg': '$e'})),
          backgroundColor: _orangeSonelgaz,
        ),
      );
    }
  } finally {
    if (mounted) setState(() => _isLoading = false);
  }
}  
  Future<void> _updatePassword() async {
    if (_currentPasswordController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('enter_current_password'.tr()),
          backgroundColor: _orangeSonelgaz,
        ),
      );
      return;
    }

    _validatePassword(_newPasswordController.text);

    if (!_isPasswordFormValid()) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('form_fix_errors'.tr()),
          backgroundColor: _orangeSonelgaz,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final user = _auth.currentUser;
      final email = user?.email;

      if (email == null) {
        throw Exception('email_not_found'.tr());
      }

      final credential = EmailAuthProvider.credential(
        email: email,
        password: _currentPasswordController.text.trim(),
      );

      await user?.reauthenticateWithCredential(credential);
      await user?.updatePassword(_newPasswordController.text.trim());

      setState(() {
        _currentPasswordController.clear();
        _newPasswordController.clear();
        _confirmPasswordController.clear();
        _isEditPasswordMode = false;
        _passwordError = null;
        _obscureCurrent = true;
        _obscureNew = true;
        _obscureConfirm = true;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('password_changed'.tr()),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('error_with_msg'.tr(namedArgs: {'msg': '$e'})),
            backgroundColor: _orangeSonelgaz,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  
  void _showLanguageSelection(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'language'.tr(),
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const Divider(),
              _buildLanguageOption("fr"),
              _buildLanguageOption("en"),
              _buildLanguageOption("ar"),
            ],
          ),
        );
      },
    );
  }

  Widget _buildLanguageOption(String langCode) {
    return GestureDetector(
      onTap: () async {
        final locale = context.supportedLocales.firstWhere(
          (l) => l.languageCode == langCode,
        );
        await context.setLocale(locale);
        if (mounted) setState(() {});
        Navigator.pop(context);
      },
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(
          color: context.locale.languageCode == langCode
              ? const Color(0xFFECFDF3)
              : const Color(0xFFF3F5F7),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: Colors.grey[300]!,
            width: 1,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'lang_$langCode'.tr(),
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w500,
                color: context.locale.languageCode == langCode
                    ? Colors.black
                    : Colors.black54,
              ),
            ),
            if (context.locale.languageCode == langCode)
              const Icon(Icons.check, color: Color(0xFF00D47E)),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _currentPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: _blueSonelgaz,
        foregroundColor: Colors.white,
        elevation: 0,
        title: Text('settings'.tr()),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            setState(() {
              _isEditProfileMode = false;
              _isEditPasswordMode = false;
              _nameError = null;
              _passwordError = null;
              _nameController.text = _adminName;
              _currentPasswordController.clear();
              _newPasswordController.clear();
              _confirmPasswordController.clear();
            });
            Navigator.pop(context);
          },
        ),
      ),
      body: _isFetching
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (!_isEditProfileMode && !_isEditPasswordMode)
                    _buildSettingsView()
                  else if (_isEditProfileMode)
                    _buildEditProfileForm()
                  else if (_isEditPasswordMode)
                    _buildEditPasswordForm(),
                ],
              ),
            ),
    );
  }

  
  Widget _buildSettingsView() {
    return Column(
      children: [
        
        const SizedBox(height: 20),
        _buildSettingsCard([
          ListTile(
            leading: const Icon(Icons.person, color: _blueSonelgaz),
            title: Text(
              'edit_profile'.tr(),
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
            trailing: const Icon(Icons.chevron_right, color: Colors.grey),
            onTap: () => setState(() => _isEditProfileMode = true),
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.lock, color: _blueSonelgaz),
            title: Text(
              'change_password'.tr(),
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: _isGoogleUser() ? Colors.grey : Colors.black87,
              ),
            ),
            trailing: const Icon(Icons.chevron_right, color: Colors.grey),
            onTap: _isGoogleUser()
                ? () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('google_no_password_change'.tr()),
                        backgroundColor: _orangeSonelgaz,
                      ),
                    );
                  }
                : () => setState(() => _isEditPasswordMode = true),
            enabled: !_isGoogleUser(),
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.language, color: _blueSonelgaz),
            title: Text(
              'language'.tr(),
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
            trailing: Text(
              'lang_${context.locale.languageCode}'.tr(),
              style: TextStyle(
                fontSize: 13,
                color: Colors.grey[600],
                fontWeight: FontWeight.w500,
              ),
            ),
            onTap: () => _showLanguageSelection(context),
          ),
        ]),
      ],
    );
  }

  
  Widget _buildEditProfileForm() {
    return _buildSettingsCard([
      Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'edit_profile'.tr(),
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: _blueSonelgaz,
              ),
            ),
            const SizedBox(height: 20),
            _buildFieldLabel('full_name'.tr()),
            const SizedBox(height: 8),
            _buildTextFieldWithValidation(
              controller: _nameController,
              hint: 'full_name_hint'.tr(),
              icon: Icons.person_outline,
              onChanged: _validateName,
              error: _nameError,
            ),
            const SizedBox(height: 16),
            _buildFieldLabel('field_email'.tr()),
            const SizedBox(height: 8),
            _buildTextField(
              controller: _emailController,
              icon: Icons.email_outlined,
              enabled: false,
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: _isLoading
                        ? null
                        : () {
                            setState(() {
                              _isEditProfileMode = false;
                              _nameError = null;
                              _nameController.text = _adminName;
                            });
                          },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.grey.shade300,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text(
                      'cancel'.tr(),
                      style: TextStyle(
                        color: Colors.black87,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [_blueSonelgaz, _orangeSonelgaz],
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: ElevatedButton(
                      onPressed: (_isLoading || !_isProfileFormValid())
                          ? null
                          : _updateAdminProfile,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.transparent,
                        shadowColor: Colors.transparent,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: _isLoading
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor:
                                    AlwaysStoppedAnimation<Color>(Colors.white),
                              ),
                            )
                          : Text(
                              'save'.tr(),
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ]);
  }

  
  Widget _buildEditPasswordForm() {
    return _buildSettingsCard([
      Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'change_password'.tr(),
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: _blueSonelgaz,
              ),
            ),
            const SizedBox(height: 20),
            _buildFieldLabel('current_password'.tr()),
            const SizedBox(height: 8),
            TextField(
              controller: _currentPasswordController,
              obscureText: _obscureCurrent,
              decoration: InputDecoration(
                hintText: 'current_password_hint'.tr(),
                prefixIcon: const Icon(Icons.lock_outline, color: _blueSonelgaz),
                suffixIcon: IconButton(
                  icon: Icon(
                    _obscureCurrent ? Icons.visibility_off : Icons.visibility,
                    color: _blueSonelgaz,
                  ),
                  onPressed: () {
                    setState(() => _obscureCurrent = !_obscureCurrent);
                  },
                ),
                filled: true,
                fillColor: _lightGrayBg,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: Colors.grey.shade300, width: 1.5),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: _blueSonelgaz, width: 2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            _buildFieldLabel('new_password'.tr()),
            const SizedBox(height: 8),
            TextField(
              controller: _newPasswordController,
              obscureText: _obscureNew,
              onChanged: (value) {
                _validatePassword(value);
              },
              decoration: InputDecoration(
                hintText: 'new_password_hint'.tr(),
                prefixIcon: const Icon(Icons.lock_outline, color: _blueSonelgaz),
                suffixIcon: IconButton(
                  icon: Icon(
                    _obscureNew ? Icons.visibility_off : Icons.visibility,
                    color: _blueSonelgaz,
                  ),
                  onPressed: () {
                    setState(() => _obscureNew = !_obscureNew);
                  },
                ),
                filled: true,
                fillColor: _lightGrayBg,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: Colors.grey.shade300, width: 1.5),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: _blueSonelgaz, width: 2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            _buildFieldLabel('confirm_password'.tr()),
            const SizedBox(height: 8),
            TextField(
              controller: _confirmPasswordController,
              obscureText: _obscureConfirm,
              onChanged: (value) {
                _validatePassword(value);
              },
              decoration: InputDecoration(
                hintText: 'confirm_password_hint'.tr(),
                prefixIcon: const Icon(Icons.lock_outline, color: _blueSonelgaz),
                suffixIcon: IconButton(
                  icon: Icon(
                    _obscureConfirm ? Icons.visibility_off : Icons.visibility,
                    color: _blueSonelgaz,
                  ),
                  onPressed: () {
                    setState(() => _obscureConfirm = !_obscureConfirm);
                  },
                ),
                filled: true,
                fillColor: _lightGrayBg,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: Colors.grey.shade300, width: 1.5),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: _blueSonelgaz, width: 2),
                ),
              ),
            ),
            if (_passwordError != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  _passwordError!,
                  style: const TextStyle(
                    color: Colors.red,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: _isLoading
                        ? null
                        : () {
                            setState(() {
                              _isEditPasswordMode = false;
                              _passwordError = null;
                              _currentPasswordController.clear();
                              _newPasswordController.clear();
                              _confirmPasswordController.clear();
                              _obscureCurrent = true;
                              _obscureNew = true;
                              _obscureConfirm = true;
                            });
                          },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.grey.shade300,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text(
                      'cancel'.tr(),
                      style: TextStyle(
                        color: Colors.black87,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [_blueSonelgaz, _orangeSonelgaz],
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: ElevatedButton(
                      onPressed: (_isLoading || !_isPasswordFormValid())
                          ? null
                          : _updatePassword,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.transparent,
                        shadowColor: Colors.transparent,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: _isLoading
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor:
                                    AlwaysStoppedAnimation<Color>(Colors.white),
                              ),
                            )
                          : Text(
                              'change'.tr(),
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ]);
  }

  
  Widget _buildSettingsCard(List<Widget> children) {
    return Card(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(15),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: children,
      ),
    );
  }

  Widget _buildFieldLabel(String text) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: _blueSonelgaz,
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    String? hint,
    required IconData icon,
    bool enabled = true,
    TextInputType? keyboardType,
  }) {
    return TextFormField(
      controller: controller,
      enabled: enabled,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        hintText: hint,
        prefixIcon: Icon(icon, color: _blueSonelgaz),
        filled: true,
        fillColor: enabled ? _lightGrayBg : Colors.grey.shade200,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade300, width: 1.5),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: _blueSonelgaz, width: 2),
        ),
      ),
    );
  }

  Widget _buildTextFieldWithValidation({
    required TextEditingController controller,
    String? hint,
    required IconData icon,
    bool enabled = true,
    TextInputType? keyboardType,
    required Function(String) onChanged,
    String? error,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextFormField(
          controller: controller,
          enabled: enabled,
          keyboardType: keyboardType,
          onChanged: onChanged,
          decoration: InputDecoration(
            hintText: hint,
            prefixIcon: Icon(icon, color: _blueSonelgaz),
            suffixIcon: error == null && controller.text.isNotEmpty
                ? const Icon(Icons.check_circle, color: Colors.green)
                : error != null
                    ? const Icon(Icons.error_outline, color: Colors.red)
                    : null,
            filled: true,
            fillColor: enabled ? _lightGrayBg : Colors.grey.shade200,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: error != null ? Colors.red : Colors.grey.shade300,
                width: error != null ? 2 : 1.5,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: error != null ? Colors.red : _blueSonelgaz,
                width: 2,
              ),
            ),
          ),
        ),
        if (error != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              error,
              style: const TextStyle(
                color: Colors.red,
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
      ],
    );
  }
}