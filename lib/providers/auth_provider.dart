import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../core/utils/validators.dart';

class AuthProvider extends ChangeNotifier {
  AuthProvider() {
    _sub = _auth.userChanges().listen((u) async {
      await _loadClaims(u);
      notifyListeners();
    });
  }

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  StreamSubscription<User?>? _sub;

  bool loading = false;
  String? error;

  // صلاحية المدير من Firebase Custom Claims فقط.
  bool isAdmin = false;

  // نتيجة فحص صلاحية المدير.
  bool checkingAdmin = false;

  User? get user => _auth.currentUser;

  String get uid => user?.uid ?? '';

  bool get signedIn => user != null;

  bool get emailVerified => user?.emailVerified ?? false;

  String get displayName => user?.displayName?.trim() ?? '';

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  // ───────────────────────── Admin Claims ─────────────────────────

  Future<void> _loadClaims(User? u) async {
    if (u == null) {
      isAdmin = false;
      checkingAdmin = false;
      return;
    }

    checkingAdmin = true;

    try {
      await u.reload();

      final currentUser = _auth.currentUser;

      if (currentUser == null || !currentUser.emailVerified) {
        isAdmin = false;
        return;
      }

      // إجبار Firebase على جلب أحدث Custom Claims.
      final tokenResult = await currentUser.getIdTokenResult(true);

      isAdmin = tokenResult.claims?['admin'] == true;

      debugPrint(
        'ADMIN CLAIM CHECK: ${isAdmin ? 'YES' : 'NO'}',
      );

      debugPrint('USER UID: ${currentUser.uid}');
    } catch (e) {
      isAdmin = false;
      debugPrint('ADMIN CLAIM ERROR: $e');
    } finally {
      checkingAdmin = false;
      notifyListeners();
    }
  }

  // استدعاؤها يدويًا عند الحاجة لتحديث صلاحية المدير.
  Future<bool> refreshAdminStatus() async {
    await _loadClaims(_auth.currentUser);
    return isAdmin;
  }

  // ───────────────────────── Helpers ─────────────────────────

  Future<bool> _run(
    String fallback,
    Future<void> Function() body,
  ) async {
    loading = true;
    error = null;
    notifyListeners();

    try {
      await body();
      return true;
    } on FirebaseAuthException catch (e) {
      error = _mapAuthError(e, fallback);
      return false;
    } catch (e) {
      error = fallback;
      debugPrint('AUTH ERROR: $e');
      return false;
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  String _mapAuthError(
    FirebaseAuthException e,
    String fallback,
  ) {
    switch (e.code) {
      case 'invalid-email':
        return 'صيغة البريد الإلكتروني غير صحيحة';

      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'البريد الإلكتروني أو كلمة المرور غير صحيحة';

      case 'email-already-in-use':
        return 'هذا البريد مسجل بالفعل';

      case 'weak-password':
        return 'كلمة المرور ضعيفة، اختر كلمة أقوى';

      case 'too-many-requests':
        return 'محاولات كتير، حاول بعد شوية';

      case 'user-disabled':
        return 'تم إيقاف هذا الحساب';

      case 'network-request-failed':
        return 'تحقق من اتصالك بالإنترنت';

      default:
        return fallback;
    }
  }

  // ───────────────────────── Authentication ─────────────────────────

  Future<bool> login(
    String email,
    String password,
  ) {
    return _run('تعذر تسجيل الدخول', () async {
      await _auth.signInWithEmailAndPassword(
        email: email.trim().toLowerCase(),
        password: password,
      );

      await refreshAdminStatus();
    });
  }

  Future<bool> register(
    String name,
    String email,
    String password,
  ) {
    return _run('تعذر إنشاء الحساب', () async {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email.trim().toLowerCase(),
        password: password,
      );

      await credential.user?.updateDisplayName(name.trim());

      await credential.user?.sendEmailVerification();

      await credential.user?.reload();

      isAdmin = false;
    });
  }

  Future<bool> resetPassword(String email) {
    return _run('تعذر إرسال الرابط', () async {
      await _auth.sendPasswordResetEmail(
        email: email.trim().toLowerCase(),
      );
    });
  }

  Future<bool> resendVerification() {
    return _run('تعذر إرسال رسالة التأكيد', () async {
      await user?.sendEmailVerification();
    });
  }

  // استدعاؤها بعد الضغط على رابط تأكيد البريد.
  Future<bool> refreshVerification() async {
    try {
      await _auth.currentUser?.reload();

      final currentUser = _auth.currentUser;

      if (currentUser != null) {
        await currentUser.getIdToken(true);
        await _loadClaims(currentUser);
      }
    } catch (e) {
      debugPrint('VERIFICATION ERROR: $e');
    }

    notifyListeners();

    return emailVerified;
  }

  Future<void> logout() async {
    try {
      await _auth.signOut();
      isAdmin = false;
      checkingAdmin = false;
      error = null;
      notifyListeners();
    } catch (e) {
      debugPrint('LOGOUT ERROR: $e');
    }
  }

  // ───────────────────────── Private Phone ─────────────────────────

  // رقم الهاتف محفوظ في userContacts/{uid}.
  // لا يمكن للمستخدمين الآخرين قراءته من خلال قواعد Firestore الحالية.

  Future<String?> myPhone() async {
    if (uid.isEmpty) return null;

    try {
      final document = await _db.collection('userContacts').doc(uid).get();

      final phone = document.data()?['phone'];

      return phone is String && phone.isNotEmpty ? phone : null;
    } catch (e) {
      debugPrint('PHONE READ ERROR: $e');
      return null;
    }
  }

  Future<void> savePhone(String phone) async {
    if (uid.isEmpty) {
      throw StateError('يجب تسجيل الدخول أولاً');
    }

    final normalized = Validators.normalizePhone(phone);

    if (!Validators.isEgPhone(normalized)) {
      throw ArgumentError('رقم الهاتف غير صحيح');
    }

    await _db.collection('userContacts').doc(uid).set({
      'phone': normalized,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }
}
