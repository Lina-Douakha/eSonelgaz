import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:easy_localization/easy_localization.dart';

/// Page d'administration permettant de gérer le document
/// `config/email_smtp` (paramètres SMTP utilisés par AuthService pour
/// l'envoi des emails OTP).
///
/// Peut être étendue plus tard pour gérer d'autres documents de la
/// collection `config` (ex: config/app_settings) en ajoutant des
/// onglets ou des sections supplémentaires.
class ConfigAdminPage extends StatefulWidget {
  const ConfigAdminPage({super.key});

  @override
  State<ConfigAdminPage> createState() => _ConfigAdminPageState();
}

class _ConfigAdminPageState extends State<ConfigAdminPage> {
  static const Color _blueSonelgaz = Color(0xFF003DA5);
  static const Color _orangeSonelgaz = Color(0xFFFF8C00);
  static const Color _lightBlueBg = Color(0xFFF0F4FF);

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final _formKey = GlobalKey<FormState>();

  final TextEditingController _appNameController = TextEditingController();
  final TextEditingController _smtpEmailController = TextEditingController();
  final TextEditingController _smtpPasswordController =
      TextEditingController();

  bool _isLoading = true;
  bool _isSaving = false;
  bool _obscurePassword = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadConfig();
  }

  @override
  void dispose() {
    _appNameController.dispose();
    _smtpEmailController.dispose();
    _smtpPasswordController.dispose();
    super.dispose();
  }

  Future<void> _loadConfig() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final doc =
          await _firestore.collection('config').doc('email_smtp').get();

      if (doc.exists) {
        final data = doc.data()!;
        _appNameController.text = data['appName'] as String? ?? '';
        _smtpEmailController.text = data['smtpEmail'] as String? ?? '';
        _smtpPasswordController.text =
            data['smtpAppPassword'] as String? ?? '';
      }
    } on FirebaseException catch (e) {
      _errorMessage = 'config_load_error'.tr(args: [e.message ?? e.code]);
    } catch (e) {
      _errorMessage = 'config_load_error'.tr(args: [e.toString()]);
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _saveConfig() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    try {
      await _firestore.collection('config').doc('email_smtp').set({
        'appName': _appNameController.text.trim(),
        'smtpEmail': _smtpEmailController.text.trim().toLowerCase(),
        'smtpAppPassword': _smtpPasswordController.text.trim(),
        'updatedAt': Timestamp.now(),
      }, SetOptions(merge: true));

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('config_saved_success'.tr()),
            backgroundColor: Colors.green,
          ),
        );
      }
    } on FirebaseException catch (e) {
      setState(() {
        _errorMessage = 'config_save_error'.tr(args: [e.message ?? e.code]);
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'config_save_error'.tr(args: [e.toString()]);
      });
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  String? _requiredValidator(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'config_field_required'.tr();
    }
    return null;
  }

  String? _emailValidator(String? value) {
    final requiredError = _requiredValidator(value);
    if (requiredError != null) return requiredError;

    final emailRegex = RegExp(r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$');
    if (!emailRegex.hasMatch(value!.trim())) {
      return 'config_invalid_email'.tr();
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _lightBlueBg,
      appBar: AppBar(
        title: Text('config_page_title'.tr()),
        backgroundColor: _blueSonelgaz,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'config_refresh_tooltip'.tr(),
            onPressed: _isLoading ? null : _loadConfig,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: _blueSonelgaz))
          : SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildSectionHeader(
                        icon: Icons.mail_outline,
                        title: 'config_smtp_section_title'.tr(),
                        subtitle: 'config_smtp_section_subtitle'.tr(),
                      ),
                      const SizedBox(height: 20),
                      if (_errorMessage != null) ...[
                        _buildErrorBanner(_errorMessage!),
                        const SizedBox(height: 16),
                      ],
                      _buildTextField(
                        controller: _appNameController,
                        label: 'config_app_name_label'.tr(),
                        icon: Icons.badge_outlined,
                        validator: _requiredValidator,
                      ),
                      const SizedBox(height: 16),
                      _buildTextField(
                        controller: _smtpEmailController,
                        label: 'config_smtp_email_label'.tr(),
                        icon: Icons.alternate_email,
                        keyboardType: TextInputType.emailAddress,
                        validator: _emailValidator,
                      ),
                      const SizedBox(height: 16),
                      _buildTextField(
                        controller: _smtpPasswordController,
                        label: 'config_smtp_password_label'.tr(),
                        icon: Icons.lock_outline,
                        obscureText: _obscurePassword,
                        validator: _requiredValidator,
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscurePassword
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                          ),
                          onPressed: () {
                            setState(() => _obscurePassword = !_obscurePassword);
                          },
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'config_smtp_password_hint'.tr(),
                        style: const TextStyle(fontSize: 12, color: Colors.grey),
                      ),
                      const SizedBox(height: 28),
                      SizedBox(
                        height: 50,
                        child: ElevatedButton.icon(
                          onPressed: _isSaving ? null : _saveConfig,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _orangeSonelgaz,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          icon: _isSaving
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.save_outlined),
                          label: Text(
                            _isSaving
                                ? 'config_saving_button'.tr()
                                : 'config_save_button'.tr(),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
    );
  }

  Widget _buildSectionHeader({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: _blueSonelgaz.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: _blueSonelgaz, size: 26),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                subtitle,
                style: const TextStyle(fontSize: 13, color: Colors.grey),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildErrorBanner(String message) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.red.shade50,
        border: Border.all(color: Colors.red.shade200),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline, color: Colors.red.shade700, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: TextStyle(color: Colors.red.shade700, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    String? Function(String?)? validator,
    bool obscureText = false,
    TextInputType? keyboardType,
    Widget? suffixIcon,
  }) {
    return TextFormField(
      controller: controller,
      obscureText: obscureText,
      keyboardType: keyboardType,
      validator: validator,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: _blueSonelgaz),
        suffixIcon: suffixIcon,
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: _blueSonelgaz, width: 1.5),
        ),
      ),
    );
  }
}