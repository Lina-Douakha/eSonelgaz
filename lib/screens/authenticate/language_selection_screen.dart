import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'login.dart';
import 'package:lottie/lottie.dart';




class LanguageSelectionScreen extends StatefulWidget {
  const LanguageSelectionScreen({Key? key}) : super(key: key);

  
  
  
  
  static const String prefsKey = 'language_already_selected';

  @override
  State<LanguageSelectionScreen> createState() =>
      _LanguageSelectionScreenState();
}

class _LanguageSelectionScreenState extends State<LanguageSelectionScreen> {
  static const Color _blueSonelgaz = Color(0xFF003DA5);
  static const Color _orangeSonelgaz = Color(0xFFFF8C00);
  static const Color _lightBlueBg = Color(0xFFF0F4FF);
  

  bool _isLoading = false;
  String? _selectedLangCode;

  
  Future<void> _choisirLangue(String langCode, String countryCode) async {
    if (_isLoading) return;
    setState(() => _isLoading = true);

    try {
      
      
      await context.setLocale(Locale(langCode, countryCode));

      if (!mounted) return;

      
      setState(() {
        _selectedLangCode = langCode;
        _isLoading = false;
      });
    } catch (e) {
      print('Erreur lors du changement de langue: $e');
      setState(() => _isLoading = false);
    }
  }

  
  Future<void> _allerAuLogin() async {
    setState(() => _isLoading = true);

    
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(LanguageSelectionScreen.prefsKey, true);

    if (!mounted) return;

    
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => const LoginScreen()),
    );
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
          'language_selection_title'.tr(),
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
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                
                Center(
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [_lightBlueBg,_lightBlueBg],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: const Color.fromARGB(255, 255, 255, 255).withOpacity(0.3),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                    child: Container(
  width: 100,
  height: 100,
  decoration: const BoxDecoration(
    color:_lightBlueBg,
    shape: BoxShape.circle, 
  ),
  child: Lottie.asset('assets/animation/trans.json'),
),
                      ),
                      const SizedBox(height: 20),
                      Text(
                        'choose_language'.tr(),
                        style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: _blueSonelgaz,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'choose_language_sub'.tr(),
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Colors.grey.shade600,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 48),

                
                
                
                
                _buildLanguageButton(
                  label: 'Français',
                  langCode: 'fr',
                  countryCode: 'FR',
                  flag: '🇫🇷',
                  isSelected: _selectedLangCode == 'fr',
                ),
                const SizedBox(height: 12),
                _buildLanguageButton(
                  label: 'English',
                  langCode: 'en',
                  countryCode: 'US',
                  flag: '🇺🇸',
                  isSelected: _selectedLangCode == 'en',
                ),
                const SizedBox(height: 12),
                _buildLanguageButton(
                  label: 'العربية',
                  langCode: 'ar',
                  countryCode: 'SA',
                  flag: '🇸🇦',
                  isSelected: _selectedLangCode == 'ar',
                ),
                const SizedBox(height: 40),

                
                Container(
                  width: double.infinity,
                decoration: BoxDecoration(
  color: _selectedLangCode != null ? _blueSonelgaz : Colors.grey.shade400,
  borderRadius: BorderRadius.circular(12),
  boxShadow: [
    BoxShadow(
      color: _selectedLangCode != null
          ? _blueSonelgaz.withOpacity(0.3)
          : Colors.grey.withOpacity(0.2),
      blurRadius: 12,
      offset: const Offset(0, 4),
    ),
  ],
),   child: ElevatedButton(
                    onPressed: _selectedLangCode == null || _isLoading ? null : _allerAuLogin,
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
                            'start'.tr(),
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: _selectedLangCode != null ? Colors.white : Colors.grey.shade600,
                            ),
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

  Widget _buildLanguageButton({
    required String label,
    required String langCode,
    required String countryCode,
    required String flag,
    required bool isSelected,
  }) {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton(
        onPressed: _isLoading ? null : () => _choisirLangue(langCode, countryCode),
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 16),
          side: BorderSide(
            color: isSelected ? _blueSonelgaz : Colors.grey.shade300,
            width: isSelected ? 2 : 1.5,
          ),
          backgroundColor: isSelected ? _lightBlueBg : Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              flag,
              style: const TextStyle(fontSize: 24),
            ),
            const SizedBox(width: 12),
            Text(
              label,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: isSelected ? _blueSonelgaz : _blueSonelgaz,
              ),
            ),
            if (isSelected) ...[
              const SizedBox(width: 12),
              const Icon(
                Icons.check_circle,
                color: _blueSonelgaz,
                size: 20,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
