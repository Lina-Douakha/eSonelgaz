import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import '../../../services/auth_service.dart';
import '../../../services/connection_request_service.dart';
import '../authenticate/login.dart';
import 'notifications_screen.dart';

import 'Myconnection_requests.dart';

class ClientProfileScreen extends StatefulWidget {
  const ClientProfileScreen({Key? key}) : super(key: key);

  @override
  State<ClientProfileScreen> createState() => _ClientProfileScreenState();
}

class _ClientProfileScreenState extends State<ClientProfileScreen> {
  static const Color _blueSonelgaz = Color(0xFF003DA5);
  static const Color _orangeSonelgaz = Color(0xFFFF8C00);
  static const Color _lightGrayBg = Color(0xFFF5F5F5);

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final AuthService _authService = AuthService();
  final ConnectionRequestService _connectionService = ConnectionRequestService();

  bool _isEditMode = false;
  bool _isEditPasswordMode = false;
  bool _isLoading = false;
  bool _isFetching = true;
  bool _isGeolocating = false;

  late TextEditingController _nameController;
  late TextEditingController _phoneController;
  late TextEditingController _emailController;
  late TextEditingController _addressController;
  late TextEditingController _currentPasswordController;
  late TextEditingController _newPasswordController;
  late TextEditingController _confirmPasswordController;

  String _userName = '';
  String _userEmail = '';
  String _userPhone = '';
  String _userAddress = '';
  DateTime? _userCreatedAt;

  bool _obscureCurrent = true;
  bool _obscureNew = true;
  bool _obscureConfirm = true;

  String? _nameError;
  String? _phoneError;
  String? _addressError;
  String? _passwordError;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
    _phoneController = TextEditingController();
    _emailController = TextEditingController();
    _addressController = TextEditingController();
    _currentPasswordController = TextEditingController();
    _newPasswordController = TextEditingController();
    _confirmPasswordController = TextEditingController();
    _loadUserData();
  }

  Future<void> _loadUserData() async {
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
        _userName = data['name'] ?? '';
        _userEmail = data['email'] ?? '';
        _userPhone = data['phone'] ?? '';
        _userAddress = data['address'] ?? '';

        final createdAtRaw = data['createdAt'];
        _userCreatedAt =
            createdAtRaw is Timestamp ? createdAtRaw.toDate() : null;

        _nameController.text = _userName;
        _phoneController.text = _userPhone;
        _emailController.text = _userEmail;
        _addressController.text = _userAddress;

        _isFetching = false;
      });
    } catch (e) {
      print('Erreur chargement profil: $e');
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

  void _validatePhone(String value) {
    setState(() {
      String cleanPhone = value.replaceAll(RegExp(r'[^0-9+]'), '');

      if (value.trim().isEmpty) {
        _phoneError = 'err_phone_empty'.tr();
      } else if (!RegExp(r'^(?:\+213|0)[1-9]\d{8}$').hasMatch(cleanPhone)) {
        _phoneError = 'err_phone_format'.tr();
      } else {
        _phoneError = null;
      }
    });
  }

  void _validateAddress(String value) {
    setState(() {
      if (value.trim().isEmpty) {
        _addressError = 'err_address_empty'.tr();
      } else if (value.trim().length < 5) {
        _addressError = 'err_address_min'.tr();
      } else if (value.trim().length > 100) {
        _addressError = 'err_address_max'.tr();
      } else {
        _addressError = null;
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

  bool _isFormValid() {
    return _nameError == null &&
        _phoneError == null &&
        _addressError == null &&
        _nameController.text.trim().isNotEmpty &&
        _phoneController.text.trim().isNotEmpty &&
        _addressController.text.trim().isNotEmpty;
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

  
  Future<void> _getCurrentLocation() async {
    setState(() => _isGeolocating = true);

    try {
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('loc_permission_denied'.tr()),
                backgroundColor: _orangeSonelgaz,
              ),
            );
          }
          setState(() => _isGeolocating = false);
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('loc_permission_denied_forever'.tr()),
              backgroundColor: _orangeSonelgaz,
            ),
          );
        }
        setState(() => _isGeolocating = false);
        return;
      }

      final Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.best,
      );

      List<Placemark> placemarks = await placemarkFromCoordinates(
        position.latitude,
        position.longitude,
      );

      if (placemarks.isNotEmpty) {
        final Placemark place = placemarks[0];
        String address =
            '${place.street}, ${place.postalCode} ${place.locality}, ${place.country}';

        setState(() {
          _addressController.text = address;
          _validateAddress(address);
        });

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('loc_success'.tr()),
              backgroundColor: Colors.green,
            ),
          );
        }
      }
    } catch (e) {
      print('Erreur géolocalisation: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('loc_error'.tr(namedArgs: {'msg': '$e'})),
            backgroundColor: _orangeSonelgaz,
          ),
        );
      }
    } finally {
      setState(() => _isGeolocating = false);
    }
  }

  Future<void> _updateProfile() async {
    _validateName(_nameController.text);
    _validatePhone(_phoneController.text);
    _validateAddress(_addressController.text);

    if (!_isFormValid()) {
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
      if (userId != null) {
        await _firestore.collection('users').doc(userId).update({
          'name': _nameController.text.trim(),
          'phone': _phoneController.text.trim(),
          'address': _addressController.text.trim(),
          'updatedAt': Timestamp.now(),
        });

        setState(() {
          _userName = _nameController.text.trim();
          _userPhone = _phoneController.text.trim();
          _userAddress = _addressController.text.trim();
          _isEditMode = false;
          _nameError = null;
          _phoneError = null;
          _addressError = null;
        });

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('profile_updated'.tr()),
              backgroundColor: Colors.green,
            ),
          );
        }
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

  Future<void> _logout() async {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        title: Text('logout'.tr()),
        content: Text('logout_confirm'.tr()),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              'cancel'.tr(),
              style: TextStyle(color: Color(0xFF0D92F4)),
            ),
          ),
          TextButton(
            onPressed: () async {
              await _authService.logout();
              if (mounted) {
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (context) => const LoginScreen()),
                  (route) => false,
                );
              }
            },
            child: Text(
              'logout'.tr(),
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );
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
    _phoneController.dispose();
    _emailController.dispose();
    _addressController.dispose();
    _currentPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: (_isEditMode || _isEditPasswordMode)
          ? AppBar(
              backgroundColor: Colors.white,
              elevation: 0,
              leading: IconButton(
                icon: const Icon(Icons.arrow_back, color: _blueSonelgaz),
                onPressed: () {
                  setState(() {
                    if (_isEditMode) {
                      _isEditMode = false;
                      _nameError = null;
                      _phoneError = null;
                      _addressError = null;
                      _nameController.text = _userName;
                      _phoneController.text = _userPhone;
                      _addressController.text = _userAddress;
                    } else if (_isEditPasswordMode) {
                      _isEditPasswordMode = false;
                      _passwordError = null;
                      _currentPasswordController.clear();
                      _newPasswordController.clear();
                      _confirmPasswordController.clear();
                      _obscureCurrent = true;
                      _obscureNew = true;
                      _obscureConfirm = true;
                    }
                  });
                },
              ),
              title: Text(
                _isEditMode ? 'edit_profile'.tr() : 'change_password'.tr(),
                style: const TextStyle(
                  color: _blueSonelgaz,
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              ),
            )
          : null,
      body: _isFetching
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              child: _isEditMode
                  ? _buildEditForm()
                  : _isEditPasswordMode
                      ? _buildEditPasswordForm()
                      : Stack(
                          children: [
                            Positioned(
                              top: 0,
                              left: 0,
                              right: 0,
                              child: ClipPath(
                                clipper: CurvedBackgroundClipper(),
                                child: Container(
                                  height: MediaQuery.of(context).size.height * 0.3,
                                  color: const Color(0xFFF1F5F9),
                                ),
                              ),
                            ),
                            Column(
                              children: [
                                const SizedBox(height: 40),
                                const SizedBox(height: 16),
                                _buildProfileHeader(),
                                _buildSettingsOptions(),
                              ],
                            ),
                          ],
                        ),
            ),
    );
  }

  Widget _buildProfileHeader() {
    return Column(
      children: [
        CircleAvatar(
          radius: 50,
          backgroundColor: Colors.grey[400],
          child: _userName.isNotEmpty
              ? Text(
                  _userName[0].toUpperCase(),
                  style: const TextStyle(
                    fontSize: 50,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                )
              : const Icon(
                  Icons.person,
                  size: 50,
                  color: Colors.white,
                ),
        ),
        const SizedBox(height: 10),
        Text(
          _userName.isEmpty ? 'not_provided'.tr() : _userName,
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 5),
        Text(
          "${_userEmail.isEmpty ? 'not_provided'.tr() : _userEmail} | ${_userPhone.isEmpty ? 'not_provided'.tr() : _userPhone}",
          style: TextStyle(color: Colors.grey[700]),
        ),
        const SizedBox(height: 10),
      ],
    );
  }

  Widget _buildSettingsOptions() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: _isEditMode ? _buildEditForm() : _buildDisplayCards(),
    );
  }

  Widget _buildDisplayCards() {
    return Column(
      children: [
        _buildSettingsCard([
          _buildInfoTile(
            Icons.person,
            'field_name'.tr(),
            _userName.isEmpty ? 'not_provided'.tr() : _userName,
          ),
          _buildInfoTile(Icons.email, 'field_email'.tr(), _userEmail),
          _buildInfoTile(
            Icons.phone,
            'field_phone'.tr(),
            _userPhone.isEmpty ? 'not_provided'.tr() : _userPhone,
          ),
          _buildInfoTile(
            Icons.location_on,
            'field_address'.tr(),
            _userAddress.isEmpty ? 'not_provided_f'.tr() : _userAddress,
          ),
          _buildInfoTile(
            Icons.calendar_today,
            'member_since'.tr(),
            _userCreatedAt != null
                ? _userCreatedAt.toString().split(' ')[0]
                : 'na'.tr(),
          ),
        ]),

        const SizedBox(height: 16),

        
        _buildConnectionRequestsCard(),

        const SizedBox(height: 16),

        _buildNotificationsCard(),

        const SizedBox(height: 16),

        _buildSettingsCard([
          _buildListTile(
            Icons.edit,
            'edit_profile'.tr(),
            onTap: () => setState(() => _isEditMode = true),
          ),
          if (!_isGoogleUser())
            _buildListTile(
              Icons.lock,
              'change_password'.tr(),
              onTap: () => setState(() => _isEditPasswordMode = true),
            )
          else
            ListTile(
              leading: const Icon(Icons.lock, color: Colors.grey),
              title: Text(
                'change_password'.tr(),
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: Colors.grey,
                ),
              ),
              trailing: const Icon(Icons.info_outline, color: Colors.grey, size: 20),
              onTap: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('google_no_password_change'.tr()),
                    backgroundColor: _orangeSonelgaz,
                  ),
                );
              },
              dense: true,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
            ),
          _buildListTile(
            Icons.language,
            'language'.tr(),
            value: 'lang_${context.locale.languageCode}'.tr(),
            onTap: () => _showLanguageSelection(context),
          ),
        ]),

        const SizedBox(height: 16),

        Row(
          mainAxisAlignment: MainAxisAlignment.start,
          children: [
            TextButton.icon(
              onPressed: _logout,
              icon: const Icon(Icons.logout, color: Colors.red),
              label: Text(
                'logout'.tr(),
                style: TextStyle(color: Colors.red),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildEditForm() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: _buildSettingsCard([
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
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
              const SizedBox(height: 16),

              _buildFieldLabel('phone_number'.tr()),
              const SizedBox(height: 8),
              _buildTextFieldWithValidation(
                controller: _phoneController,
                hint: 'phone_hint'.tr(),
                icon: Icons.phone_outlined,
                keyboardType: TextInputType.phone,
                onChanged: _validatePhone,
                error: _phoneError,
              ),
              const SizedBox(height: 16),

              _buildFieldLabel('field_address'.tr()),
              const SizedBox(height: 8),
              _buildTextFieldWithValidation(
                controller: _addressController,
                hint: 'address_hint'.tr(),
                icon: Icons.location_on_outlined,
                onChanged: _validateAddress,
                error: _addressError,
                suffixButton: true,
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _isGeolocating ? null : _getCurrentLocation,
                  icon: _isGeolocating
                      ? const SizedBox(
                          height: 16,
                          width: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor:
                                AlwaysStoppedAnimation<Color>(Colors.white),
                          ),
                        )
                      : const Icon(Icons.location_searching),
                  label: Text(_isGeolocating
                      ? 'searching'.tr()
                      : 'use_my_location'.tr()),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _blueSonelgaz,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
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
                              _nameController.text = _userName;
                              _phoneController.text = _userPhone;
                              _addressController.text = _userAddress;
                              setState(() {
                                _isEditMode = false;
                                _nameError = null;
                                _phoneError = null;
                                _addressError = null;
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
                        onPressed: (_isLoading || !_isFormValid())
                            ? null
                            : _updateProfile,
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
                                style: TextStyle(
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
      ]),
    );
  }

  Widget _buildEditPasswordForm() {
    if (_isGoogleUser()) {
      return Padding(
        padding: const EdgeInsets.all(16),
        child: _buildSettingsCard([
          Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFEDED),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: _orangeSonelgaz.withOpacity(0.3),
                      width: 1.5,
                    ),
                  ),
                  child: Column(
                    children: [
                      Icon(
                        Icons.info_outline,
                        color: _orangeSonelgaz,
                        size: 48,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'password_change_unavailable'.tr(),
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: _blueSonelgaz,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'google_password_info'.tr(),
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey[700],
                          height: 1.5,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      setState(() => _isEditPasswordMode = false);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.grey.shade300,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text(
                      'back'.tr(),
                      style: TextStyle(
                        color: Colors.black87,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ]),
      );
    }

    return Padding(
      padding: const EdgeInsets.all(16),
      child: _buildSettingsCard([
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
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
                                style: TextStyle(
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
      ]),
    );
  }

  
  Widget _buildConnectionRequestsCard() {
    return _buildSettingsCard([
      StreamBuilder<int>(
        stream: _connectionService.getUnseenRequestsCountStream(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            print('Erreur notifications demandes: ${snapshot.error}');
          }

          final unseenCount = snapshot.data ?? 0;

          return ListTile(
            leading: _buildDocumentWithBadge(unseenCount),
            title: Text(
              'my_connections_requests'.tr(),
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
            trailing: const Icon(Icons.chevron_right,
                color: Colors.grey, size: 20),
            onTap: _openConnectionRequests,
            dense: true,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
          );
        },
      ),
    ]);
  }

  Widget _buildDocumentWithBadge(int count) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        const Icon(Icons.assignment_outlined, color: Colors.black87),
        if (count > 0)
          Positioned(
            right: -6,
            top: -4,
            child: Container(
              padding: const EdgeInsets.all(3),
              constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
              decoration: const BoxDecoration(
                color: Colors.red,
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Text(
                  count > 99 ? '99+' : '$count',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 9,
                    fontWeight: FontWeight.bold,
                    height: 1,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  void _openConnectionRequests() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const MyConnectionRequestsScreen(),
      ),
    );
  }

  
  Widget _buildNotificationsCard() {
    final userId = _auth.currentUser?.uid;

    return _buildSettingsCard([
      StreamBuilder<QuerySnapshot>(
        stream: userId == null
            ? null
            : _firestore
                .collection('notifications')
                .where('userId', isEqualTo: userId)
                .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            print('Erreur notifications profil: ${snapshot.error}');
          }

          final allNotifications = snapshot.data?.docs ?? [];
          final unreadCount = allNotifications.where((doc) {
            return (doc['read'] ?? false) == false;
          }).length;

          return ListTile(
            leading: _buildBellWithBadge(unreadCount),
            title: Text(
              'notifications_title'.tr(),
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
            trailing: const Icon(Icons.chevron_right,
                color: Colors.grey, size: 20),
            onTap: _ouvrirNotifications,
            dense: true,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
          );
        },
      ),
    ]);
  }

  Widget _buildBellWithBadge(int count) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        const Icon(Icons.notifications_outlined, color: Colors.black87),
        if (count > 0)
          Positioned(
            right: -6,
            top: -4,
            child: Container(
              padding: const EdgeInsets.all(3),
              constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
              decoration: const BoxDecoration(
                color: Colors.red,
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Text(
                  count > 99 ? '99+' : '$count',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 9,
                    fontWeight: FontWeight.bold,
                    height: 1,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  void _ouvrirNotifications() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const NotificationsScreen(),
      ),
    );
  }

  Widget _buildSettingsCard(List<Widget> children) {
    return Card(
      color: const Color(0xFFF1F5F9),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(15),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: children,
      ),
    );
  }

  Widget _buildListTile(IconData icon, String title,
      {String? value, VoidCallback? onTap}) {
    return ListTile(
      leading: Icon(icon, color: Colors.black87),
      title: Text(
        title,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
      ),
      trailing: value != null
          ? Text(
              value,
              style: TextStyle(
                fontSize: 13,
                color: Colors.grey[600],
                fontWeight: FontWeight.w500,
              ),
            )
          : const Icon(Icons.chevron_right, color: Colors.grey, size: 20),
      onTap: onTap,
      dense: true,
      contentPadding:
          const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
    );
  }

  Widget _buildInfoTile(IconData icon, String label, String value) {
    return ListTile(
      leading: Icon(icon, color: Colors.black87),
      title: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          color: Colors.grey[600],
          fontWeight: FontWeight.w500,
        ),
      ),
      subtitle: Text(
        value,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: Colors.black87,
        ),
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
      dense: true,
      contentPadding:
          const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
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
    bool suffixButton = false,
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
                color: error != null
                    ? Colors.red
                    : Colors.grey.shade300,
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

class CurvedBackgroundClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final Path path = Path();
    path.lineTo(0, size.height * 0.7);
    path.quadraticBezierTo(
      size.width / 2,
      size.height * 0.9,
      size.width,
      size.height * 0.7,
    );
    path.lineTo(size.width, 0);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(CustomClipper<Path> oldClipper) => false;
}