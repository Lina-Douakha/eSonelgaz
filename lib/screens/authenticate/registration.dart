import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:easy_localization/easy_localization.dart';
import '../../services/auth_service.dart';
import 'verify_otp.dart';
import 'login.dart';
import 'package:lottie/lottie.dart';
import 'conditions_page.dart';

class SignUpScreen extends StatefulWidget {
  const SignUpScreen({Key? key}) : super(key: key);

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  
  bool _isLoading = false;
  bool _showPassword = false;
  bool _agreeTerms = false;
  String? _passwordError;

  
  static const Color _blueSonelgaz = Color(0xFF003DA5);
  static const Color _orangeSonelgaz = Color(0xFFFF8C00);
  static const Color _lightBlueBg = Color(0xFFF0F4FF);
  static const Color _lightGrayBg = Color(0xFFF5F5F5);

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _nameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  
  void _validatePassword(String password) {
    setState(() {
      if (password.isEmpty) {
        _passwordError = null;
        return;
      }

      List<String> errors = [];

      if (password.length < 8) {
        errors.add('crit_min_length'.tr());
      }
      if (!RegExp(r'[a-z]').hasMatch(password)) {
        errors.add('crit_lowercase'.tr());
      }
      if (!RegExp(r'[A-Z]').hasMatch(password)) {
        errors.add('crit_uppercase'.tr());
      }
      if (!RegExp(r'\d').hasMatch(password)) {
        errors.add('crit_digit'.tr());
      }

      _passwordError = errors.isNotEmpty ? errors.join(', ') : null;
    });
  }

  
  bool _isPasswordValid(String password) {
    if (password.isEmpty) return false;
    final passwordRegex = RegExp(
      r'^(?=.*[a-z])(?=.*[A-Z])(?=.*\d)[a-zA-Z\d@$!%*?&]{8,}$',
    );
    return passwordRegex.hasMatch(password);
  }

  
  bool _isEmailValid(String email) {
    final emailRegex = RegExp(
      r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
    );
    return emailRegex.hasMatch(email);
  }

  
  bool _isPhoneValid(String phone) {
    final phoneClean = phone.replaceAll(RegExp(r'[^\d]'), '');
    
    
    if (phoneClean.length != 10) {
      return false;
    }
    
    
    if (!RegExp(r'^(05|06|07)').hasMatch(phoneClean)) {
      return false;
    }
    
    return true;
  }

  Future<void> _register() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (!_agreeTerms) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('err_terms_required'.tr()),
          backgroundColor: _orangeSonelgaz,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final result = await AuthService().registerClient(
        email: _emailController.text.trim(),
        password: _passwordController.text,
        name: _nameController.text.trim(),
        phone: _phoneController.text.trim(),
      );

      setState(() => _isLoading = false);

      if (result['success']) {
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('signup_success'.tr()),
            backgroundColor: _orangeSonelgaz,
          ),
        );

        
        if (mounted) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (context) => VerifyOTPScreen(
                userId: result['userId'] ?? '',
                email: result['email'] ?? '',
              ),
            ),
          );
        }
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result['message'] ?? 'signup_error_default'.tr()),
            backgroundColor: _orangeSonelgaz,
          ),
        );
      }
    } catch (e) {
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('error_with_msg'.tr(namedArgs: {'msg': '$e'})),
          backgroundColor: _orangeSonelgaz,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: false,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 1,
        systemOverlayStyle: const SystemUiOverlayStyle(
          statusBarColor: Colors.white,
          statusBarBrightness: Brightness.light,
          statusBarIconBrightness: Brightness.dark,
        ),
       
        centerTitle: true,
        title: Text(
          'signup_title'.tr(),
          style: TextStyle(
            color: _blueSonelgaz,
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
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
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  
                  Center(
                    child: Column(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [_blueSonelgaz, Color(0xFF0052CC)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: _blueSonelgaz.withOpacity(0.3),
                                blurRadius: 12,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                         child: Lottie.asset(
  'assets/animation/signup.json',
  fit: BoxFit.contain,
),
                        ),
                        const SizedBox(height: 20),
                        Text(
                          'signup_header'.tr(),
                          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: _blueSonelgaz,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'signup_subtitle'.tr(),
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Colors.grey.shade600,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 32),

                  
                  Text(
                    'field_email'.tr(),
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: _blueSonelgaz,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    decoration: InputDecoration(
                      hintText: 'email_hint'.tr(),
                      prefixIcon: const Icon(Icons.email_outlined, color: _blueSonelgaz),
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
                    validator: (value) {
                      if (value?.isEmpty ?? true) {
                        return 'err_email_required'.tr();
                      }
                      if (!_isEmailValid(value!)) {
                        return 'err_email_invalid'.tr();
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 20),

                  
                  Text(
                    'full_name'.tr(),
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: _blueSonelgaz,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _nameController,
                    decoration: InputDecoration(
                      hintText: 'full_name_hint'.tr(),
                      prefixIcon: const Icon(Icons.person_outline, color: _blueSonelgaz),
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
                    validator: (value) {
                      if (value?.isEmpty ?? true) {
                        return 'err_name_empty'.tr();
                      }
                      if ((value?.trim().length ?? 0) < 2) {
                        return 'err_name_min_signup'.tr();
                      }
                      if ((value?.trim().length ?? 0) > 50) {
                        return 'err_name_max'.tr();
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 20),

                  
                  Text(
                    'phone_number'.tr(),
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: _blueSonelgaz,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _phoneController,
                    keyboardType: TextInputType.phone,
                    decoration: InputDecoration(
                      hintText: 'phone_hint'.tr(),
                      prefixIcon: const Icon(Icons.phone_outlined, color: _blueSonelgaz),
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
                    validator: (value) {
                      if (value?.isEmpty ?? true) {
                        return 'err_phone_empty'.tr();
                      }
                      if (!_isPhoneValid(value!)) {
                        return 'err_phone_format'.tr();
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 20),

                  
                  Text(
                    'field_password'.tr(),
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: _blueSonelgaz,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _passwordController,
                    obscureText: !_showPassword,
                    onChanged: _validatePassword,
                    decoration: InputDecoration(
                      hintText: 'password_hint_secure'.tr(),
                      prefixIcon: const Icon(Icons.lock_outline, color: _blueSonelgaz),
                      suffixIcon: IconButton(
                        icon: Icon(
                          _showPassword ? Icons.visibility : Icons.visibility_off,
                          color: _blueSonelgaz,
                        ),
                        onPressed: () {
                          setState(() => _showPassword = !_showPassword);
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
                    validator: (value) {
                      if (value?.isEmpty ?? true) {
                        return 'err_password_required'.tr();
                      }
                      if (!_isPasswordValid(value!)) {
                        return _passwordError ?? 'err_password_criteria'.tr();
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),

                  
                  Card(
                    elevation: 2,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.grey.shade200, width: 1),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'password_criteria_title'.tr(),
                            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              fontWeight: FontWeight.w600,
                              color: _blueSonelgaz,
                            ),
                          ),
                          const SizedBox(height: 12),
                          _CriterionCheck(
                            text: 'crit_min_length'.tr(),
                            isValid: _passwordController.text.length >= 8,
                          ),
                          _CriterionCheck(
                            text: 'crit_lowercase_range'.tr(),
                            isValid: RegExp(r'[a-z]').hasMatch(_passwordController.text),
                          ),
                          _CriterionCheck(
                            text: 'crit_uppercase_range'.tr(),
                            isValid: RegExp(r'[A-Z]').hasMatch(_passwordController.text),
                          ),
                          _CriterionCheck(
                            text: 'crit_digit_range'.tr(),
                            isValid: RegExp(r'\d').hasMatch(_passwordController.text),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),

                  
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: _lightBlueBg,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.grey.shade300, width: 1),
                    ),
                    child: Row(
                      children: [
                        Checkbox(
                          value: _agreeTerms,
                          onChanged: (value) {
                            setState(() => _agreeTerms = value ?? false);
                          },
                          activeColor: _orangeSonelgaz,
                        ),
                        Expanded(
                          child: RichText(
                            text: TextSpan(
                              children: [
                                TextSpan(
                                  text: 'agree_terms_prefix'.tr(),
                                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: Colors.grey.shade700,
                                  ),
                                ),
                                TextSpan(
                                  text: 'terms_conditions'.tr(),
                                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: _orangeSonelgaz,
                                    fontWeight: FontWeight.w700,
                                    decoration: TextDecoration.underline,
                                  ),
                                  recognizer: TapGestureRecognizer()
                                    ..onTap = () {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (context) => const ConditionsPage(),
                                        ),
                                      );
                                    },
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 28),

                  
                  Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: _blueSonelgaz,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: _blueSonelgaz.withOpacity(0.3),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: ElevatedButton(
                      onPressed: _isLoading ? null : _register,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.transparent,
                        shadowColor: Colors.transparent,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                      child: _isLoading
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                                valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                              ),
                            )
                          : Text(
                              'sign_up'.tr(),
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(height: 20),

                  
                  Center(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'already_have_account'.tr(),
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Colors.grey.shade600,
                          ),
                        ),
                        TextButton(
                          onPressed: () {
                            Navigator.pushReplacement(
                              context,
                              MaterialPageRoute(builder: (context) => const LoginScreen()),
                            );
                          },
                          style: TextButton.styleFrom(
                            padding: EdgeInsets.zero,
                            minimumSize: const Size(50, 30),
                          ),
                          child: Text(
                            'login_button'.tr(),
                            style: TextStyle(
                              color: _orangeSonelgaz,
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}


class _CriterionCheck extends StatelessWidget {
  final String text;
  final bool isValid;

  const _CriterionCheck({
    required this.text,
    required this.isValid,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Icon(
            isValid ? Icons.check_circle : Icons.radio_button_unchecked,
            size: 18,
            color: isValid ? const Color(0xFFFF8C00) : Colors.grey.shade400,
          ),
          const SizedBox(width: 10),
          Text(
            text,
            style: TextStyle(
              fontSize: 13,
              color: isValid ? const Color(0xFFFF8C00) : Colors.grey.shade600,
              fontWeight: isValid ? FontWeight.w600 : FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }
}