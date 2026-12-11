import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:gap/gap.dart';
import 'package:mask_text_input_formatter/mask_text_input_formatter.dart';
import 'package:dio/dio.dart';
import 'package:my_flutter_template/core/widgets/top_notification.dart';
import 'package:my_flutter_template/features/auth/presentation/page_args/auth_args.dart';

import '../../../../core/app_bloc/app_bloc.dart';
import '../../../../router/name_routes.dart';
import '../widgets/auth_flow_ui.dart';

class ResetCodeLocalization {
  static Map<String, Map<String, String>> translations = {
    'uz': {
      'resetPassword': 'Parolni tiklash',
      'resetPasswordTitle': 'Parolni tiklash',
      'resetPasswordDesc': 'Telefon raqamingizni kiriting va biz sizga tasdiqlash kodini yuboramiz',
      'phoneNumber': 'Telefon raqam',
      'sendCode': 'Kodni yuborish',
      'backToLogin': 'Tizimga kirishga qaytish',
      'phoneError': 'Telefon raqamini kiriting',
      'phoneIncomplete': 'Telefon raqam to\'liq emas',
      'smsSent': 'Telefon raqamga SMS kodi yuborildi. Kodni tasdiqlang.',
      'error': 'Xatolik yuz berdi',
      'serverError': 'Server xatosi',
      'internetError': 'Internet bilan bog\'liq muammo',
      'smsHint': 'Shu raqamga 5 xonali tasdiqlash kodi SMS orqali keladi',
    },
    'ru': {
      'resetPassword': 'Восстановить пароль',
      'resetPasswordTitle': 'Восстановление пароля',
      'resetPasswordDesc': 'Введите номер телефона и мы отправим вам код подтверждения',
      'phoneNumber': 'Номер телефона',
      'sendCode': 'Отправить код',
      'backToLogin': 'Вернуться к входу',
      'phoneError': 'Введите номер телефона',
      'phoneIncomplete': 'Номер телефона неполный',
      'smsSent': 'SMS код отправлен на номер телефона. Подтвердите код.',
      'error': 'Произошла ошибка',
      'serverError': 'Ошибка сервера',
      'internetError': 'Проблема с интернетом',
      'smsHint': 'На этот номер придёт SMS с 5-значным кодом подтверждения',
    },
  };

  static String get(String key, String locale) {
    return translations[locale]?[key] ?? translations['uz']![key]!;
  }
}

class ResetCodeNumberPage extends StatefulWidget {
  const ResetCodeNumberPage({super.key});

  @override
  State<ResetCodeNumberPage> createState() => _ResetCodeNumberPageState();
}

class _ResetCodeNumberPageState extends State<ResetCodeNumberPage> {
  late final TextEditingController phoneController;
  late final Dio _dio;
  late final MaskTextInputFormatter textInputFormatter;
  late final FocusNode _phoneFocusNode;

  String? _phoneError;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();

    phoneController = TextEditingController();
    _phoneFocusNode = FocusNode();

    textInputFormatter = MaskTextInputFormatter(
      mask: "(##) ###-##-##",
      filter: {"#": RegExp(r'[0-9]')},
    );

    _dio = Dio(BaseOptions(
      baseUrl: 'https://api.iqmath.uz/api/v1',
      connectTimeout: const Duration(seconds: 30),
      receiveTimeout: const Duration(seconds: 30),
    ));

    _phoneFocusNode.addListener(_onFocusChange);
  }

  void _onFocusChange() {
    if (!_phoneFocusNode.hasFocus) {
      _validatePhone();
    }
  }

  @override
  void dispose() {
    _phoneFocusNode.removeListener(_onFocusChange);
    _phoneFocusNode.dispose();
    phoneController.dispose();
    _dio.close();
    super.dispose();
  }

  void _validatePhone() {
    if (!mounted) return;

    final locale = context.read<AppBloc>().state.appLocale??'uz';
    setState(() {
      if (phoneController.text.isEmpty) {
        _phoneError = ResetCodeLocalization.get('phoneError', locale);
      } else if (phoneController.text.length < 14) {
        _phoneError = ResetCodeLocalization.get('phoneIncomplete', locale);
      } else {
        _phoneError = null;
      }
    });
  }

  bool _canProceed() {
    return phoneController.text.length >= 14;
  }

  Future<void> _sendResetCode(String phone, String locale) async {
    try {
      final response = await _dio.post(
        '/auth/student/forgot-password/',
        data: {'phone': phone},
      );

      debugPrint('Response: ${response.toString()}');

      if (response.statusCode == 200) {
        return;
      } else {
        throw Exception(
            response.data['error'] ??
                ResetCodeLocalization.get('error', locale)
        );
      }
    } on DioException catch (e) {
      debugPrint('DioException: ${e.response?.data}');

      if (e.response != null) {
        throw Exception(
            e.response?.data['error'] ??
                ResetCodeLocalization.get('serverError', locale)
        );
      } else {
        throw Exception(ResetCodeLocalization.get('internetError', locale));
      }
    } catch (e) {
      debugPrint('Error: $e');
      throw Exception(ResetCodeLocalization.get('error', locale));
    }
  }

  void _showErrorSnackBar(String message) {
    if (!mounted) return;

    TopNotification.showError(context, message: message);
  }

  Future<void> _handleSubmit() async {
    if (!_canProceed()) return;

    _validatePhone();
    if (_phoneError != null) return;

    final locale = context.read<AppBloc>().state.appLocale??'uz';
    final cleanPhone = phoneController.text.replaceAll(RegExp(r'[^\d]'), '');
    final fullPhone = '998$cleanPhone';

    setState(() {
      _isLoading = true;
    });

    try {
      await _sendResetCode(fullPhone, locale);

      if (!mounted) return;

      setState(() {
        _isLoading = false;
      });

      TopNotification.showSuccess(
        context,
        message: ResetCodeLocalization.get('smsSent', locale),
      );

      Navigator.pushNamed(
        context,
        Routes.otp,
        arguments: OtpPageArgs(
          phoneNumber: phoneController.text,
          reset: true,
        ),
      );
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
        final canProceed = _canProceed();

        return AuthFlowScaffold(
          step: 1,
          icon: Icons.lock_reset_rounded,
          title: ResetCodeLocalization.get('resetPasswordTitle', locale),
          subtitle: ResetCodeLocalization.get('resetPasswordDesc', locale),
          onBack: _isLoading ? () {} : null,
          children: [
            AuthFieldLabel(ResetCodeLocalization.get('phoneNumber', locale)),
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
              onChanged: (_) => setState(() => _phoneError = null),
            ),
            const Gap(14),
            AuthInfoNote(
              icon: Icons.sms_outlined,
              text: ResetCodeLocalization.get('smsHint', locale),
            ),
            const Gap(28),
            AuthPrimaryButton(
              label: ResetCodeLocalization.get('sendCode', locale),
              enabled: canProceed,
              loading: _isLoading,
              onPressed: _handleSubmit,
            ),
            const Gap(14),
            AuthBackLink(
              label: ResetCodeLocalization.get('backToLogin', locale),
              onTap: _isLoading ? null : () => Navigator.of(context).pop(),
            ),
          ],
        );
      },
    );
  }
}
