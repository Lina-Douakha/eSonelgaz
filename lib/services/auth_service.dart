import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:mailer/mailer.dart';
import 'package:mailer/smtp_server.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:easy_localization/easy_localization.dart';
import 'dart:math';
import '../../models/audit_log.dart';
import 'audit_service.dart';

class AuthService {
  static final AuthService _instance = AuthService._internal();

  factory AuthService() => _instance;

  AuthService._internal();

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final GoogleSignIn _googleSignIn = GoogleSignIn();
  final AuditService _auditService = AuditService();

  static const int MIN_PASSWORD_LENGTH = 8;
  static const int OTP_EXPIRATION_MINUTES = 15;
  static const int MAX_OTP_ATTEMPTS = 3;

  Map<String, String>? _emailConfigCache;

  User? get currentUser => _auth.currentUser;
  bool get isLoggedIn => _auth.currentUser != null;

  bool _isValidEmail(String email) {
    final emailRegex = RegExp(
      r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
    );
    return emailRegex.hasMatch(email);
  }

  bool _isValidPassword(String password) {
    final passwordRegex = RegExp(
      r'^(?=.*[a-z])(?=.*[A-Z])(?=.*\d)[a-zA-Z\d@$!%*?&]{8,}$',
    );
    return passwordRegex.hasMatch(password);
  }

  bool _isValidPhone(String phone) {
    final phoneRegex = RegExp(r'^\d{10,15}$');
    return phoneRegex.hasMatch(phone.replaceAll(RegExp(r'[^\d]'), ''));
  }

  bool _isValidName(String name) {
    return name.trim().length >= 2 && name.trim().length <= 50;
  }

  Future<Map<String, dynamic>> registerClient({
    required String email,
    required String password,
    required String name,
    required String phone,
  }) async {
    try {
      email = email.trim().toLowerCase();
      name = name.trim();
      phone = phone.replaceAll(RegExp(r'[^\d]'), '');

      print('📝 Début inscription avec email: $email');

      if (!_isValidEmail(email)) {
        print('❌ Email invalide: $email');
        
        
        await _auditService.logAction(
          actionType: AuditActionType.create,
          entityType: AuditEntityType.appUser,
          entityId: 'unknown_${DateTime.now().millisecondsSinceEpoch}',
          entityName: 'User Registration Attempt',
          isSuccessful: false,
          errorMessage: 'Invalid email format',
          reason: 'User registration attempt with invalid email',
        );
        
        return {
          'success': false,
          'message': 'auth_invalid_email'.tr(),
          'code': 'invalid_email',
        };
      }

      if (!_isValidPassword(password)) {
        print('❌ Mot de passe invalide');
        
        
        await _auditService.logAction(
          actionType: AuditActionType.create,
          entityType: AuditEntityType.appUser,
          entityId: 'unknown_${DateTime.now().millisecondsSinceEpoch}',
          entityName: email,
          isSuccessful: false,
          errorMessage: 'Weak password',
          reason: 'Registration attempt with weak password',
        );
        
        return {
          'success': false,
          'message': 'auth_weak_password'.tr(),
          'code': 'weak_password',
        };
      }

      if (!_isValidName(name)) {
        print('❌ Nom invalide: $name');
        return {
          'success': false,
          'message': 'auth_invalid_name'.tr(),
          'code': 'invalid_name',
        };
      }

      if (!_isValidPhone(phone)) {
        print('❌ Téléphone invalide: $phone');
        return {
          'success': false,
          'message': 'auth_invalid_phone'.tr(),
          'code': 'invalid_phone',
        };
      }

      print('✅ Tous les champs sont valides');

      print('🔄 Vérification si l\'email est supprimé...');
      final deletedUserQuery = await _firestore
          .collection('deleted_users')
          .where('email', isEqualTo: email)
          .get();

      if (deletedUserQuery.docs.isNotEmpty) {
        print('❌ Email trouvé dans les utilisateurs supprimés');
        
        
        await _auditService.logAction(
          actionType: AuditActionType.create,
          entityType: AuditEntityType.appUser,
          entityId: 'unknown_${DateTime.now().millisecondsSinceEpoch}',
          entityName: email,
          isSuccessful: false,
          errorMessage: 'Account deleted',
          reason: 'Registration attempt with deleted account email',
        );
        
        return {
          'success': false,
          'message': 'auth_account_deleted'.tr(),
          'code': 'account_deleted',
        };
      }

      print('🔄 Vérification si l\'email existe déjà...');
      final userQuery = await _firestore
          .collection('users')
          .where('email', isEqualTo: email)
          .get();

      if (userQuery.docs.isNotEmpty) {
        final userData = userQuery.docs.first.data();
        final signupMethod = userData['signupMethod'] as String?;

        if (signupMethod == 'google') {
          print('❌ Email trouvé avec Google');
          
          
          await _auditService.logAction(
            actionType: AuditActionType.create,
            entityType: AuditEntityType.appUser,
            entityId: 'unknown_${DateTime.now().millisecondsSinceEpoch}',
            entityName: email,
            isSuccessful: false,
            errorMessage: 'Email already linked to Google',
            reason: 'Registration attempt with email linked to Google',
          );
          
          return {
            'success': false,
            'message': 'auth_email_linked_google'.tr(),
            'code': 'email_linked_to_google',
          };
        }

        if (userData['isBlocked'] == true) {
          print('❌ Email trouvé mais compte bloqué');
          
          
          await _auditService.logAction(
            actionType: AuditActionType.create,
            entityType: AuditEntityType.appUser,
            entityId: 'unknown_${DateTime.now().millisecondsSinceEpoch}',
            entityName: email,
            isSuccessful: false,
            errorMessage: 'Account blocked',
            reason: 'Registration attempt with blocked account',
          );
          
          return {
            'success': false,
            'message': 'auth_account_blocked'.tr(),
            'code': 'account_blocked',
          };
        }
        
        print('❌ Email déjà utilisé');
        
        
        await _auditService.logAction(
          actionType: AuditActionType.create,
          entityType: AuditEntityType.appUser,
          entityId: 'unknown_${DateTime.now().millisecondsSinceEpoch}',
          entityName: email,
          isSuccessful: false,
          errorMessage: 'Email already in use',
          reason: 'Registration attempt with existing email',
        );
        
        return {
          'success': false,
          'message': 'auth_email_already_used'.tr(),
          'code': 'email_already_in_use',
        };
      }

      print('🔄 Nettoyage des utilisateurs non vérifiés...');
      final pendingQuery = await _firestore
          .collection('email_verification')
          .where('email', isEqualTo: email)
          .get();

      if (pendingQuery.docs.isNotEmpty) {
        for (var doc in pendingQuery.docs) {
          await _firestore.collection('email_verification').doc(doc.id).delete();
        }
        print('✅ Utilisateurs en attente supprimés');
      }

      print('🔄 Création du compte Firebase Auth...');
      await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      await Future.delayed(const Duration(milliseconds: 500));

      String? userId = _auth.currentUser?.uid;

      if (userId == null || userId.isEmpty) {
        print('❌ Erreur: l\'utilisateur n\'a pas été créé');
        await Future.delayed(const Duration(milliseconds: 500));
        userId = _auth.currentUser?.uid;

        if (userId == null || userId.isEmpty) {
          
          await _auditService.logAction(
            actionType: AuditActionType.create,
            entityType: AuditEntityType.appUser,
            entityId: 'unknown_${DateTime.now().millisecondsSinceEpoch}',
            entityName: email,
            isSuccessful: false,
            errorMessage: 'User creation failed',
            reason: 'Firebase Auth user not created',
          );
          
          return {
            'success': false,
            'message': 'auth_user_creation_failed'.tr(),
            'code': 'user_creation_failed',
          };
        }
      }

      print('✅ Utilisateur créé avec succès');
      print('✅ UID: $userId');

      String otpCode = _generateSecureOTP();
      print('📧 OTP généré: $otpCode');
      _logSecurely('OTP généré pour $email, Code: $otpCode');

      print('🔄 Sauvegarde dans email_verification...');
      Map<String, dynamic> verificationData = {
        'userId': userId,
        'email': email,
        'name': name,
        'phone': phone,
        'role': 'client',
        'verificationCode': otpCode,
        'isVerified': false,
        'createdAt': Timestamp.now(),
        'expiresAt': Timestamp.fromDate(
          DateTime.now().add(const Duration(minutes: OTP_EXPIRATION_MINUTES)),
        ),
        'attempts': 0,
      };

      await _firestore
          .collection('email_verification')
          .doc(userId)
          .set(verificationData);

      print('✅ Document email_verification créé avec succès');

      print('📧 Envoi de l\'email OTP...');
      bool emailSent = await _sendOTPEmail(
        toEmail: email,
        userName: name,
        otp: otpCode,
      );

      
      await _auditService.logAction(
        actionType: AuditActionType.create,
        entityType: AuditEntityType.appUser,
        entityId: userId,
        entityName: email,
        changes: {
          'email': email,
          'name': name,
          'phone': phone,
          'role': 'client',
          'signupMethod': 'email',
        },
        reason: 'User registration via email',
      );

      if (!emailSent) {
        print('⚠️ L\'email n\'a pas pu être envoyé, mais le compte a été créé');
        return {
          'success': true,
          'userId': userId,
          'email': email,
          'message': 'auth_register_email_warning'.tr(),
          'emailWarning': true,
        };
      }

      return {
        'success': true,
        'userId': userId,
        'email': email,
        'message': 'auth_register_success'.tr(),
      };
    } on FirebaseAuthException catch (e) {
      print('❌ FirebaseAuthException: ${e.code}');
      print('❌ Message: ${e.message}');
      
      
      await _auditService.logAction(
        actionType: AuditActionType.create,
        entityType: AuditEntityType.appUser,
        entityId: 'unknown_${DateTime.now().millisecondsSinceEpoch}',
        entityName: email,
        isSuccessful: false,
        errorMessage: 'FirebaseAuth error: ${e.code}',
        reason: 'Registration failed',
      );
      
      return {
        'success': false,
        'message': _getErrorMessageRegister(e.code),
        'code': e.code,
      };
    } on FirebaseException catch (e) {
      print('❌ FirebaseException: ${e.code}');
      print('❌ Message: ${e.message}');
      
      
      await _auditService.logAction(
        actionType: AuditActionType.create,
        entityType: AuditEntityType.appUser,
        entityId: 'unknown_${DateTime.now().millisecondsSinceEpoch}',
        entityName: email,
        isSuccessful: false,
        errorMessage: 'Firestore error: ${e.code}',
        reason: 'Registration failed',
      );
      
      return {
        'success': false,
        'message': 'auth_firestore_error'.tr(args: [e.message ?? '']),
        'code': e.code,
      };
    } catch (e) {
      print('❌ Exception générale: ${e.toString()}');
      print('❌ Type: ${e.runtimeType}');
      
      
      await _auditService.logAction(
        actionType: AuditActionType.create,
        entityType: AuditEntityType.appUser,
        entityId: 'unknown_${DateTime.now().millisecondsSinceEpoch}',
        entityName: email,
        isSuccessful: false,
        errorMessage: e.toString(),
        reason: 'Registration failed',
      );
      
      return {
        'success': false,
        'message': 'auth_register_error'.tr(args: [e.toString()]),
        'code': 'unknown_error',
      };
    }
  }

  Future<Map<String, dynamic>> verifyOTP({
    required String userId,
    required String otpCode,
  }) async {
    try {
      print('🔄 Vérification du code OTP...');
      otpCode = otpCode.trim();

      if (otpCode.isEmpty || otpCode.length != 6) {
        return {
          'success': false,
          'message': 'auth_otp_invalid_length'.tr(),
        };
      }

      DocumentSnapshot verificationDoc =
          await _firestore.collection('email_verification').doc(userId).get();

      if (!verificationDoc.exists) {
        return {
          'success': false,
          'message': 'auth_otp_session_expired'.tr(),
        };
      }

      Map<String, dynamic> data = verificationDoc.data() as Map<String, dynamic>;

      Timestamp expiresAt = data['expiresAt'];
      if (DateTime.now().isAfter(expiresAt.toDate())) {
        await _firestore.collection('email_verification').doc(userId).delete();
        
        
        await _auditService.logAction(
          actionType: AuditActionType.statusChange,
          entityType: AuditEntityType.appUser,
          entityId: userId,
          entityName: data['email'] ?? userId,
          isSuccessful: false,
          errorMessage: 'OTP expired',
          reason: 'Email verification with expired OTP',
        );
        
        return {
          'success': false,
          'message': 'auth_otp_expired_restart'.tr(),
        };
      }

      int attempts = data['attempts'] ?? 0;
      if (attempts >= MAX_OTP_ATTEMPTS) {
        await _firestore.collection('email_verification').doc(userId).delete();
        
        
        await _auditService.logAction(
          actionType: AuditActionType.statusChange,
          entityType: AuditEntityType.appUser,
          entityId: userId,
          entityName: data['email'] ?? userId,
          isSuccessful: false,
          errorMessage: 'Too many OTP attempts',
          reason: 'Email verification failed, max attempts reached',
        );
        
        return {
          'success': false,
          'message': 'auth_otp_too_many_attempts'.tr(),
        };
      }

      if (data['verificationCode'] != otpCode) {
        await _firestore
            .collection('email_verification')
            .doc(userId)
            .update({'attempts': attempts + 1});
        int remainingAttempts = MAX_OTP_ATTEMPTS - (attempts + 1);
        
        return {
          'success': false,
          'message': 'auth_otp_incorrect'.tr(args: [remainingAttempts.toString()]),
        };
      }

      print('✅ Code OTP valide, création du profil utilisateur...');
      Map<String, dynamic> verifiedUserData = {
        'userId': userId,
        'email': data['email'],
        'name': data['name'],
        'phone': data['phone'],
        'role': 'client',
        'profilePicture': '',
        'address': '',
        'isVerified': true,
        'isBlocked': false,
        'createdAt': data['createdAt'],
        'updatedAt': Timestamp.now(),
        'lastLogin': Timestamp.now(),
        'emailVerified': true,
        'verifiedAt': Timestamp.now(),
        'signupMethod': 'email',
      };

      await _firestore.collection('users').doc(userId).set(verifiedUserData);

      await _firestore.collection('email_verification').doc(userId).delete();

      print('✅ Profil utilisateur créé avec succès');

      
      await _auditService.logAction(
        actionType: AuditActionType.statusChange,
        entityType: AuditEntityType.appUser,
        entityId: userId,
        entityName: data['email'],
        changes: {
          'emailVerified': {
            'before': false,
            'after': true,
          },
          'isVerified': {
            'before': false,
            'after': true,
          },
        },
        reason: 'Email verification completed',
      );

      return {
        'success': true,
        'message': 'auth_otp_verified_success'.tr(),
      };
    } on FirebaseException catch (e) {
      print('❌ FirebaseException: ${e.code}');
      
      
      await _auditService.logAction(
        actionType: AuditActionType.statusChange,
        entityType: AuditEntityType.appUser,
        entityId: userId,
        entityName: 'User',
        isSuccessful: false,
        errorMessage: 'Firestore error: ${e.code}',
        reason: 'Email verification failed',
      );
      
      return {
        'success': false,
        'message': 'auth_firestore_error'.tr(args: [e.code]),
      };
    } catch (e) {
      print('❌ Erreur vérification OTP: ${e.toString()}');
      
      
      await _auditService.logAction(
        actionType: AuditActionType.statusChange,
        entityType: AuditEntityType.appUser,
        entityId: userId,
        entityName: 'User',
        isSuccessful: false,
        errorMessage: e.toString(),
        reason: 'Email verification failed',
      );
      
      return {
        'success': false,
        'message': 'auth_otp_verify_error'.tr(args: [e.toString()]),
      };
    }
  }

  Future<Map<String, dynamic>> resendOTP({required String userId}) async {
    try {
      print('🔄 Renvoi du code OTP...');
      String newOTP = _generateSecureOTP();

      DocumentSnapshot verificationDoc =
          await _firestore.collection('email_verification').doc(userId).get();

      if (!verificationDoc.exists) {
        return {
          'success': false,
          'message': 'auth_otp_session_not_found'.tr(),
        };
      }

      Map<String, dynamic> data = verificationDoc.data() as Map<String, dynamic>;
      String email = data['email'];
      String name = data['name'];

      await _firestore.collection('email_verification').doc(userId).update({
        'verificationCode': newOTP,
        'attempts': 0,
        'expiresAt': Timestamp.fromDate(
          DateTime.now().add(const Duration(minutes: OTP_EXPIRATION_MINUTES)),
        ),
      });

      _logSecurely('OTP renvoyé pour userId: $userId');
      print('✅ Code OTP renvoyé');

      bool emailSent = await _sendOTPEmail(
        toEmail: email,
        userName: name,
        otp: newOTP,
      );

      if (!emailSent) {
        return {
          'success': false,
          'message': 'auth_otp_resend_email_failed'.tr(),
        };
      }

      return {
        'success': true,
        'message': 'auth_otp_resent_success'.tr(),
      };
    } on FirebaseException catch (e) {
      return {
        'success': false,
        'message': 'auth_firestore_error'.tr(args: [e.code]),
      };
    } catch (e) {
      return {
        'success': false,
        'message': 'auth_otp_resend_error'.tr(args: [e.toString()]),
      };
    }
  }

  Future<Map<String, dynamic>> loginOrRegisterWithGoogle() async {
    try {
      print('🔄 Connexion/Inscription Google...');

      await _googleSignIn.signOut();

      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();

      if (googleUser == null) {
        return {
          'success': false,
          'message': 'auth_google_cancelled'.tr(),
          'cancelled': true,
        };
      }

      final String email = googleUser.email.trim().toLowerCase();

      final deletedUserQuery = await _firestore
          .collection('deleted_users')
          .where('email', isEqualTo: email)
          .get();

      if (deletedUserQuery.docs.isNotEmpty) {
        await _googleSignIn.signOut();
        
        
        await _auditService.logAction(
          actionType: AuditActionType.login,
          entityType: AuditEntityType.appUser,
          entityId: 'unknown_${DateTime.now().millisecondsSinceEpoch}',
          entityName: email,
          isSuccessful: false,
          errorMessage: 'Deleted account',
          reason: 'Google login attempt with deleted account',
        );
        
        return {
          'success': false,
          'message': 'auth_account_deleted'.tr(),
        };
      }

      final userQuery = await _firestore
          .collection('users')
          .where('email', isEqualTo: email)
          .get();

      final bool isFirstTime = userQuery.docs.isEmpty;

      if (!isFirstTime) {
        final userData = userQuery.docs.first.data();
        final signupMethod = userData['signupMethod'] as String?;

        if (signupMethod == 'email') {
          await _googleSignIn.signOut();
          
          
          await _auditService.logAction(
            actionType: AuditActionType.login,
            entityType: AuditEntityType.appUser,
            entityId: 'unknown_${DateTime.now().millisecondsSinceEpoch}',
            entityName: email,
            isSuccessful: false,
            errorMessage: 'Email linked to password account',
            reason: 'Google login attempt with email-linked account',
          );
          
          return {
            'success': false,
            'message': 'auth_email_linked_password'.tr(),
          };
        }

        if (userData['role'] == 'admin') {
          await _googleSignIn.signOut();
          
          
          await _auditService.logAction(
            actionType: AuditActionType.login,
            entityType: AuditEntityType.appUser,
            entityId: userQuery.docs.first.id,
            entityName: email,
            isSuccessful: false,
            errorMessage: 'Admin attempted Google login',
            reason: 'Admin must use password login',
          );
          
          return {
            'success': false,
            'message': 'auth_admin_must_use_password'.tr(),
          };
        }

        if (userData['isBlocked'] == true) {
          await _googleSignIn.signOut();
          
          
          await _auditService.logAction(
            actionType: AuditActionType.login,
            entityType: AuditEntityType.appUser,
            entityId: userQuery.docs.first.id,
            entityName: email,
            isSuccessful: false,
            errorMessage: 'Account blocked',
            reason: 'Google login attempt with blocked account',
          );
          
          return {
            'success': false,
            'message': 'auth_account_blocked'.tr(),
          };
        }
      }

      final GoogleSignInAuthentication googleAuth =
          await googleUser.authentication;
      final AuthCredential credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      await _auth.signInWithCredential(credential);

      await Future.delayed(const Duration(milliseconds: 300));
      String? userId = _auth.currentUser?.uid;

      if (userId == null || userId.isEmpty) {
        return {
          'success': false,
          'message': 'auth_google_login_error'.tr(),
        };
      }

      if (isFirstTime) {
        print('🆕 Première connexion Google, création du profil...');

        Map<String, dynamic> newUserData = {
          'userId': userId,
          'email': email,
          'name': googleUser.displayName ?? '',
          'phone': '',
          'role': 'client',
          'profilePicture': googleUser.photoUrl ?? '',
          'address': '',
          'isVerified': true,
          'isBlocked': false,
          'createdAt': Timestamp.now(),
          'updatedAt': Timestamp.now(),
          'lastLogin': Timestamp.now(),
          'emailVerified': true,
          'verifiedAt': Timestamp.now(),
          'signupMethod': 'google',
        };

        await _firestore.collection('users').doc(userId).set(newUserData);

        print('✅ Profil créé automatiquement via Google');

        
        await _auditService.logAction(
          actionType: AuditActionType.create,
          entityType: AuditEntityType.appUser,
          entityId: userId,
          entityName: email,
          changes: {
            'email': email,
            'name': googleUser.displayName ?? 'N/A',
            'role': 'client',
            'signupMethod': 'google',
          },
          reason: 'User registration via Google',
        );

        return {
          'success': true,
          'userId': userId,
          'email': email,
          'role': 'client',
          'isNewUser': true,
          'message': 'auth_register_success_google'.tr(),
        };
      } else {
        final userData = userQuery.docs.first.data();

        await _firestore
            .collection('users')
            .doc(userQuery.docs.first.id)
            .update({'lastLogin': Timestamp.now()});

        print('✅ Connexion Google réussie');

        
        await _auditService.logAction(
          actionType: AuditActionType.login,
          entityType: AuditEntityType.appUser,
          entityId: userId,
          entityName: email,
          reason: 'User login via Google',
        );

        return {
          'success': true,
          'userId': userId,
          'email': email,
          'role': userData['role'] ?? 'client',
          'isNewUser': false,
          'message': 'auth_login_success'.tr(),
        };
      }
    } catch (e) {
      print('❌ Erreur connexion/inscription Google: ${e.toString()}');
      
      
      await _auditService.logAction(
        actionType: AuditActionType.login,
        entityType: AuditEntityType.appUser,
        entityId: 'unknown_${DateTime.now().millisecondsSinceEpoch}',
        entityName: 'Google User',
        isSuccessful: false,
        errorMessage: e.toString(),
        reason: 'Google login error',
      );
      
      return {
        'success': false,
        'message': 'auth_google_generic_error'.tr(args: [e.toString()]),
      };
    }
  }

  Future<Map<String, dynamic>> loginClient({
    required String email,
    required String password,
  }) async {
    try {
      print('📝 Tentative de connexion avec email: $email');
      email = email.trim().toLowerCase();

      if (!_isValidEmail(email)) {
        return {
          'success': false,
          'message': 'auth_invalid_email'.tr(),
        };
      }

      if (password.isEmpty) {
        return {
          'success': false,
          'message': 'auth_password_required'.tr(),
        };
      }

      final deletedUserQuery = await _firestore
          .collection('deleted_users')
          .where('email', isEqualTo: email)
          .get();

      if (deletedUserQuery.docs.isNotEmpty) {
        
        await _auditService.logAction(
          actionType: AuditActionType.login,
          entityType: AuditEntityType.appUser,
          entityId: 'unknown_${DateTime.now().millisecondsSinceEpoch}',
          entityName: email,
          isSuccessful: false,
          errorMessage: 'Deleted account',
          reason: 'Login attempt with deleted account',
        );
        
        return {
          'success': false,
          'message': 'auth_account_deleted'.tr(),
        };
      }

      final userQuery = await _firestore
          .collection('users')
          .where('email', isEqualTo: email)
          .get();

      if (userQuery.docs.isEmpty) {
        
        await _auditService.logAction(
          actionType: AuditActionType.login,
          entityType: AuditEntityType.appUser,
          entityId: 'unknown_${DateTime.now().millisecondsSinceEpoch}',
          entityName: email,
          isSuccessful: false,
          errorMessage: 'User not found',
          reason: 'Login attempt with non-existent email',
        );
        
        return {
          'success': false,
          'message': 'auth_user_not_found'.tr(),
        };
      }

      final userData = userQuery.docs.first.data();
      final signupMethod = userData['signupMethod'] as String?;

      if (signupMethod == 'google') {
        
        await _auditService.logAction(
          actionType: AuditActionType.login,
          entityType: AuditEntityType.appUser,
          entityId: userQuery.docs.first.id,
          entityName: email,
          isSuccessful: false,
          errorMessage: 'Email linked to Google',
          reason: 'Email+password login attempt with Google-linked account',
        );
        
        return {
          'success': false,
          'message': 'auth_email_linked_google'.tr(),
        };
      }

      if (userData['isBlocked'] == true) {
        
        await _auditService.logAction(
          actionType: AuditActionType.login,
          entityType: AuditEntityType.appUser,
          entityId: userQuery.docs.first.id,
          entityName: email,
          isSuccessful: false,
          errorMessage: 'Account blocked',
          reason: 'Login attempt with blocked account',
        );
        
        return {
          'success': false,
          'message': 'auth_account_blocked'.tr(),
        };
      }

      await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      await Future.delayed(const Duration(milliseconds: 300));
      String? userId = _auth.currentUser?.uid;

      if (userId == null || userId.isEmpty) {
        
        await _auditService.logAction(
          actionType: AuditActionType.login,
          entityType: AuditEntityType.appUser,
          entityId: 'unknown_${DateTime.now().millisecondsSinceEpoch}',
          entityName: email,
          isSuccessful: false,
          errorMessage: 'Login error',
          reason: 'Email+password login failed',
        );
        
        return {
          'success': false,
          'message': 'auth_login_error'.tr(),
        };
      }

      if (!userData['isVerified']) {
        await _auth.signOut();
        
        
        await _auditService.logAction(
          actionType: AuditActionType.login,
          entityType: AuditEntityType.appUser,
          entityId: userQuery.docs.first.id,
          entityName: email,
          isSuccessful: false,
          errorMessage: 'Account not verified',
          reason: 'Login attempt with unverified account',
        );
        
        return {
          'success': false,
          'message': 'auth_account_not_verified'.tr(),
        };
      }

      await _firestore
          .collection('users')
          .doc(userId)
          .update({'lastLogin': Timestamp.now()});

      print('✅ Connexion réussie');

      
      await _auditService.logAction(
        actionType: AuditActionType.login,
        entityType: AuditEntityType.appUser,
        entityId: userId,
        entityName: email,
        reason: 'User login with email+password',
      );

      return {
        'success': true,
        'userId': userId,
        'email': email,
        'role': userData['role'] ?? 'client',
        'message': 'auth_login_success'.tr(),
      };
    } on FirebaseAuthException catch (e) {
      print('❌ FirebaseAuthException: ${e.code}');
      
      
      await _auditService.logAction(
        actionType: AuditActionType.login,
        entityType: AuditEntityType.appUser,
        entityId: 'unknown_${DateTime.now().millisecondsSinceEpoch}',
        entityName: email,
        isSuccessful: false,
        errorMessage: 'FirebaseAuth error: ${e.code}',
        reason: 'Email+password login failed',
      );
      
      return {
        'success': false,
        'message': _getErrorMessageLogin(e.code),
      };
    } catch (e) {
      print('❌ Erreur connexion: ${e.toString()}');
      
      
      await _auditService.logAction(
        actionType: AuditActionType.login,
        entityType: AuditEntityType.appUser,
        entityId: 'unknown_${DateTime.now().millisecondsSinceEpoch}',
        entityName: email,
        isSuccessful: false,
        errorMessage: e.toString(),
        reason: 'Email+password login failed',
      );
      
      return {
        'success': false,
        'message': 'auth_login_error_details'.tr(args: [e.toString()]),
      };
    }
  }

  Future<void> logout() async {
    try {
      print('🔄 Déconnexion...');
      
      
      final userId = _auth.currentUser?.uid;
      if (userId != null) {
        await _auditService.logAction(
          actionType: AuditActionType.logout,
          entityType: AuditEntityType.appUser,
          entityId: userId,
          entityName: 'User',
          reason: 'User logout',
        );
      }
      
      await _auth.signOut();
      await _googleSignIn.signOut();
      print('✅ Déconnexion réussie');
    } catch (e) {
      print('❌ Erreur déconnexion: $e');
    }
  }

  Future<Map<String, dynamic>> resetPassword({required String email}) async {
    try {
      email = email.trim().toLowerCase();

      if (!_isValidEmail(email)) {
        return {
          'success': false,
          'message': 'auth_invalid_email'.tr(),
        };
      }

      final userQuery = await _firestore
          .collection('users')
          .where('email', isEqualTo: email)
          .limit(1)
          .get();

      if (userQuery.docs.isEmpty) {
        
        await _auditService.logAction(
          actionType: AuditActionType.statusChange,
          entityType: AuditEntityType.appUser,
          entityId: 'unknown_${DateTime.now().millisecondsSinceEpoch}',
          entityName: email,
          isSuccessful: false,
          errorMessage: 'Email not found',
          reason: 'Password reset request with non-existent email',
        );
        
        return {
          'success': false,
          'message': 'auth_email_not_found'.tr(),
        };
      }

      final userData = userQuery.docs.first.data();

      final signupMethod = userData['signupMethod'] as String?;
      if (signupMethod == 'google') {
        
        await _auditService.logAction(
          actionType: AuditActionType.statusChange,
          entityType: AuditEntityType.appUser,
          entityId: userQuery.docs.first.id,
          entityName: email,
          isSuccessful: false,
          errorMessage: 'Cannot reset Google account password',
          reason: 'Password reset request for Google account',
        );
        
        return {
          'success': false,
          'message': 'auth_reset_password_google'.tr(),
        };
      }

      print('🔄 Envoi du lien de réinitialisation via Firebase...');
      await _auth.sendPasswordResetEmail(email: email);

      print('✅ Email de réinitialisation envoyé avec succès');
      
      
      await _auditService.logAction(
        actionType: AuditActionType.statusChange,
        entityType: AuditEntityType.appUser,
        entityId: userQuery.docs.first.id,
        entityName: email,
        reason: 'Password reset email sent',
      );
      
      return {
        'success': true,
        'message': 'auth_reset_password_sent'.tr(),
      };
    } on FirebaseAuthException catch (e) {
      print('❌ FirebaseAuthException: ${e.code}');
      
      
      await _auditService.logAction(
        actionType: AuditActionType.statusChange,
        entityType: AuditEntityType.appUser,
        entityId: 'unknown_${DateTime.now().millisecondsSinceEpoch}',
        entityName: email,
        isSuccessful: false,
        errorMessage: 'FirebaseAuth error: ${e.code}',
        reason: 'Password reset failed',
      );
      
      return {
        'success': false,
        'message': _getErrorMessageLogin(e.code),
      };
    } catch (e) {
      print('❌ Erreur réinitialisation, ${e.toString()}');
      
      
      await _auditService.logAction(
        actionType: AuditActionType.statusChange,
        entityType: AuditEntityType.appUser,
        entityId: 'unknown_${DateTime.now().millisecondsSinceEpoch}',
        entityName: email,
        isSuccessful: false,
        errorMessage: e.toString(),
        reason: 'Password reset failed',
      );
      
      return {
        'success': false,
        'message': 'auth_reset_password_error'.tr(args: [e.toString()]),
      };
    }
  }

  String _getOTPEmailTemplate(String userName, String otp, String appName) {
    return '''
    <!DOCTYPE html>
    <html>
    <head>
        <style>
            body { font-family: Arial, sans-serif; margin: 0; padding: 20px; background-color: #f5f5f5; }
            .container { max-width: 600px; margin: 0 auto; background-color: white; padding: 30px; border-radius: 10px; box-shadow: 0 2px 10px rgba(0,0,0,0.1); }
            .header { text-align: center; margin-bottom: 30px; }
            .logo { color: #1B75BC; font-size: 24px; font-weight: bold; }
            .otp-code { font-size: 36px; font-weight: bold; color: #F7941E; text-align: center; margin: 30px 0; padding: 20px; background-color: #f8f9fa; border-radius: 8px; letter-spacing: 5px; }
            .footer { text-align: center; margin-top: 30px; color: #666; font-size: 14px; }
            .warning { background-color: #fff3cd; border: 1px solid #ffeaa7; padding: 15px; border-radius: 5px; margin: 20px 0; }
        </style>
    </head>
    <body>
        <div class="container">
            <div class="header">
                <div class="logo">$appName</div>
            </div>
            <h2>${'auth_email_greeting'.tr(args: [userName])}</h2>
            <p>${'auth_email_intro'.tr()}</p>
            <div class="otp-code">$otp</div>
            <div class="warning">
                <p><strong>${'auth_email_important_label'.tr()}</strong></p>
                <ul>
                    <li>${'auth_email_expiry_notice'.tr()}</li>
                    <li>${'auth_email_never_share'.tr()}</li>
                    <li>${'auth_email_ignore_notice'.tr()}</li>
                </ul>
            </div>
            <div class="footer">
                <p>${'auth_email_footer'.tr()}</p>
            </div>
        </div>
    </body>
    </html>
    ''';
  }

  Future<Map<String, String>> _getEmailConfig() async {
    if (_emailConfigCache != null) {
      return _emailConfigCache!;
    }

    final doc = await _firestore.collection('config').doc('email_smtp').get();

    if (!doc.exists) {
      throw Exception('auth_config_not_found'.tr());
    }

    final data = doc.data()!;
    final smtpEmail = data['smtpEmail'] as String?;
    final smtpAppPassword = data['smtpAppPassword'] as String?;
    final appName = data['appName'] as String? ?? 'App';

    if (smtpEmail == null || smtpEmail.isEmpty) {
      throw Exception('auth_config_missing_smtp_email'.tr());
    }
    if (smtpAppPassword == null || smtpAppPassword.isEmpty) {
      throw Exception('auth_config_missing_smtp_password'.tr());
    }

    _emailConfigCache = {
      'smtpEmail': smtpEmail,
      'smtpAppPassword': smtpAppPassword,
      'appName': appName,
    };

    return _emailConfigCache!;
  }

  Future<bool> _sendOTPEmail({
    required String toEmail,
    required String userName,
    required String otp,
  }) async {
    try {
      final config = await _getEmailConfig();
      final smtpEmail = config['smtpEmail']!;
      final smtpAppPassword = config['smtpAppPassword']!;
      final appName = config['appName']!;

      final smtpServer = gmail(smtpEmail, smtpAppPassword);
      final message = Message()
        ..from = Address(smtpEmail, appName)
        ..recipients.add(toEmail)
        ..subject = 'auth_email_subject'.tr(args: [appName])
        ..html = _getOTPEmailTemplate(userName, otp, appName);

      await send(message, smtpServer);
      print('✅ Email OTP envoyé avec succès à $toEmail');
      return true;
    } catch (e) {
      print('❌ Erreur envoi email OTP: $e');
      return false;
    }
  }

  String _generateSecureOTP() {
    final random = Random.secure();
    return (100000 + random.nextInt(900000)).toString();
  }

  void _logSecurely(String message) {
    if (_isDebugMode()) {
      print('[AUTH] $message');
    }
  }

  bool _isDebugMode() {
    return true;
  }

  String _getErrorMessageRegister(String code) {
    switch (code) {
      case 'invalid-email':
        return 'auth_invalid_email'.tr();
      case 'weak-password':
        return 'auth_error_code_weak_password'.tr();
      case 'email-already-in-use':
        return 'auth_email_already_used'.tr();
      case 'operation-not-allowed':
        return 'auth_error_code_operation_not_allowed'.tr();
      default:
        return 'auth_error_code_register_default'.tr(args: [code]);
    }
  }

  String _getErrorMessageLogin(String code) {
    switch (code) {
      case 'user-not-found':
        return 'auth_user_not_found'.tr();
      case 'wrong-password':
        return 'auth_error_code_wrong_password'.tr();
      case 'invalid-email':
        return 'auth_invalid_email'.tr();
      case 'network-request-failed':
        return 'auth_error_code_network'.tr();
      case 'too-many-requests':
        return 'auth_error_code_too_many_requests'.tr();
      case 'user-disabled':
        return 'auth_error_code_user_disabled'.tr();
      case 'invalid-credential':
        return 'auth_error_code_invalid_credential'.tr();
      default:
        return 'auth_error_code_login_default'.tr(args: [code]);
    }
  }
}