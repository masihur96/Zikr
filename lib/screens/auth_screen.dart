import 'package:flutter/material.dart';

import '../state/zikr_controller.dart';
import '../theme/app_theme.dart';

enum _AuthMode { login, register, forgot }

/// Onboarding & Local Profile Authentication screen matching kaziazim.com/zikr.
class AuthScreen extends StatefulWidget {
  const AuthScreen({
    super.key,
    required this.controller,
    this.isModal = false,
  });

  final ZikrController controller;
  final bool isModal;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  _AuthMode _mode = _AuthMode.login;
  bool _obscurePassword = true;
  String? _statusMessage;

  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _submitLogin() async {
    final err = await widget.controller.loginLocalProfile(
      email: _emailCtrl.text,
      password: _passwordCtrl.text,
    );
    if (!mounted) return;
    if (err != null) {
      setState(() => _statusMessage = err);
    } else if (widget.isModal) {
      Navigator.of(context).pop();
    }
  }

  Future<void> _submitRegister() async {
    final err = await widget.controller.registerLocalProfile(
      name: _nameCtrl.text,
      email: _emailCtrl.text,
      password: _passwordCtrl.text,
    );
    if (!mounted) return;
    if (err != null) {
      setState(() => _statusMessage = err);
    } else if (widget.isModal) {
      Navigator.of(context).pop();
    }
  }

  void _submitForgot() {
    final email = _emailCtrl.text.trim();
    if (email.isEmpty || !email.contains('@')) {
      setState(
        () => _statusMessage = widget.controller.isEnglish
            ? 'Enter a valid email'
            : 'সঠিক ইমেইল লিখুন',
      );
      return;
    }
    setState(() {
      _statusMessage = widget.controller.isEnglish
          ? 'This offline app does not send reset emails — feel free to create a new local account.'
          : 'অফলাইন অ্যাপে পাসওয়ার্ড রিসেট ইমেইল পাঠানো যায় না — চাইলে নতুন অ্যাকাউন্ট খুলতে পারেন।';
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.zikrColors;
    final ctrl = widget.controller;
    final s = ctrl.tr;
    return Scaffold(
      backgroundColor: colors.outerBg,
      body: SafeArea(
        child: Center(
          child: Container(
            constraints: const BoxConstraints(maxWidth: 430),
            color: colors.bg,
            child: Column(
              children: [
                if (widget.isModal)
                  Align(
                    alignment: Alignment.centerRight,
                    child: Padding(
                      padding: const EdgeInsets.only(top: 10, right: 12),
                      child: IconButton(
                        onPressed: () => Navigator.of(context).pop(),
                        icon: Icon(Icons.close_rounded, color: colors.textMuted),
                      ),
                    ),
                  ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(22, 24, 22, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Brand header
                        Center(
                          child: Container(
                            width: 64,
                            height: 64,
                            decoration: BoxDecoration(
                              color: colors.accent,
                              shape: BoxShape.circle,
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              'ذِكر',
                              style: TextStyle(
                                fontFamily: kFontArabic,
                                fontSize: 26,
                                fontWeight: FontWeight.w700,
                                color: colors.accentText,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Zikr',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w700,
                            color: colors.text,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          s.authSubtitle,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13.5,
                            color: colors.textMuted,
                          ),
                        ),
                        const SizedBox(height: 22),

                        if (_mode != _AuthMode.forgot)
                          Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: colors.surface,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Row(
                              children: [
                                _AuthTabButton(
                                  label: s.loginTab,
                                  selected: _mode == _AuthMode.login,
                                  onTap: () => setState(() {
                                    _mode = _AuthMode.login;
                                    _statusMessage = null;
                                  }),
                                ),
                                _AuthTabButton(
                                  label: s.signupTab,
                                  selected: _mode == _AuthMode.register,
                                  onTap: () => setState(() {
                                    _mode = _AuthMode.register;
                                    _statusMessage = null;
                                  }),
                                ),
                              ],
                            ),
                          ),

                        const SizedBox(height: 18),

                        if (_mode == _AuthMode.register) ...[
                          Text(
                            s.yourNameLabel,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: colors.text,
                            ),
                          ),
                          const SizedBox(height: 6),
                          TextField(
                            controller: _nameCtrl,
                            decoration: InputDecoration(
                              hintText: ctrl.isEnglish
                                  ? 'e.g. Kazi Azim'
                                  : 'যেমন: কাজী আজিম',
                            ),
                          ),
                          const SizedBox(height: 12),
                        ],

                        Text(
                          _mode == _AuthMode.forgot
                              ? s.yourEmailLabel
                              : s.emailLabel,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: colors.text,
                          ),
                        ),
                        const SizedBox(height: 6),
                        TextField(
                          controller: _emailCtrl,
                          keyboardType: TextInputType.emailAddress,
                          decoration: const InputDecoration(
                            hintText: 'you@example.com',
                          ),
                        ),

                        if (_mode != _AuthMode.forgot) ...[
                          const SizedBox(height: 12),
                          Text(
                            s.passwordLabel,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: colors.text,
                            ),
                          ),
                          const SizedBox(height: 6),
                          TextField(
                            controller: _passwordCtrl,
                            obscureText: _obscurePassword,
                            decoration: InputDecoration(
                              hintText: _mode == _AuthMode.register
                                  ? s.passwordHintNew
                                  : s.passwordHintExisting,
                              suffixIcon: IconButton(
                                tooltip: ctrl.isEnglish
                                    ? 'Toggle password visibility'
                                    : 'পাসওয়ার্ড দেখুন বা লুকান',
                                onPressed: () => setState(
                                  () => _obscurePassword = !_obscurePassword,
                                ),
                                icon: Icon(
                                  _obscurePassword
                                      ? Icons.visibility_outlined
                                      : Icons.visibility_off_outlined,
                                  size: 20,
                                  color: colors.textMuted,
                                ),
                              ),
                            ),
                          ),
                        ],

                        if (_mode == _AuthMode.login) ...[
                          const SizedBox(height: 6),
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton(
                              onPressed: () => setState(() {
                                _mode = _AuthMode.forgot;
                                _statusMessage = null;
                              }),
                              child: Text(
                                s.forgotPasswordBtn,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: colors.textMuted,
                                ),
                              ),
                            ),
                          ),
                        ] else
                          const SizedBox(height: 14),

                        if (_statusMessage != null) ...[
                          Container(
                            padding: const EdgeInsets.all(10),
                            margin: const EdgeInsets.only(bottom: 12),
                            decoration: BoxDecoration(
                              color: colors.surface,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: colors.border),
                            ),
                            child: Text(
                              _statusMessage!,
                              style: TextStyle(
                                fontSize: 12.5,
                                color: colors.text,
                              ),
                            ),
                          ),
                        ],

                        FilledButton(
                          onPressed: () {
                            if (_mode == _AuthMode.login) {
                              _submitLogin();
                            } else if (_mode == _AuthMode.register) {
                              _submitRegister();
                            } else {
                              _submitForgot();
                            }
                          },
                          style: FilledButton.styleFrom(
                            backgroundColor: colors.accent,
                            foregroundColor: colors.accentText,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: Text(
                            _mode == _AuthMode.login
                                ? s.loginBtn
                                : _mode == _AuthMode.register
                                    ? s.createAccountBtn
                                    : s.sendResetBtn,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),

                        if (_mode == _AuthMode.forgot) ...[
                          const SizedBox(height: 8),
                          TextButton(
                            onPressed: () => setState(() {
                              _mode = _AuthMode.login;
                              _statusMessage = null;
                            }),
                            child: Text(
                              s.backToLoginBtn,
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                                color: colors.text,
                              ),
                            ),
                          ),
                        ],

                        if (!widget.isModal) ...[
                          const SizedBox(height: 18),
                          Row(
                            children: [
                              Expanded(child: Divider(color: colors.divider)),
                              Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 12),
                                child: Text(
                                  s.orLabel,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: colors.textSubtle,
                                  ),
                                ),
                              ),
                              Expanded(child: Divider(color: colors.divider)),
                            ],
                          ),
                          const SizedBox(height: 16),
                          OutlinedButton(
                            onPressed: widget.controller.continueAsGuest,
                            style: OutlinedButton.styleFrom(
                              foregroundColor: colors.text,
                              side: BorderSide(color: colors.borderStrong),
                              padding: const EdgeInsets.symmetric(vertical: 13),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            child: Text(
                              s.continueGuestBtn,
                              style: const TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            s.guestFooterNote,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 12,
                              height: 1.45,
                              color: colors.textSubtle,
                            ),
                          ),
                        ],
                        const SizedBox(height: 28),
                        Text(
                          'Developed by Kazi Azim',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 12,
                            color: colors.textSubtle,
                          ),
                        ),
                      ],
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
}

class _AuthTabButton extends StatelessWidget {
  const _AuthTabButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.zikrColors;
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: selected ? colors.bg : Colors.transparent,
            borderRadius: BorderRadius.circular(11),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
              color: selected ? colors.text : colors.textMuted,
            ),
          ),
        ),
      ),
    );
  }
}
