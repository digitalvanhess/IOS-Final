import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/app_models.dart';
import '../providers/app_state.dart';
import '../theme/stipa_theme.dart';
import '../widgets/ui.dart';
import 'shop.dart';

/// Figma S1 (onboarding) + P0 (login) + S2 (validation error).
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _email = TextEditingController(text: 'ivan@narxoz.kz');
  final _pass = TextEditingController(text: 'stipa2026');
  bool _remember = true;
  bool _hide = true;
  String? _emailError;
  String? _passError;

  static final _emailRe = RegExp(r'^[\w.+-]+@[\w-]+\.[a-z]{2,}$');

  @override
  void dispose() {
    _email.dispose();
    _pass.dispose();
    super.dispose();
  }

  void _submit(Role role) {
    final e = _email.text.trim();
    setState(() {
      _emailError = !_emailRe.hasMatch(e)
          ? 'Неверный формат почты'
          : (!e.endsWith('narxoz.kz')
                ? 'Используй университетскую почту @narxoz.kz'
                : null);
      _passError = _pass.text.length < 8 ? 'Минимум 8 символов' : null;
    });
    if (_emailError != null || _passError != null) return;
    context.read<AppState>().login(role, mail: e, remember: _remember);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 32, 16, 24),
          children: [
            Row(
              children: [
                Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    color: c.accent,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                Text('stipa', style: St.title.copyWith(color: c.text)),
              ],
            ),
            const SizedBox(height: Sp.s24),
            Text('Вход в аккаунт', style: St.title.copyWith(color: c.text)),
            const SizedBox(height: 6),
            Text(
              'Деньги, учёба, спорт и еда в кампусе — в одном приложении',
              style: St.body.copyWith(color: c.text2),
            ),
            const SizedBox(height: Sp.s24),
            _Field(
              label: 'Почта',
              controller: _email,
              icon: Icons.mail_outline_rounded,
              error: _emailError,
              helper: 'Используй университетскую почту',
              keyboard: TextInputType.emailAddress,
              fieldKey: const Key('login-email'),
            ),
            const SizedBox(height: Sp.s16),
            _Field(
              label: 'Пароль',
              controller: _pass,
              icon: Icons.lock_outline_rounded,
              error: _passError,
              helper: 'Минимум 8 символов',
              obscure: _hide,
              fieldKey: const Key('login-pass'),
              suffix: IconButton(
                tooltip: _hide ? 'Показать пароль' : 'Скрыть пароль',
                icon: Icon(
                  _hide
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  color: c.text2,
                ),
                onPressed: () => setState(() => _hide = !_hide),
              ),
            ),
            const SizedBox(height: Sp.s12),
            GestureDetector(
              onTap: () => setState(() => _remember = !_remember),
              child: Row(
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      color: _remember ? c.accent : c.surface,
                      borderRadius: BorderRadius.circular(7),
                      border: Border.all(
                        color: _remember ? c.accent : c.line,
                        width: 1.5,
                      ),
                    ),
                    child: _remember
                        ? Icon(Icons.check_rounded, size: 16, color: c.onAccent)
                        : null,
                  ),
                  const SizedBox(width: 12),
                  Text(
                    'Запомнить меня',
                    style: St.body.copyWith(color: c.text),
                  ),
                ],
              ),
            ),
            const SizedBox(height: Sp.s24),
            SButton(
              'Войти как студент',
              key: const Key('login-student'),
              onTap: () => _submit(Role.student),
            ),
            const SizedBox(height: Sp.s12),
            SButton(
              'Войти как сотрудник кафетерия',
              key: const Key('login-vendor'),
              style: BtnStyle.secondary,
              onTap: () => _submit(Role.vendor),
            ),
            const SizedBox(height: Sp.s12),
            SButton(
              'Войти как администратор',
              key: const Key('login-admin'),
              style: BtnStyle.secondary,
              onTap: () => _submit(Role.admin),
            ),
            const SizedBox(height: Sp.s20),
            Center(
              child: TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const CafeteriaScreen(guest: true),
                  ),
                ),
                child: Text(
                  'Посмотреть меню кафетерия без входа →',
                  style: St.label.copyWith(color: c.accentText),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Figma "Input": Default / Focus (lime 2px) / Error / Disabled.
class _Field extends StatefulWidget {
  final String label;
  final TextEditingController controller;
  final IconData icon;
  final String? error;
  final String helper;
  final bool obscure;
  final Widget? suffix;
  final TextInputType? keyboard;
  final Key? fieldKey;

  const _Field({
    required this.label,
    required this.controller,
    required this.icon,
    required this.helper,
    this.error,
    this.obscure = false,
    this.suffix,
    this.keyboard,
    this.fieldKey,
  });

  @override
  State<_Field> createState() => _FieldState();
}

class _FieldState extends State<_Field> {
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _focus.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final err = widget.error != null;
    final border = err ? c.error : (_focus.hasFocus ? c.accent : c.line);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(widget.label, style: St.label.copyWith(color: c.text2)),
        const SizedBox(height: 8),
        AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          height: 52,
          padding: const EdgeInsets.only(left: 16, right: 4),
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: BorderRadius.circular(Rd.sm),
            border: Border.all(
              color: border,
              width: _focus.hasFocus || err ? 2 : 1,
            ),
          ),
          child: Row(
            children: [
              Icon(widget.icon, color: err ? c.error : c.text2, size: 20),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  key: widget.fieldKey,
                  controller: widget.controller,
                  focusNode: _focus,
                  obscureText: widget.obscure,
                  keyboardType: widget.keyboard,
                  style: St.body.copyWith(color: c.text),
                  decoration: const InputDecoration(
                    border: InputBorder.none,
                    isCollapsed: true,
                  ),
                ),
              ),
              if (err)
                Icon(Icons.error_outline_rounded, color: c.error, size: 20),
              if (widget.suffix != null) widget.suffix!,
            ],
          ),
        ),
        const SizedBox(height: 6),
        Text(
          widget.error ?? widget.helper,
          style: St.caption.copyWith(color: err ? c.error : c.text2),
        ),
      ],
    );
  }
}
