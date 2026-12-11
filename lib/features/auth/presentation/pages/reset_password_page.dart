import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:gap/gap.dart';
import 'package:mask_text_input_formatter/mask_text_input_formatter.dart';
import 'package:dio/dio.dart';
import 'package:my_flutter_template/features/auth/presentation/page_args/auth_page_localization.dart';

import '../../../../core/app_bloc/app_bloc.dart';
import '../../../../core/widgets/top_notification.dart';
import '../widgets/auth_flow_ui.dart';

class ResetPasswordPage extends StatefulWidget {
  final String? phoneNumber;

  const ResetPasswordPage({
    super.key,
    this.phoneNumber,
  });

  @override
  State<ResetPasswordPage> createState() => _ResetPasswordPageState();
}

class _ResetPasswordPageState extends State<ResetPasswordPage> {
  late final TextEditingController phoneController;
  late final TextEditingController newPasswordController;
  late final Dio _dio;
  late final MaskTextInputFormatter textInputFormatter;
  late final FocusNode _phoneFocusNode;
  late final FocusNode _passwordFocusNode;

  String? _phoneError;
  String? _passwordError;
  bool _isLoading = false;
  bool _obscurePassword = true;

  @override
  void initState() {
    super.initState();

    phoneController = TextEditingController();
    newPasswordController = TextEditingController();
    _phoneFocusNode = FocusNode();
    _passwordFocusNode = FocusNode();

    textInputFormatter = MaskTextInputFormatter(
      mask: "(##) ###-##-##",
      filter: {"#": RegExp(r'[0-9]')},
    );

    _dio = Dio(BaseOptions(
      baseUrl: 'https://api.iqmath.uz/api/v1',
      connectTimeout: const Duration(seconds: 30),
      receiveTimeout: const Duration(seconds: 30),
    ));

    if (widget.phoneNumber != null) {
      final cleanedPhone = widget.phoneNumber!
          .replaceAll('+998', '')
          .replaceAll(RegExp(r'[^\d]'), '');
      phoneController.text = textInputFormatter.maskText(cleanedPhone);
    }

    _phoneFocusNode.addListener(_onPhoneFocusChange);
    _passwordFocusNode.addListener(_onPasswordFocusChange);
  }

  void _onPhoneFocusChange() {
    if (!_phoneFocusNode.hasFocus) {
      _validatePhone();
    }
  }

  void _onPasswordFocusChange() {
    if (!_passwordFocusNode.hasFocus) {
      _validatePassword();
    }
  }

  @override
  void dispose() {
    _phoneFocusNode.removeListener(_onPhoneFocusChange);
    _passwordFocusNode.removeListener(_onPasswordFocusChange);

    phoneController.dispose();
    newPasswordController.dispose();
    _phoneFocusNode.dispose();
    _passwordFocusNode.dispose();
    _dio.close();

    super.dispose();
  }

  void _validatePhone() {
    if (!mounted) return;

    final locale = context.read<AppBloc>().state.appLocale??'uz';
    setState(() {
      if (phoneController.text.isEmpty) {
        _phoneError = ResetPasswordLocalization.get('phoneError', locale);
      } else if (phoneController.text.length < 14) {
        _phoneError = ResetPasswordLocalization.get('phoneIncomplete', locale);
      } else {
        _phoneError = null;
      }
    });
  }

  void _validatePassword() {
    if (!mounted) return;

    final locale = context.read<AppBloc>().state.appLocale??'uz';
    setState(() {
      if (newPasswordController.text.isEmpty) {
        _passwordError = ResetPasswordLocalization.get('passwordError', locale);
      } else if (newPasswordController.text.length < 6) {
        _passwordError = ResetPasswordLocalization.get('passwordShort', locale);
      } else {
        _passwordError = null;
      }
    });
  }

  bool _canProceed() {
    return phoneController.text.length >= 14 &&
        newPasswordController.text.length >= 6;
  }

  Future<String> _resetPassword(String phone, String newPassword, String locale) async {
    try {
      final response = await _dio.post(
        '/auth/student/reset-password/',
        data: {
          'phone': phone,
          'new_password': newPassword,
        },
      );

      if (response.statusCode == 200) {
        return response.data['message'] ??
            ResetPasswordLocalization.get('successMessage', locale);
      } else {
        throw Exception(
            response.data['message'] ??
                ResetPasswordLocalization.get('error', locale)
        );
      }
    } on DioException catch (e) {
      if (e.response != null) {
        throw Exception(
            e.response?.data['message'] ??
                ResetPasswordLocalization.get('serverError', locale)
        );
      } else {
        throw Exception(
            ResetPasswordLocalization.get('internetError', locale)
        );
      }
    } catch (e) {
      throw Exception(ResetPasswordLocalization.get('error', locale));
    }
  }

  void _showSuccessSnackBar(String message) {
    if (!mounted) return;

    TopNotification.showSuccess(context, message: message);
  }

  void _showErrorSnackBar(String message) {
    if (!mounted) return;

    TopNotification.showError(context, message: message);
  }

  Future<void> _handleSubmit() async {
    if (!_canProceed()) return;

    _validatePhone();
    _validatePassword();

    if (_phoneError != null || _passwordError != null) return;

    final locale = context.read<AppBloc>().state.appLocale??'uz';
    final cleanPhone = phoneController.text.replaceAll(RegExp(r'[^\d]'), '');
    final fullPhone = '998$cleanPhone';

    setState(() {
      _isLoading = true;
    });

    try {
      final message = await _resetPassword(
        fullPhone,
        newPasswordController.text,
        locale,
      );

      if (!mounted) return;

      setState(() {
        _isLoading = false;
      });

      _showSuccessSnackBar(message);

      await Future.delayed(const Duration(seconds: 2));

      if (!mounted) return;

      Navigator.of(context)
        ..pop()
        ..pop()
        ..pop();
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
      });

      _showErrorSnackBar(e.toString().replaceAll('Exception: ', ''));
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AppBloc, AppState>(
      builder: (context, appState) {
        final locale = appState.appLocale ?? 'uz';
        final ruleOk = newPasswordController.text.length >= 6;

        return AuthFlowScaffold(
          step: 3,
          icon: Icons.key_rounded,
          title: ResetPasswordLocalization.get('resetPasswordTitle', locale),
          subtitle: ResetPasswordLocalization.get('resetPasswordDesc', locale),
          onBack: _isLoading ? () {} : null,
          children: [
            AuthFieldLabel(ResetPasswordLocalization.get('phoneNumber', locale)),
            AuthFlowInput(
              controller: phoneController,
              focusNode: _phoneFocusNode,
              icon: Icons.phone_in_talk_rounded,
              keyboardType: TextInputType.phone,
              enabled: !_isLoading,
              prefixText: '+998 ',
              hint: '(00) 000-00-00',
              error: _phoneError,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                textInputFormatter,
              ],
              onChanged: (phone) {
                setState(() => _phoneError = null);
                if (phone.length == 14) _passwordFocusNode.requestFocus();
              },
            ),
            const Gap(20),
            AuthFieldLabel(ResetPasswordLocalization.get('newPassword', locale)),
            AuthFlowInput(
              controller: newPasswordController,
              focusNode: _passwordFocusNode,
              icon: Icons.lock_outline_rounded,
              obscureText: _obscurePassword,
              enabled: !_isLoading,
              hint: ResetPasswordLocalization.get('enterNewPassword', locale),
              error: _passwordError,
              suffix: IconButton(
                splashRadius: 22,
                icon: Icon(
                  _obscurePassword ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                  color: kAuthMuted,
                  size: 22,
                ),
                onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
              ),
              onChanged: (_) => setState(() => _passwordError = null),
            ),
            const Gap(12),
            // Parol talabi: bajarilganda yashil belgi
            Row(
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 20,
                  height: 20,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: ruleOk ? kAuthGreen : kAuthTrack,
                  ),
                  child: Icon(
                    Icons.check_rounded,
                    size: 14,
                    color: ruleOk ? Colors.white : const Color(0xFFA3A7AF),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  ResetPasswordLocalization.get('passwordRule', locale),
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: ruleOk ? kAuthGreen : kAuthMuted,
                  ),
                ),
              ],
            ),
            const Gap(28),
            AuthPrimaryButton(
              label: ResetPasswordLocalization.get('finish', locale),
              enabled: _canProceed(),
              loading: _isLoading,
              onPressed: _handleSubmit,
            ),
            const Gap(14),
            AuthBackLink(
              label: ResetPasswordLocalization.get('backToLogin', locale),
              onTap: _isLoading ? null : () => Navigator.of(context).pop(),
            ),
          ],
        );
      },
    );
  }
}
