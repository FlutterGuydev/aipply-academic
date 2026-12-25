import 'dart:async';

import 'package:data/data.dart' show DemoStore;
import 'package:design_system/design_system.dart';
import 'package:domain/domain.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';

import 'login_cubit.dart';
import '../presenters/uz_format.dart';
import 'phone_input_formatter.dart';
import 'telegram_bot.dart';

/// Kirish sahifasi — ikkala ilova uchun bitta.
/// Tor ekranda (telefon) bir ustun, keng ekranda (veb) ikki qism.
class LoginPage extends StatelessWidget {
  const LoginPage({
    super.key,
    required this.productName,
    required this.tagline,
    this.demoHint,
  });

  final String productName;
  final String tagline;

  /// Demo rejimda kirish ma'lumotlari ko'rsatiladi.
  final String? demoHint;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => LoginCubit(
      requestCode: GetIt.I<RequestLoginCode>(),
      verifyCode: GetIt.I<VerifyLoginCode>(),
    ),
    child: LayoutBuilder(
      builder: (context, c) => c.maxWidth >= 900
          ? _WideLayout(
              productName: productName,
              tagline: tagline,
              demoHint: demoHint,
            )
          : _NarrowLayout(
              productName: productName,
              tagline: tagline,
              demoHint: demoHint,
            ),
    ),
  );
}

class _NarrowLayout extends StatelessWidget {
  const _NarrowLayout({
    required this.productName,
    required this.tagline,
    this.demoHint,
  });

  final String productName;
  final String tagline;
  final String? demoHint;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AmsSpace.s24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const AmsLogo(),
                const SizedBox(height: AmsSpace.s40),
                _LoginForm(
                  title: 'Tizimga kirish',
                  subtitle: tagline,
                  density: AmsDensity.mobile,
                  demoHint: demoHint,
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class _WideLayout extends StatelessWidget {
  const _WideLayout({
    required this.productName,
    required this.tagline,
    this.demoHint,
  });

  final String productName;
  final String tagline;
  final String? demoHint;

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    return Scaffold(
      body: Row(
        children: [
          Expanded(
            flex: 5,
            child: Container(
              color: c.bgNav,
              padding: const EdgeInsets.all(AmsSpace.s64),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const AmsLogo(onDark: true),
                  const Spacer(),
                  Text(
                    'Akademik boshqaruv tizimi',
                    style: context.style(
                      AmsText.display.copyWith(fontSize: 40, height: 1.15),
                      color: c.textOnNavStrong,
                    ),
                  ),
                  const SizedBox(height: AmsSpace.s16),
                  Text(
                    productName,
                    style: context.style(AmsText.body, color: c.textOnNav),
                  ),
                  const Spacer(flex: 2),
                ],
              ),
            ),
          ),
          Expanded(
            flex: 4,
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AmsSpace.s48),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 400),
                  child: _LoginForm(
                    title: 'Tizimga kirish',
                    subtitle: tagline,
                    density: AmsDensity.web,
                    demoHint: demoHint,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LoginForm extends StatelessWidget {
  const _LoginForm({
    required this.title,
    required this.subtitle,
    required this.density,
    this.demoHint,
  });

  final String title;
  final String subtitle;
  final AmsDensity density;
  final String? demoHint;

  @override
  Widget build(BuildContext context) {
    final step = context.select((LoginCubit c) => c.state.step);
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 200),
      child: switch (step) {
        LoginStep.phone => _PhoneStep(
          key: const ValueKey(LoginStep.phone),
          title: title,
          subtitle: subtitle,
          density: density,
          demoHint: demoHint,
        ),
        LoginStep.code => _CodeStep(
          key: const ValueKey(LoginStep.code),
          density: density,
          demoHint: demoHint,
        ),
      },
    );
  }
}

/// 1-qadam: telefon raqami.
class _PhoneStep extends StatefulWidget {
  const _PhoneStep({
    super.key,
    required this.title,
    required this.subtitle,
    required this.density,
    this.demoHint,
  });

  final String title;
  final String subtitle;
  final AmsDensity density;
  final String? demoHint;

  @override
  State<_PhoneStep> createState() => _PhoneStepState();
}

class _PhoneStepState extends State<_PhoneStep> {
  final _phone = TextEditingController();

  @override
  void dispose() {
    _phone.dispose();
    super.dispose();
  }

  void _submit() {
    TextInput.finishAutofillContext();
    context.read<LoginCubit>().requestCode(
      UzPhoneInputFormatter.digitsOf(_phone.text),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    return BlocBuilder<LoginCubit, LoginState>(
      builder: (context, state) => AutofillGroup(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(widget.title, style: context.style(AmsText.h1)),
            const SizedBox(height: AmsSpace.s8),
            Text(
              widget.subtitle,
              style: context.style(AmsText.body, color: c.textSecondary),
            ),
            const SizedBox(height: AmsSpace.s32),
            if (state.formError != null) ...[
              AmsAlert(
                tone: state.needsTelegramLink
                    ? AmsTone.warning
                    : AmsTone.danger,
                title: state.formError!,
                actionLabel: state.needsTelegramLink
                    ? 'Telegram botni ochish'
                    : null,
                onAction: state.needsTelegramLink ? TelegramBot.open : null,
              ),
              const SizedBox(height: AmsSpace.s20),
            ],
            AmsTextField(
              label: 'Telefon raqami',
              controller: _phone,
              hint: '90 123 45 67',
              helper: 'Akademiya tizimidagi raqamingiz',
              error: state.phoneError,
              density: widget.density,
              keyboardType: TextInputType.phone,
              textInputAction: TextInputAction.done,
              inputFormatters: [UzPhoneInputFormatter()],
              autofillHints: const [AutofillHints.telephoneNumber],
              onChanged: (_) => context.read<LoginCubit>().clearErrors(),
              onSubmitted: (_) => _submit(),
              prefixText: '+998 ',
            ),
            const SizedBox(height: AmsSpace.s24),
            AmsButton(
              label: 'Kod olish',
              onPressed: _submit,
              loading: state.submitting,
              expand: true,
              density: widget.density,
            ),
            const SizedBox(height: AmsSpace.s20),
            _TelegramNote(demo: widget.demoHint != null),
            if (widget.demoHint != null) ...[
              const SizedBox(height: AmsSpace.s20),
              AmsAlert(
                tone: AmsTone.accent,
                title: "Demo ma'lumot",
                body: widget.demoHint,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Kod qayerdan kelishi haqida izoh va botga havola.
class _TelegramNote extends StatelessWidget {
  const _TelegramNote({required this.demo});

  final bool demo;

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    return Container(
      padding: const EdgeInsets.all(AmsSpace.s16),
      decoration: BoxDecoration(
        color: c.bgSubtle,
        borderRadius: AmsRadius.all(AmsRadius.card),
        border: Border.all(color: c.borderDefault),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(LucideIcons.send, size: 18, color: c.brandPrimary),
          const SizedBox(width: AmsSpace.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  demo
                      ? "Demo rejimda Telegram kerak emas."
                      : 'Kirish kodi Telegram orqali keladi',
                  style: context.style(AmsText.bodySmallMedium),
                ),
                const SizedBox(height: AmsSpace.s4),
                Text(
                  demo
                      ? "Haqiqiy tizimda kod ${TelegramBot.handle} botiga keladi."
                      : 'Birinchi marta kirayotgan bo\'lsangiz, '
                            '${TelegramBot.handle} botini oching va '
                            'raqamingizni ulashing.',
                  style: context.style(AmsText.caption, color: c.textSecondary),
                ),
                if (!demo) ...[
                  const SizedBox(height: AmsSpace.s8),
                  AmsLinkButton(
                    label: 'Botni ochish',
                    onPressed: TelegramBot.open,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// 2-qadam: Telegram'dan kelgan kod.
class _CodeStep extends StatefulWidget {
  const _CodeStep({super.key, required this.density, this.demoHint});

  final AmsDensity density;
  final String? demoHint;

  @override
  State<_CodeStep> createState() => _CodeStepState();
}

class _CodeStepState extends State<_CodeStep> {
  final _code = TextEditingController();

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  void _submit() => context.read<LoginCubit>().verify(_code.text);

  void _onChanged(String value, int length) {
    final cubit = context.read<LoginCubit>()..clearErrors();
    // Oxirgi raqam kiritilishi bilan avtomatik tekshiriladi.
    if (value.length == length && !cubit.state.submitting) _submit();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    return BlocConsumer<LoginCubit, LoginState>(
      listenWhen: (a, b) => a.challenge != b.challenge,
      listener: (context, state) =>
          _code.clear(), // Yangi kod — eski matn o'chadi.
      builder: (context, state) {
        final challenge = state.challenge!;
        final where =
            challenge.recipientHint == null || challenge.recipientHint == 'demo'
            ? "Telegram'ingizga"
            : "Telegram'dagi ${challenge.recipientHint} ga";
        return AutofillGroup(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: context.read<LoginCubit>().changePhone,
                  icon: const Icon(LucideIcons.arrowLeft, size: 16),
                  label: const Text("Raqamni o'zgartirish"),
                  style: TextButton.styleFrom(
                    foregroundColor: c.textSecondary,
                    padding: EdgeInsets.zero,
                  ),
                ),
              ),
              const SizedBox(height: AmsSpace.s12),
              Text('Kodni kiriting', style: context.style(AmsText.h1)),
              const SizedBox(height: AmsSpace.s8),
              Text.rich(
                TextSpan(
                  children: [
                    TextSpan(text: '${challenge.codeLength} xonali kod '),
                    TextSpan(
                      text: challenge.phone.formatted,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: c.textPrimary,
                      ),
                    ),
                    TextSpan(text: " raqamiga bog'langan $where yuborildi."),
                  ],
                ),
                style: context.style(AmsText.body, color: c.textSecondary),
              ),
              const SizedBox(height: AmsSpace.s32),
              if (state.formError != null) ...[
                AmsAlert(tone: AmsTone.danger, title: state.formError!),
                const SizedBox(height: AmsSpace.s20),
              ],
              AmsTextField(
                label: 'Tasdiqlash kodi',
                controller: _code,
                hint: '• ' * challenge.codeLength,
                error: state.codeError,
                helper:
                    "Kod ${UzFormat.time(challenge.expiresAt.toLocal())} "
                    'gacha amal qiladi',
                density: widget.density,
                autofocus: true,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.done,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(challenge.codeLength),
                ],
                autofillHints: const [AutofillHints.oneTimeCode],
                onChanged: (v) => _onChanged(v, challenge.codeLength),
                onSubmitted: (_) => _submit(),
                prefixIcon: LucideIcons.keyRound,
              ),
              const SizedBox(height: AmsSpace.s24),
              AmsButton(
                label: 'Kirish',
                onPressed: _submit,
                loading: state.submitting,
                expand: true,
                density: widget.density,
              ),
              const SizedBox(height: AmsSpace.s16),
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: AmsSpace.s12,
                runSpacing: AmsSpace.s8,
                children: [
                  _ResendButton(resendAt: challenge.resendAt),
                  if (widget.demoHint == null)
                    AmsLinkButton(
                      label: "Telegram'ni ochish",
                      onPressed: TelegramBot.open,
                    ),
                ],
              ),
              if (widget.demoHint != null) ...[
                const SizedBox(height: AmsSpace.s24),
                const AmsAlert(
                  tone: AmsTone.accent,
                  title: "Demo ma'lumot",
                  body: 'Demo rejimda kod: ${DemoStore.loginCode}',
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

/// "Qayta yuborish (0:42)" — vaqt tugaguncha o'chiq.
class _ResendButton extends StatefulWidget {
  const _ResendButton({required this.resendAt});

  final DateTime resendAt;

  @override
  State<_ResendButton> createState() => _ResendButtonState();
}

class _ResendButtonState extends State<_ResendButton> {
  Timer? _timer;

  Duration get _left {
    final d = widget.resendAt.difference(GetIt.I<Clock>().now());
    return d.isNegative ? Duration.zero : d;
  }

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final left = _left;
    final submitting = context.select((LoginCubit c) => c.state.submitting);
    if (left > Duration.zero) {
      final s = left.inSeconds;
      return Text(
        "Qayta yuborish: ${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}",
        style: context.style(AmsText.caption, color: context.ams.textSecondary),
      );
    }
    return AmsLinkButton(
      label: 'Kodni qayta yuborish',
      onPressed: submitting ? null : context.read<LoginCubit>().resendCode,
    );
  }
}

/// Aipply Academy logotipi.
class AmsLogo extends StatelessWidget {
  const AmsLogo({super.key, this.onDark = false, this.showName = true});

  final bool onDark;
  final bool showName;

  @override
  Widget build(BuildContext context) {
    final c = context.ams;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: AmsColors.light.brandPrimary,
            borderRadius: AmsRadius.all(AmsRadius.control),
          ),
          child: const Icon(
            LucideIcons.chartColumn,
            size: 18,
            color: Colors.white,
          ),
        ),
        if (showName) ...[
          const SizedBox(width: AmsSpace.s12),
          Flexible(
            child: Text(
              'Aipply Academy',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.style(
                AmsText.h3,
                color: onDark ? c.textOnNavStrong : c.textPrimary,
              ),
            ),
          ),
        ],
      ],
    );
  }
}
