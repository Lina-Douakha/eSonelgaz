import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'firebase_options.dart';
import 'services/notification_service.dart';
import 'screens/authenticate/registration.dart';
import 'splashScreen.dart';

import 'screens/authenticate/login.dart';
import 'screens/authenticate/language_selection_screen.dart';
import 'screens/superadmin/super_admin_dashboard.dart';
import 'screens/client/clientHomePage.dart';
import 'screens/authenticate/auth_wrapper.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await EasyLocalization.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  
  
  FirebaseMessaging.onBackgroundMessage(backgroundMessageHandler);

  
  
  final prefs = await SharedPreferences.getInstance();
  final bool languageAlreadySelected =
      prefs.getBool(LanguageSelectionScreen.prefsKey) ?? false;

  runApp(
    EasyLocalization(
      supportedLocales: const [
        Locale('fr', 'FR'),
        Locale('en', 'US'),
        Locale('ar', 'SA'),
      ],
      path: 'lib/l10n',
      fallbackLocale: const Locale('fr', 'FR'),
      startLocale: const Locale('fr', 'FR'),
      child: MyApp(languageAlreadySelected: languageAlreadySelected),
    ),
  );
}

class MyApp extends StatelessWidget {
  final bool languageAlreadySelected;

  const MyApp({Key? key, required this.languageAlreadySelected})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      
      onGenerateTitle: (context) => 'app_name'.tr(),

      debugShowCheckedModeBanner: false,

      
      localizationsDelegates: context.localizationDelegates,
      supportedLocales: context.supportedLocales,
      locale: context.locale,

      theme: ThemeData(
        primarySwatch: Colors.blue,
        useMaterial3: true,
        appBarTheme: AppBarTheme(
          backgroundColor: Colors.blue.shade800,
          foregroundColor: Colors.white,
          elevation: 0,
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.blue.shade800,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 32),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: BorderSide(color: Colors.grey.shade300),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: BorderSide(color: Colors.blue.shade800, width: 2),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: Colors.red),
          ),
          contentPadding:
              const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
        ),
      ),

      
      
      
      
      
      home: languageAlreadySelected
          ? const AuthWrapper()
          : const SplashScreen(),

      routes: {
        '/login': (context) => const LoginScreen(),
        '/register': (context) => const SignUpScreen(),
        '/home': (context) => const HomeScreen(),
        '/admin': (context) => const AdminDashboardScreen(),
      },
    );
  }
}