import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart'
    show FirebaseFunctions, FirebaseFunctionsException;
import 'package:domain/domain.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'user_mapper.dart';

/// Telegram kodi bilan kirish:
///   1) `authRequestCode` — server kodni foydalanuvchining Telegram'iga yuboradi;
///   2) `authVerifyCode` — server kodni tekshirib, rolli custom token qaytaradi;
///   3) token bilan Firebase Auth sessiyasi ochiladi, profil `users/{uid}` dan o'qiladi.
final class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository({
    required this._auth,
    required this._db,
    required this._functions,
  }) {
    _authSub = _auth.authStateChanges().listen(_onAuthUser);
  }

  final FirebaseAuth _auth;
  final FirebaseFirestore _db;
  final FirebaseFunctions _functions;
  late final StreamSubscription<User?> _authSub;

  final _session = StreamController<AppUser?>.broadcast();
  AppUser? _current;

  /// Saqlangan sessiya tiklanguncha (birinchi authStateChanges) — noma'lum.
  bool _resolved = false;

  @override
  AppUser? get currentUser => _current;

  @override
  Stream<AppUser?> watchSession() => Stream.multi((c) {
    if (_resolved) c.add(_current);
    final sub = _session.stream.listen(c.add, onError: c.addError);
    c.onCancel = sub.cancel;
  });

  void _emit(AppUser? user) {
    _current = user;
    _resolved = true;
    _session.add(user);
  }

  Future<void> _onAuthUser(User? user) async {
    if (user == null) return _emit(null);
    if (_current?.id == user.uid) return;
    final profile = await _loadProfile(user.uid);
    if (profile == null) {
      // Profil o'chirilgan yoki buzilgan — sessiya yopiladi.
      await _auth.signOut();
      return;
    }
    _emit(profile);
  }

  Future<AppUser?> _loadProfile(String uid) async {
    try {
      final snap = await _db.collection('users').doc(uid).get();
      final data = snap.data();
      return data == null ? null : UserMapper.fromFirestore(uid, data);
    } on Object {
      return null;
    }
  }

  @override
  Future<Result<LoginCodeChallenge>> requestLoginCode({
    required PhoneNumber phone,
    required AppAudience audience,
  }) async {
    try {
      final res = await _functions
          .httpsCallable('authRequestCode')
          .call<Object?>({'phone': phone.digits, 'audience': audience.name});
      final d = Map<String, Object?>.from(res.data! as Map);
      return Result.ok(
        LoginCodeChallenge(
          phone: phone,
          expiresAt: _time(d['expiresAt'])!,
          resendAt: _time(d['resendAt'])!,
          codeLength:
              (d['codeLength'] as num?)?.toInt() ??
              LoginCodeChallenge.defaultCodeLength,
          recipientHint: d['recipientHint'] as String?,
        ),
      );
    } on FirebaseFunctionsException catch (e) {
      return Result.err(mapFunctionsError(e.code, e.details));
    } on Object catch (e) {
      return Result.err(ServerFailure('$e'));
    }
  }

  @override
  Future<Result<AppUser>> verifyLoginCode({
    required PhoneNumber phone,
    required String code,
    required AppAudience audience,
  }) async {
    final String token;
    try {
      final res = await _functions
          .httpsCallable('authVerifyCode')
          .call<Object?>({
            'phone': phone.digits,
            'code': code,
            'audience': audience.name,
          });
      token = (res.data! as Map)['token'] as String;
    } on FirebaseFunctionsException catch (e) {
      return Result.err(mapFunctionsError(e.code, e.details));
    } on Object catch (e) {
      return Result.err(ServerFailure('$e'));
    }

    try {
      final cred = await _auth.signInWithCustomToken(token);
      final profile = await _loadProfile(cred.user!.uid);
      if (profile == null) {
        await _auth.signOut();
        return const Result.err(NotFoundFailure());
      }
      _emit(profile);
      return Result.ok(profile);
    } on FirebaseAuthException catch (e) {
      return Result.err(
        e.code == 'network-request-failed'
            ? const NetworkFailure()
            : ServerFailure(e.code),
      );
    }
  }

  @override
  Future<void> signOut() => _auth.signOut();

  Future<void> dispose() async {
    await _authSub.cancel();
    await _session.close();
  }

  static DateTime? _time(Object? ms) =>
      ms is num ? DateTime.fromMillisecondsSinceEpoch(ms.toInt()) : null;

  /// Server xatosi (`details.reason`) → domain Failure.
  static Failure mapFunctionsError(String code, Object? details) {
    final d = details is Map
        ? Map<String, Object?>.from(details)
        : const <String, Object?>{};
    return switch (d['reason']) {
      'accountNotFound' => const LoginCodeFailure(
        LoginCodeProblem.accountNotFound,
      ),
      'channelNotLinked' => const LoginCodeFailure(
        LoginCodeProblem.channelNotLinked,
      ),
      'invalidCode' => LoginCodeFailure(
        LoginCodeProblem.invalidCode,
        attemptsLeft: (d['attemptsLeft'] as num?)?.toInt(),
      ),
      'expired' => const LoginCodeFailure(LoginCodeProblem.expired),
      'tooManyAttempts' => const LoginCodeFailure(
        LoginCodeProblem.tooManyAttempts,
      ),
      'tooManyRequests' => LoginCodeFailure(
        LoginCodeProblem.tooManyRequests,
        retryAt: _time(d['retryAt']),
      ),
      'permissionDenied' => const PermissionDeniedFailure(),
      'invalidPhone' => const ValidationFailure(
        PhoneNumber.fieldName,
        ValidationReason.invalidFormat,
      ),
      'deliveryFailed' => const ServerFailure('deliveryFailed'),
      _ => switch (code) {
        'unavailable' || 'deadline-exceeded' => const NetworkFailure(),
        _ => ServerFailure(code),
      },
    };
  }
}
