import 'package:app_core/app_core.dart';
import 'package:data/data.dart';
import 'package:domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late DemoBackend backend;
  setUp(() => backend = DemoBackend());

  LoginCubit cubit(AppAudience a) => LoginCubit(
    requestCode: RequestLoginCode(backend.auth, audience: a),
    verifyCode: VerifyLoginCode(backend.auth, audience: a),
  );

  test("noto'g'ri raqam maydon ostida ko'rsatiladi", () async {
    final c = cubit(AppAudience.teacherApp);
    await c.requestCode('9012');
    expect(c.state.step, LoginStep.phone);
    expect(c.state.phoneError, contains("to'liq emas"));
    expect(c.state.formError, isNull);
  });

  test("tizimda yo'q raqam — umumiy xato", () async {
    final c = cubit(AppAudience.teacherApp);
    await c.requestCode('991112233');
    expect(c.state.formError, contains("tizimda yo'q"));
  });

  test('ustoz raqamiga admin panel kodi yuborilmaydi', () async {
    final c = cubit(AppAudience.adminPanel);
    await c.requestCode('901234567');
    expect(c.state.step, LoginStep.phone);
    expect(c.state.formError, "Bu bo'lim sizning rolingizga ochiq emas.");
  });

  test(
    "kod so'ralgach 2-qadam ochiladi, noto'g'ri kod maydon ostida",
    () async {
      final c = cubit(AppAudience.adminPanel);
      await c.requestCode('907654321');
      expect(c.state.step, LoginStep.code);
      expect(c.state.challenge?.phone.formatted, '+998 90 765 43 21');

      await c.verify('000000');
      expect(c.state.step, LoginStep.code);
      expect(c.state.codeError, "Kod noto'g'ri. Yana 4 ta urinish qoldi.");
      expect(backend.auth.currentUser, isNull);
    },
  );

  test('to\'g\'ri kod — menejer admin panelga kiradi', () async {
    final c = cubit(AppAudience.adminPanel);
    await c.requestCode('907654321');
    await c.verify(DemoStore.loginCode);
    expect(c.state.codeError, isNull);
    expect(c.state.formError, isNull);
    expect(backend.auth.currentUser?.fullName, 'Sardor Umarov');
  });

  test("sahifa qayta ochilsa — amaldagi kod uchun 2-qadam", () async {
    await cubit(AppAudience.teacherApp).requestCode('901234567');
    final reopened = cubit(AppAudience.teacherApp);
    await reopened.requestCode('901234567');
    expect(reopened.state.step, LoginStep.code);
    expect(reopened.state.formError, isNull);
  });

  test("raqamni o'zgartirish — 1-qadamga qaytadi", () async {
    final c = cubit(AppAudience.teacherApp);
    await c.requestCode('901234567');
    c.changePhone();
    expect(c.state, const LoginState());
  });
}
