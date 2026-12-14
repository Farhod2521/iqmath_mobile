import 'package:my_flutter_template/features/auth/presentation/page_args/auth_page_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:gap/gap.dart';
import 'package:flutter/services.dart';
import '../widgets/uz_phone_formatter.dart';
import '../../../../core/app_bloc/app_bloc.dart';
import '../../../../core/device/device_widgets.dart';
import '../../../../core/local_source/local_source.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/widgets/custom_loading_indicator.dart';
import '../../../../core/widgets/top_notification.dart';
import '../../../../injector_container.dart';
import '../../../../router/name_routes.dart';
import '../bloc/auth_bloc.dart';
import '../mixins/auth_page_mixin.dart';
import '../page_args/auth_args.dart';

/// Auth sahifa ranglari — qora sarlavha + har doim oq forma (qorong'i rejimda ham)
const Color _kPrimary = AppPalette.accent;
const Color _kInk = AppPalette.ink;
const Color _kMuted = AppPalette.muted;
const Color _kFieldFill = Color(0xFFF1F1F4);
const Color _kBorder = Color(0xFFEDEDF0);
const Color _kScaffold = Colors.white;
const Color _kSoftBlue = Color(0xFFFFEEE6);
const Color _kTrack = Color(0xFFE8E8EC);
const Color _kError = Color(0xFFDC3545);

class AuthPage extends StatefulWidget {
  final AuthPageArgs? args;

  const AuthPage({
    super.key,
    required this.args,
  });

  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> with AuthPageMixin {
  late final TextEditingController phoneController;
  late final TextEditingController passwordController;
  late final TextEditingController fullNameController;

  final textInputFormatter = UzPhoneFormatter();

  String selectedAuthType = 'login';
  String? selectedRole;
  int? selectedGrade;
  bool _obscurePassword = true;
  bool _deviceSheetOpen = false;
  bool _rememberMe = false;
  String? _phoneError;
  String? _passwordError;
  String? _nameError;

  final FocusNode _phoneFocusNode = FocusNode();
  final FocusNode _passwordFocusNode = FocusNode();
  final FocusNode _nameFocusNode = FocusNode();

  List<String> getRoles(String locale) {
    return [
      AuthPageLocalization.get('student', locale),
      AuthPageLocalization.get('teacher', locale),
      AuthPageLocalization.get('parent', locale),
    ];
  }

  final List<int> grades = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11];

  @override
  void initState() {
    phoneController = TextEditingController();
    passwordController = TextEditingController();
    fullNameController = TextEditingController();
    setPhonePassword();
    super.initState();

    // Bu qurilma boshqa qurilmadan "Qurilmalar" bo'limi orqali chiqarib
    // yuborilgan bo'lsa — sababini bir marta ko'rsatamiz
    final localSource = sl<LocalSource>();
    if (localSource.getDeviceRevoked()) {
      localSource.setDeviceRevoked(false);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        TopNotification.showError(
          context,
          message: DeviceTexts.get(
              context.read<AppBloc>().state.appLocale, 'revoked'),
        );
      });
    }

    _phoneFocusNode.addListener(() {
      if (!_phoneFocusNode.hasFocus) {
        _validatePhone();
      }
      setState(() {});
    });
    _passwordFocusNode.addListener(() {
      if (!_passwordFocusNode.hasFocus) {
        _validatePassword();
      }
      setState(() {});
    });
    _nameFocusNode.addListener(() {
      if (!_nameFocusNode.hasFocus) {
        _validateName();
      }
      setState(() {});
    });
  }

  Future<void> setPhonePassword() async {
    final localSource = sl<LocalSource>();
    // Saqlangan raqam turli ko'rinishda bo'lishi mumkin ("900651401",
    // "998900651401", "(90) 065-14-01") — maydon niqobiga keltiramiz,
    // aks holda "Tizimga kirish" tugmasi o'chiq qolardi.
    phoneController.text = UzPhoneFormatter.format(localSource.getPhoneNumber());
    passwordController.text = localSource.getUserPassword() ?? '';
  }

  @override
  void dispose() {
    phoneController.dispose();
    passwordController.dispose();
    fullNameController.dispose();
    _phoneFocusNode.dispose();
    _passwordFocusNode.dispose();
    _nameFocusNode.dispose();
    super.dispose();
  }

  void _validatePhone() {
    final locale = context.read<AppBloc>().state.appLocale ?? 'uz';
    setState(() {
      if (phoneController.text.isEmpty) {
        _phoneError = AuthPageLocalization.get('phoneError', locale);
      } else if (phoneController.text.length < 14) {
        _phoneError = AuthPageLocalization.get('phoneIncomplete', locale);
      } else {
        _phoneError = null;
      }
    });
  }

  void _validatePassword() {
    final locale = context.read<AppBloc>().state.appLocale ?? 'uz';
    setState(() {
      if (passwordController.text.isEmpty) {
        _passwordError = AuthPageLocalization.get('passwordError', locale);
      } else if (passwordController.text.length < 4) {
        _passwordError = AuthPageLocalization.get('passwordShort', locale);
      } else {
        _passwordError = null;
      }
    });
  }

  void _validateName() {
    final locale = context.read<AppBloc>().state.appLocale ?? 'uz';
    setState(() {
      if (fullNameController.text.isEmpty) {
        _nameError = AuthPageLocalization.get('nameError', locale);
      } else {
        _nameError = null;
      }
    });
  }

  void _handleSubmit() {
    FocusScope.of(context).unfocus();
    if (selectedAuthType == 'login') {
      context.read<AuthBloc>().add(
            AuthLoginEvent(
              phoneNumber: phoneController.text,
              // Nusxa olinganda qo'shilib qoladigan bo'sh joylar
              password: passwordController.text.trim(),
            ),
          );
    } else {
      if (getRoleKey(selectedRole ?? '') == 'tutor') {
        TopNotification.showError(
          context,
          message: AuthPageLocalization.get(
              'roleError', context.read<AppBloc>().state.appLocale ?? 'uz'),
        );
      } else {
        context.read<AuthBloc>().add(
              AuthRegisterEvent(
                fullName: fullNameController.text,
                phone: phoneController.text,
                role: getRoleKey(selectedRole ?? ''),
                className: selectedGrade.toString(),
                referralCode: passwordController.text,
                lang: (context.read<AppBloc>().state.appLocale != 'en'
                        ? context.read<AppBloc>().state.appLocale
                        : 'uz') ??
                    'uz',
              ),
            );
      }
    }
  }

  String getRoleKey(String role) {
    if (role == 'O\'qituvchi' || role == 'Учитель') return 'tutor';
    if (role == 'Ota-ona' || role == 'Родитель') return 'parent';
    if (role == 'O\'quvchi' || role == 'Ученик') return 'student';
    return '';
  }

  bool _canProceed() {
    if (selectedAuthType == 'login') {
      return phoneController.text.length >= 14 &&
          passwordController.text.length >= 4;
    } else {
      bool basicValidation = fullNameController.text.isNotEmpty &&
          phoneController.text.length >= 14 &&
          selectedRole != null;

      final locale = context.read<AppBloc>().state.appLocale ?? 'uz';
      final studentText = AuthPageLocalization.get('student', locale);

      if (selectedRole == studentText) {
        return basicValidation && selectedGrade != null;
      }

      return basicValidation;
    }
  }

  void _showRoleBottomSheet(String locale) {
    final roles = getRoles(locale);

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (BuildContext context) {
        return Container(
          decoration: BoxDecoration(
            color: _kScaffold,
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(24),
              topRight: Radius.circular(24),
            ),
          ),
          padding: EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: _kTrack,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Gap(20),
              Text(
                AuthPageLocalization.get('selectRole', locale),
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: _kInk,
                ),
              ),
              Gap(16),
              ...roles.map((role) => GestureDetector(
                    onTap: () {
                      setState(() {
                        selectedRole = role;
                        final studentText =
                            AuthPageLocalization.get('student', locale);
                        if (role != studentText) {
                          selectedGrade = null;
                        }
                      });
                      Navigator.pop(context);
                    },
                    child: Container(
                      width: double.infinity,
                      padding: EdgeInsets.symmetric(
                          vertical: 16, horizontal: 16),
                      margin: EdgeInsets.only(bottom: 8),
                      decoration: BoxDecoration(
                        color: selectedRole == role ? _kSoftBlue : _kFieldFill,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: selectedRole == role ? _kPrimary : _kBorder,
                          width: 1,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            _getRoleIcon(role),
                            color: selectedRole == role ? _kPrimary : _kMuted,
                            size: 20,
                          ),
                          Gap(12),
                          Text(
                            role,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w500,
                              color: selectedRole == role ? _kPrimary : _kInk,
                            ),
                          ),
                          Spacer(),
                          if (selectedRole == role)
                            Icon(
                              Icons.check,
                              color: _kPrimary,
                              size: 20,
                            ),
                        ],
                      ),
                    ),
                  )),
              Gap(20),
            ],
          ),
        );
      },
    );
  }

  void _showGradeBottomSheet(String locale) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (BuildContext context) {
        return Container(
          decoration: BoxDecoration(
            color: _kScaffold,
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(24),
              topRight: Radius.circular(24),
            ),
          ),
          padding: EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: _kTrack,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Gap(20),
              Text(
                AuthPageLocalization.get('selectClass', locale),
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: _kInk,
                ),
              ),
              Gap(16),
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    children: grades
                        .map((grade) => GestureDetector(
                              onTap: () {
                                setState(() {
                                  selectedGrade = grade;
                                });
                                Navigator.pop(context);
                              },
                              child: Container(
                                width: double.infinity,
                                padding: EdgeInsets.symmetric(
                                    vertical: 16, horizontal: 16),
                                margin: EdgeInsets.only(bottom: 8),
                                decoration: BoxDecoration(
                                  color: selectedGrade == grade
                                      ? _kSoftBlue
                                      : _kFieldFill,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: selectedGrade == grade
                                        ? _kPrimary
                                        : _kBorder,
                                    width: 1,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.school_outlined,
                                      color: selectedGrade == grade
                                          ? _kPrimary
                                          : _kMuted,
                                      size: 20,
                                    ),
                                    Gap(12),
                                    Text(
                                      locale == 'ru'
                                          ? '$grade класс'
                                          : '$grade-sinf',
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w500,
                                        color: selectedGrade == grade
                                            ? _kPrimary
                                            : _kInk,
                                      ),
                                    ),
                                    Spacer(),
                                    if (selectedGrade == grade)
                                      Icon(
                                        Icons.check,
                                        color: _kPrimary,
                                        size: 20,
                                      ),
                                  ],
                                ),
                              ),
                            ))
                        .toList(),
                  ),
                ),
              ),
              Gap(20),
            ],
          ),
        );
      },
    );
  }

  IconData _getRoleIcon(String role) {
    if (role == 'O\'qituvchi' || role == 'Учитель') {
      return Icons.school_outlined;
    } else if (role == 'Ota-ona' || role == 'Родитель') {
      return Icons.family_restroom_outlined;
    } else {
      return Icons.person_outline;
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AppBloc, AppState>(
      builder: (context, appState) {
        final locale = appState.appLocale ?? 'uz';

        return BlocListener<AuthBloc, AuthState>(
          listener: (context, state) {
            // 2 ta qurilma chegarasi — qurilmani tanlash oynasi (ochiq bo'lsa
            // uning o'zi yangi ro'yxatni oladi)
            if (state.stateStatus.isDeviceLimit &&
                state.deviceLimit != null &&
                !_deviceSheetOpen) {
              _deviceSheetOpen = true;
              DeviceLimitSheet.show(
                context,
                bloc: context.read<AuthBloc>(),
                info: state.deviceLimit!,
                phoneNumber: phoneController.text,
                password: passwordController.text,
                locale: locale,
              ).whenComplete(() => _deviceSheetOpen = false);
            }
            if (state.stateStatus.isSuccess) {
              TopNotification.showSuccess(
                context,
                message: AuthPageLocalization.get('successLogin', locale),
              );
              if (state.role == 'student') {
                Navigator.pushNamedAndRemoveUntil(
                  context,
                  Routes.main,
                  (route) => false,
                );
              } else if (state.role == 'parent') {
                Navigator.pushNamedAndRemoveUntil(
                  context,
                  Routes.mainParent,
                  (route) => false,
                );
              } else if (state.role == 'tutor') {
                Navigator.pushNamedAndRemoveUntil(
                  context,
                  Routes.mainTeacher,
                  (route) => false,
                );
              } else {
                TopNotification.showSuccess(
                  context,
                  message:
                      '${AuthPageLocalization.get('roleError', locale)} ${state.role}',
                );
              }
            }
            if (state.stateStatus.isError) {
              TopNotification.showError(
                context,
                message: state.errorMessage?.message ??
                    AuthPageLocalization.get('error', locale),
              );
            }
            if (state.registerStatus.isSuccess) {
              TopNotification.showSuccess(
                context,
                message: AuthPageLocalization.get('smsSent', locale),
              );
              Navigator.pushNamed(
                context,
                Routes.otp,
                arguments: OtpPageArgs(
                  phoneNumber: phoneController.text,
                  reset: false,
                ),
              );
            }
            if (state.registerStatus.isError) {
              TopNotification.showError(
                context,
                message: state.errorMessage?.message ??
                    AuthPageLocalization.get('error', locale),
              );
            }
          },
          child: AnnotatedRegion<SystemUiOverlayStyle>(
            value: SystemUiOverlayStyle(
              statusBarColor: Colors.transparent,
              statusBarIconBrightness: Brightness.light,
              statusBarBrightness: Brightness.dark,
            ),
            child: Scaffold(
              backgroundColor: _kScaffold,
              resizeToAvoidBottomInset: true,
              body: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => FocusScope.of(context).unfocus(),
                child: SingleChildScrollView(
                  physics: ClampingScrollPhysics(),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildHero(locale),
                      Transform.translate(
                        offset: Offset(0, -28),
                        child: Column(
                          children: [
                            _buildAuthCard(locale),
                            Gap(24),
                            _buildProtectedBadge(locale),
                            Gap(24 + MediaQuery.of(context).padding.bottom),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  // ---------------------------------------------------------------------------
  // Hero — BACKGROUND.png ustida logo va sarlavha
  // ---------------------------------------------------------------------------
  Widget _buildHero(String locale) {
    final width = MediaQuery.of(context).size.width;
    final topPadding = MediaQuery.of(context).padding.top;
    final bodyHeight = (width * 0.76).clamp(270.0, 350.0);
    final heroHeight = bodyHeight + topPadding;

    // "sizning\nkelajagingiz\nuchun!" — oxirgi qator oq, qolgani to'q sariq
    final highlight = AuthPageLocalization.get('heroTitleHighlight', locale);
    final cut = highlight.lastIndexOf('\n');
    final orangePart = cut > 0 ? highlight.substring(0, cut + 1) : highlight;
    final whitePart = cut > 0 ? highlight.substring(cut + 1) : '';

    final t = topPadding;
    return SizedBox(
      height: heroHeight,
      width: double.infinity,
      child: ColoredBox(
        // Fon rasmining qora rangi bilan bir xil — chegara ko'rinmasin
        color: const Color(0xFF04050C),
        child: Stack(
          clipBehavior: Clip.hardEdge,
          children: [
            // Fon rasmi: yoy, matematik belgilar va "iQ" kitobi
            // (o'ngga joylangan, chap cheti fonga yumshoq qo'shilib ketadi)
            Positioned(
              right: 0,
              bottom: 14,
              width: width * 0.86,
              child: ShaderMask(
                blendMode: BlendMode.dstIn,
                shaderCallback: (rect) => const LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  colors: [Colors.transparent, Colors.black],
                  stops: [0.0, 0.3],
                ).createShader(rect),
                child: ShaderMask(
                  blendMode: BlendMode.dstIn,
                  shaderCallback: (rect) => const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.transparent, Colors.black],
                    stops: [0.0, 0.12],
                  ).createShader(rect),
                  child: Image.asset(
                    'assets/images/login_hero_bg.webp',
                    fit: BoxFit.fitWidth,
                  ),
                ),
              ),
            ),
            // Logo va sarlavha
            Positioned(
              left: 24,
              top: t + bodyHeight * 0.12,
              width: width * 0.56,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: AppPalette.accent,
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: const Text(
                          'iQ',
                          style: TextStyle(
                            fontSize: 19,
                            height: 1,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                            letterSpacing: -0.5,
                          ),
                        ),
                      ),
                      const Gap(10),
                      const Text(
                        'MATH',
                        style: TextStyle(
                          fontSize: 28,
                          height: 1.1,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                          letterSpacing: -0.3,
                        ),
                      ),
                    ],
                  ),
                  const Gap(14),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: RichText(
                      text: TextSpan(
                        style: const TextStyle(
                          fontSize: 29,
                          height: 1.14,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -0.5,
                        ),
                        children: [
                          TextSpan(
                            text: AuthPageLocalization.get(
                                    'heroTitlePrefix', locale)
                                .trimRight(),
                            style: const TextStyle(color: Colors.white),
                          ),
                          const TextSpan(text: '\n'),
                          TextSpan(
                            text: orangePart,
                            style: const TextStyle(color: AppPalette.accent),
                          ),
                          TextSpan(
                            text: whitePart,
                            style: const TextStyle(color: Colors.white),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Asosiy oq karta: tab + inputlar + tugma
  // ---------------------------------------------------------------------------
  Widget _buildAuthCard(String locale) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(20, 24, 20, 24),
      decoration: BoxDecoration(
        color: _kScaffold,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(28),
          topRight: Radius.circular(28),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildTabs(locale),
          Gap(22),
          if (selectedAuthType == 'register') ...[
                  _fieldLabel(AuthPageLocalization.get('fullName', locale)),
                  Gap(8),
                  _iconField(
                    icon: Icons.person_outline,
                    hasError: _nameError != null,
                    isFocused: _nameFocusNode.hasFocus,
                    child: TextField(
                      controller: fullNameController,
                      focusNode: _nameFocusNode,
                      style: _inputTextStyle,
                      cursorColor: _kPrimary,
                      cursorWidth: 1.6,
                      cursorRadius: Radius.circular(2),
                      decoration: _innerDecoration(
                        AuthPageLocalization.get('enterName', locale),
                      ),
                      onChanged: (name) {
                        setState(() {
                          _nameError = null;
                        });
                      },
                    ),
                  ),
                  _helperOrError(error: _nameError),
                  Gap(18),
                ],
                _fieldLabel(AuthPageLocalization.get('phoneNumber', locale)),
                Gap(8),
                _iconField(
                  icon: Icons.phone_in_talk_outlined,
                  hasError: _phoneError != null,
                  isFocused: _phoneFocusNode.hasFocus,
                  child: TextField(
                    controller: phoneController,
                    focusNode: _phoneFocusNode,
                    keyboardType: TextInputType.phone,
                    style: _inputTextStyle,
                    cursorColor: _kPrimary,
                    cursorWidth: 1.6,
                    cursorRadius: Radius.circular(2),
                    decoration: _innerDecoration("(__) ___-__-__").copyWith(
                      prefixText: "+998 ",
                      prefixStyle: _inputTextStyle,
                    ),
                    inputFormatters: [textInputFormatter],
                    onChanged: (phone) {
                      setState(() {
                        _phoneError = null;
                      });
                      // "998..." bilan boshlansa — foydalanuvchi raqamni davlat
                      // kodi bilan to'liq yozayotgan bo'lishi mumkin
                      // (+998 90 065 14 01). Parolga sakrab ketsak, raqamning
                      // qolgan qismi parolga tushib, login "noto'g'ri" bo'lardi.
                      // Davom etsa, UzPhoneFormatter 998 ni o'zi olib tashlaydi.
                      final digits = phone.replaceAll(RegExp(r'\D'), '');
                      if (phone.length == 14 &&
                          !digits.startsWith('998') &&
                          selectedAuthType == 'login') {
                        _passwordFocusNode.requestFocus();
                      }
                    },
                  ),
                ),
                _helperOrError(error: _phoneError),
                Gap(18),
                if (selectedAuthType == 'register') ...[
                  _fieldLabel(AuthPageLocalization.get('role', locale)),
                  Gap(8),
                  _selectorField(
                    icon: selectedRole != null
                        ? _getRoleIcon(selectedRole!)
                        : Icons.people_alt_outlined,
                    text: selectedRole ??
                        AuthPageLocalization.get('selectRole', locale),
                    isSelected: selectedRole != null,
                    onTap: () => _showRoleBottomSheet(locale),
                  ),
                  if (selectedRole ==
                      AuthPageLocalization.get('student', locale)) ...[
                    Gap(18),
                    _fieldLabel(AuthPageLocalization.get('class', locale)),
                    Gap(8),
                    _selectorField(
                      icon: Icons.school_outlined,
                      text: selectedGrade != null
                          ? (locale == 'ru'
                              ? '$selectedGrade класс'
                              : '$selectedGrade-sinf')
                          : AuthPageLocalization.get('selectClass', locale),
                      isSelected: selectedGrade != null,
                      onTap: () => _showGradeBottomSheet(locale),
                    ),
                  ],
                  Gap(24),
                ],
                if (selectedAuthType == 'login') ...[
                  _fieldLabel(AuthPageLocalization.get('password', locale)),
                  Gap(8),
                  _iconField(
                    icon: Icons.lock_outline_rounded,
                    hasError: _passwordError != null,
                    isFocused: _passwordFocusNode.hasFocus,
                    child: TextField(
                      controller: passwordController,
                      focusNode: _passwordFocusNode,
                      obscureText: _obscurePassword,
                      // Parol ko'rinadigan holatda ham klaviatura harflarni
                      // avto-tuzatmasin / bosh harfga o'zgartirmasin
                      autocorrect: false,
                      enableSuggestions: false,
                      textCapitalization: TextCapitalization.none,
                      keyboardType: TextInputType.visiblePassword,
                      style: _inputTextStyle,
                      cursorColor: _kPrimary,
                      cursorWidth: 1.6,
                      cursorRadius: Radius.circular(2),
                      decoration: _innerDecoration(
                        AuthPageLocalization.get('enterPassword', locale),
                      ),
                      onChanged: (password) {
                        setState(() {
                          _passwordError = null;
                        });
                      },
                    ),
                    trailing: IconButton(
                      splashRadius: 20,
                      icon: Icon(
                        _obscurePassword
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                        color: _kMuted,
                        size: 22,
                      ),
                      onPressed: () {
                        setState(() {
                          _obscurePassword = !_obscurePassword;
                        });
                      },
                    ),
                  ),
                  _helperOrError(error: _passwordError),
                  Gap(16),
                  Row(
                    children: [
                      SizedBox(
                        height: 22,
                        width: 22,
                        child: Checkbox(
                          value: _rememberMe,
                          onChanged: (value) {
                            setState(() {
                              _rememberMe = value ?? false;
                            });
                          },
                          materialTapTargetSize:
                              MaterialTapTargetSize.shrinkWrap,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(6),
                          ),
                          side: BorderSide(
                            color: AppPalette.muted,
                            width: 1.6,
                          ),
                          activeColor: _kPrimary,
                        ),
                      ),
                      Gap(10),
                      Text(
                        AuthPageLocalization.get('rememberMe', locale),
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: _kInk,
                        ),
                      ),
                      Spacer(),
                      TextButton(
                        onPressed: () {
                          Navigator.pushNamed(
                            context,
                            Routes.resetCode,
                          );
                        },
                        style: TextButton.styleFrom(
                          foregroundColor: _kPrimary,
                          padding: EdgeInsets.zero,
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        child: Text(
                          AuthPageLocalization.get('forgotPassword', locale),
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  Gap(24),
                ],
                _buildSubmitButton(locale),
                if (selectedAuthType == 'register') ...[
                  Gap(16),
                  RichText(
                    textAlign: TextAlign.center,
                    text: TextSpan(
                      style: TextStyle(
                        fontSize: 13,
                        color: _kMuted,
                        height: 1.5,
                      ),
                      children: [
                        TextSpan(
                          text: AuthPageLocalization.get('terms', locale),
                        ),
                        TextSpan(
                          text: AuthPageLocalization.get('termsOfUse', locale),
                          style: TextStyle(
                            color: _kPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        TextSpan(
                          text: AuthPageLocalization.get('and', locale),
                        ),
                        TextSpan(
                          text:
                              AuthPageLocalization.get('privacyPolicy', locale),
                          style: TextStyle(
                            color: _kPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        TextSpan(
                          text: AuthPageLocalization.get('termsAgree', locale),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Tab: Tizimga kirish / Ro'yxatdan o'tish
  // ---------------------------------------------------------------------------
  Widget _buildTabs(String locale) {
    return Container(
      height: 58,
      width: double.infinity,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: _kFieldFill,
        borderRadius: BorderRadius.circular(29),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _tabItem(
            label: AuthPageLocalization.get('systemEnter', locale),
            icon: Icons.person_outline,
            isActive: selectedAuthType == 'login',
            onTap: () => setState(() {
              selectedAuthType = 'login';
              _nameError = null;
            }),
          ),
          _tabItem(
            label: AuthPageLocalization.get('registration', locale),
            icon: Icons.lock_outline_rounded,
            isActive: selectedAuthType == 'register',
            onTap: () => setState(() {
              selectedAuthType = 'register';
              _passwordError = null;
            }),
          ),
        ],
      ),
    );
  }

  Widget _tabItem({
    required String label,
    required IconData icon,
    required bool isActive,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: GestureDetector(
        onTap: () {
          if (!isActive) HapticFeedback.selectionClick();
          onTap();
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          decoration: BoxDecoration(
            color: isActive ? _kInk : Colors.transparent,
            borderRadius: BorderRadius.circular(25),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 19,
                color: isActive ? Colors.white : AppPalette.muted,
              ),
              const Gap(8),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: isActive ? Colors.white : AppPalette.muted,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Input yordamchilari
  // ---------------------------------------------------------------------------
  static TextStyle get _inputTextStyle => TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w500,
    color: _kInk,
  );

  Widget _fieldLabel(String text) {
    return Text(
      text,
      style: TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w700,
        color: _kInk,
      ),
    );
  }

  InputDecoration _innerDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w400,
        color: AppPalette.muted,
      ),
      isDense: true,
      // Global inputDecorationTheme'da `filled: true` va kulrang fillColor bor —
      // uni o'chirmasak, matn ortida kulrang quti ko'rinib qoladi.
      filled: false,
      fillColor: Colors.transparent,
      hoverColor: Colors.transparent,
      // Theme'dagi minHeight/maxHeight 56 cheklovini ham bekor qilamiz.
      constraints: BoxConstraints(),
      border: InputBorder.none,
      enabledBorder: InputBorder.none,
      focusedBorder: InputBorder.none,
      focusedErrorBorder: InputBorder.none,
      disabledBorder: InputBorder.none,
      errorBorder: InputBorder.none,
      contentPadding: EdgeInsets.zero,
    );
  }

  /// Chap tomonda qora ikonka kvadrati (to'q sariq ikonka) bo'lgan input
  Widget _iconField({
    required IconData icon,
    required Widget child,
    required bool hasError,
    required bool isFocused,
    Widget? trailing,
  }) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      height: 64,
      decoration: BoxDecoration(
        color: hasError ? _kError.withValues(alpha: 0.06) : _kFieldFill,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: hasError
              ? _kError
              : isFocused
                  ? AppPalette.accent
                  : Colors.transparent,
          width: 1.5,
        ),
      ),
      child: Row(
        children: [
          _fieldTile(icon),
          Expanded(child: child),
          if (trailing != null) trailing else const Gap(12),
        ],
      ),
    );
  }

  Widget _fieldTile(IconData icon) {
    return Container(
      width: 48,
      height: 48,
      margin: const EdgeInsets.only(left: 7, right: 12),
      decoration: BoxDecoration(
        color: AppPalette.midnight,
        borderRadius: BorderRadius.circular(15),
      ),
      child: Icon(icon, color: AppPalette.accent, size: 22),
    );
  }

  /// Rol / sinf tanlash uchun bosiladigan maydon
  Widget _selectorField({
    required IconData icon,
    required String text,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 64,
        decoration: BoxDecoration(
          color: _kFieldFill,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? AppPalette.accent : Colors.transparent,
            width: 1.5,
          ),
        ),
        child: Row(
          children: [
            _fieldTile(icon),
            Expanded(
              child: Text(
                text,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  color: isSelected ? _kInk : AppPalette.muted,
                ),
              ),
            ),
            const Icon(
              Icons.keyboard_arrow_down_rounded,
              color: AppPalette.muted,
              size: 24,
            ),
            const Gap(12),
          ],
        ),
      ),
    );
  }

  Widget _helperOrError({String? error, String? helper}) {
    final text = error ?? helper;
    if (text == null) return SizedBox.shrink();
    return Padding(
      padding: EdgeInsets.only(top: 8, left: 4),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w400,
          color: error != null ? _kError : _kMuted,
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Asosiy tugma
  // ---------------------------------------------------------------------------
  Widget _buildSubmitButton(String locale) {
    final enabled = _canProceed();

    return BlocBuilder<AuthBloc, AuthState>(
      builder: (context, state) {
        final isLoading =
            state.stateStatus.isLoading || state.registerStatus.isLoading;

        return GestureDetector(
          onTap: enabled && !isLoading ? _handleSubmit : null,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            height: 62,
            width: double.infinity,
            decoration: BoxDecoration(
              color: enabled ? AppPalette.accent : _kTrack,
              borderRadius: BorderRadius.circular(31),
              boxShadow: enabled
                  ? [
                      BoxShadow(
                        color: AppPalette.accent.withValues(alpha: 0.38),
                        blurRadius: 22,
                        offset: const Offset(0, 10),
                      ),
                    ]
                  : null,
            ),
            child: isLoading
                ? const Center(
                    child: CustomLoadingIndicator(
                      color: Colors.white,
                      size: 20,
                    ),
                  )
                : Stack(
                    alignment: Alignment.center,
                    children: [
                      Text(
                        selectedAuthType == 'login'
                            ? AuthPageLocalization.get('systemEnter', locale)
                            : AuthPageLocalization.get('registration', locale),
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w900,
                          color: enabled ? Colors.white : AppPalette.muted,
                        ),
                      ),
                      Positioned(
                        right: 8,
                        child: Container(
                          width: 46,
                          height: 46,
                          decoration: BoxDecoration(
                            color: Colors.white
                                .withValues(alpha: enabled ? 1.0 : 0.5),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.arrow_forward_rounded,
                            size: 22,
                            color: enabled
                                ? AppPalette.accent
                                : AppPalette.muted,
                          ),
                        ),
                      ),
                    ],
                  ),
          ),
        );
      },
    );
  }

  Widget _buildProtectedBadge(String locale) {
    return Center(
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.verified_user_outlined,
              color: AppPalette.accent, size: 20),
          const Gap(8),
          Text(
            AuthPageLocalization.get('dataProtected', locale),
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AppPalette.muted,
            ),
          ),
        ],
      ),
    );
  }
}
