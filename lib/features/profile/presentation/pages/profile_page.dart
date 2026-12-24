import 'dart:convert';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:http/http.dart' as http;
import 'package:my_flutter_template/core/local_source/local_source.dart';
import 'package:my_flutter_template/core/theme/app_palette.dart';
import 'package:my_flutter_template/core/theme/app_theme.dart';
import 'package:my_flutter_template/features/auth/presentation/page_args/auth_args.dart';
import 'package:my_flutter_template/features/profile/presentation/arguments/edit_profile_page_args.dart';
import 'package:my_flutter_template/injector_container.dart';
import 'package:my_flutter_template/core/widgets/math_tiles_painter.dart';
import 'package:my_flutter_template/features/home/presentation/pages/home/widgets/payment_screen.dart'
    show TarifRejasiScreen;
import 'package:my_flutter_template/features/rewards/daily_reward_dialog.dart';
import 'package:my_flutter_template/features/liga/liga_announce.dart';
import 'package:my_flutter_template/features/rewards/rewards_api.dart';
import 'package:my_flutter_template/features/rewards/rewards_texts.dart';
import 'package:my_flutter_template/features/achievements/achievements_texts.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/app_bloc/app_bloc.dart';
import '../../../../core/device/device_widgets.dart';
import '../../../../router/app_routes.dart';
import '../../../../router/name_routes.dart';

/// `ProfileLocalization` bir nechta boshqa sahifalarda (masalan,
/// `home_teacher_page.dart`, `referal_link_page.dart`) ham import qilib
/// ishlatiladi — shuning uchun bu klass saqlanadi.
class ProfileLocalization {
  static Map<String, Map<String, String>> translations = {
    'uz': {
      'products': 'Mahsulotlar',
      'ballsCoins': 'Ballar va Tangalar',
      'conversion': 'Konvertatsiya',
      'chat': 'Chat',
      'coupons': 'Kuponlar',
      'couponUsers': 'Kuponli foydalanuvchilar',
      'inviteFriends': 'Do\'stlarni Taklif Qilish',
      'version': 'Versiya',
      'inviteFriendsTitle': 'Do\'stlarni Taklif Qiling',
      'yourReferralCode': 'Sizning Referal Kodingiz',
      'copy': 'Nusxalash',
      'share': 'Ulashish',
      'referralCodeCopied': 'Referal kod nusxalandi!',
      'shareSubject': 'Referal kodim bilan qo\'shiling',
      'linkAdd': 'Havola orqali qo\'shilganlar',
      'payment': 'To\'lov paneli',
      'tariff': 'Tariflar',
    },
    'ru': {
      'products': 'Продукты',
      'ballsCoins': 'Баллы и Монеты',
      'conversion': 'Конвертация',
      'chat': 'Чат',
      'coupons': 'Купоны',
      'couponUsers': 'Пользователи с купонами',
      'inviteFriends': 'Пригласить друзей',
      'version': 'Версия',
      'inviteFriendsTitle': 'Пригласите друзей',
      'yourReferralCode': 'Ваш реферальный код',
      'copy': 'Копировать',
      'share': 'Поделиться',
      'referralCodeCopied': 'Реферальный код скопирован!',
      'shareSubject': 'Присоединяйтесь с моим реферальным кодом',
      'linkAdd': 'Добавленные по ссылке',
      'payment': 'Платежная панель',
      'tariff': 'Тарифы',
    },
  };

  static String get(String key, String locale) {
    return translations[locale]?[key] ?? translations['uz']![key]!;
  }
}

/// Profil sahifa ranglari — bosh sahifa bilan bir xil: qora / oq / to'q sariq.
/// Hero va tarif kartasi har doim qora; och varaq va kartalar
/// yorug'/qorong'i rejimga qarab o'zgaradi (qarang: [AppPalette]).
const Color _kMidnight = AppPalette.midnight;
const Color _kWhite = Colors.white;
const Color _kInk = AppPalette.ink;
const Color _kMuted = AppPalette.muted;
const Color _kTrack = Color(0xFF2A2D36);
const Color _kAccent = AppPalette.accent;
Color get _kSheet => AppPalette.sheet;
Color get _kSurface => AppPalette.surface;
Color get _kText => AppPalette.text;
Color get _kHairline => AppPalette.hairline;
Color get _kIconBg => AppPalette.iconBg;
const double _kSide = 20;

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  int _score = 0;
  int _coin = 0;
  int _sum = 0;
  bool _statsLoading = true;

  /// Hero tepadan chiqib ketgach, oq ixcham sarlavha paydo bo'ladi.
  final ScrollController _scroll = ScrollController();
  final ValueNotifier<bool> _collapsed = ValueNotifier<bool>(false);
  static const double _collapseOffset = 230;

  @override
  void initState() {
    super.initState();
    _fetchMyScore();
    GolStore.refresh(); // jami gol (kundalik kirish + haftalik testlar)
    _scroll.addListener(() {
      _collapsed.value = _scroll.offset > _collapseOffset;
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    _collapsed.dispose();
    super.dispose();
  }

  Future<void> _fetchMyScore() async {
    final token = sl<LocalSource>().getAccessToken();
    try {
      final response = await http.get(
        Uri.parse('https://api.iqmath.uz/api/v1/func_student/my-score/'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': '$token',
        },
      );
      alice.onHttpResponse(response);
      if (response.statusCode == 200 && mounted) {
        final data = jsonDecode(response.body);
        setState(() {
          _score = data['score'] ?? 0;
          _coin = data['coin'] ?? 0;
          _sum = data['sum'] ?? 0;
          _statsLoading = false;
        });
      } else if (mounted) {
        setState(() => _statsLoading = false);
      }
    } catch (_) {
      if (mounted) setState(() => _statsLoading = false);
    }
  }

  void _openRoute(String route, {Object? arguments}) {
    HapticFeedback.lightImpact();
    Navigator.pushNamed(
      mainRootNavigatorKey.currentContext!,
      route,
      arguments: arguments,
    ).then((_) {
      // Tahrirlashdan qaytganda yangi profil rasmi darhol ko'rinsin
      if (mounted) setState(() {});
    });
  }

  void _openTariffPlans() {
    HapticFeedback.lightImpact();
    Navigator.of(mainRootNavigatorKey.currentContext!).push(
      MaterialPageRoute(builder: (_) => const TarifRejasiScreen()),
    );
  }

  void _showComingSoon() {
    HapticFeedback.selectionClick();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Tez orada'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  String _t(String locale, String key) {
    const uz = {
      'title': 'Profil',
      'profilInfo': 'Profil ma\'lumotlari',
      'profilInfoSub': 'Ism, telefon raqam va boshqa ma\'lumotlar',
      'myPayments': "To'lovlarim",
      'myPaymentsSub': "Obuna to'lovlari va cheklar",
      'certificates': 'Sertifikatlarim',
      'certificatesSub': 'Olingan sertifikatlar',
      'logout': 'Chiqish',
      'logoutConfirm': 'Ilovadan chiqish',
      'logoutTitle': 'Tizimdan chiqish',
      'logoutMessage': 'Haqiqatan ham tizimdan chiqmoqchimisiz?',
      'logoutHint': "Qayta kirish uchun telefon raqam va parol kerak bo'ladi",
      'cancel': 'Bekor qilish',
      'sectionProfile': 'PROFIL',
      'sectionSettings': 'SOZLAMALAR',
      'sectionSupport': 'ALOQA VA YORDAM',
      'language': 'Ilova tili',
      'languageSub': 'Ilova interfeysi tili',
      'darkMode': "Qorong'i rejim",
      'darkModeSub': "Ilova ko'rinishini qorong'i qilish",
      'help': 'Yordam va qo\'llab-quvvatlash',
      'helpSub': 'Savollar va texnik yordam',
      'privacy': 'Maxfiylik siyosati',
      'privacySub': 'Ma\'lumotlaringiz xavfsizligi',
      'editProfile': 'Profilni tahrirlash',
      'guest': 'O\'quvchi',
      'uzbek': 'O\'zbekcha',
      'russian': 'Русча',
      'gol': 'Gol',
      'ball': 'Ball',
      'coin': 'Tanga',
      'sum': "so'm",
      'yourPlan': 'Tarifingiz',
      'active': 'FAOL',
      'trial': 'SINOV',
      'noPlan': 'Faollashmagan',
      'noPlanSub': "Ma'qul tarifni tanlang",
      'daysLeft': 'kun qoldi',
      'until': 'gacha',
      'extend': 'Uzaytirish',
      'choose': 'Tarif tanlash',
      'loadFailed': 'Yuklanmadi',
      'loadFailedSub': "Internetni tekshirib, qayta urinib ko'ring",
      'retry': 'Qayta urinish',
    };

    const ru = {
      'title': 'Профиль',
      'profilInfo': 'Информация профиля',
      'profilInfoSub': 'Имя, номер телефона и другая информация',
      'myPayments': 'Мои платежи',
      'myPaymentsSub': 'Оплаты подписки и чеки',
      'certificates': 'Мои сертификаты',
      'certificatesSub': 'Полученные сертификаты',
      'logout': 'Выйти',
      'logoutConfirm': 'Выйти из приложения',
      'logoutTitle': 'Выход из системы',
      'logoutMessage': 'Вы действительно хотите выйти?',
      'logoutHint': 'Для повторного входа понадобятся номер телефона и пароль',
      'cancel': 'Отмена',
      'sectionProfile': 'ПРОФИЛЬ',
      'sectionSettings': 'НАСТРОЙКИ',
      'sectionSupport': 'СВЯЗЬ И ПОДДЕРЖКА',
      'language': 'Язык приложения',
      'languageSub': 'Язык интерфейса',
      'darkMode': 'Тёмная тема',
      'darkModeSub': 'Тёмное оформление приложения',
      'help': 'Помощь и поддержка',
      'helpSub': 'Вопросы и техподдержка',
      'privacy': 'Политика конфиденциальности',
      'privacySub': 'Безопасность ваших данных',
      'editProfile': 'Редактировать профиль',
      'guest': 'Ученик',
      'uzbek': 'O\'zbekcha',
      'russian': 'Русский',
      'gol': 'Гол',
      'ball': 'Балл',
      'coin': 'Монета',
      'sum': 'сум',
      'yourPlan': 'Ваш тариф',
      'active': 'АКТИВЕН',
      'trial': 'ПРОБНЫЙ',
      'noPlan': 'Не активирован',
      'noPlanSub': 'Выберите подходящий тариф',
      'daysLeft': 'дн. осталось',
      'until': 'до',
      'extend': 'Продлить',
      'choose': 'Выбрать тариф',
      'loadFailed': 'Не загружено',
      'loadFailedSub': 'Проверьте интернет и попробуйте снова',
      'retry': 'Повторить',
    };

    final map = locale == 'ru' ? ru : uz;
    return map[key] ?? key;
  }

  String _fullName(String locale) {
    final localSource = sl<LocalSource>();
    final parts = [
      (localSource.getFirstName() ?? '').trim(),
      (localSource.getLastName() ?? '').trim(),
    ].where((part) => part.isNotEmpty && part != 'empty');

    if (parts.isEmpty) return _t(locale, 'guest');
    return parts.join(' ');
  }

  /// "998974306564" -> "+998 97 430 65 64"
  String _formatPhone(String raw) {
    var digits = raw.replaceAll(RegExp(r'\D'), '');
    // "(97) 430-65-64" kabi 9 xonali raqamga davlat kodi qo'shiladi
    if (digits.length == 9) digits = '998$digits';
    if (digits.length == 12 && digits.startsWith('998')) {
      return '+998 ${digits.substring(3, 5)} ${digits.substring(5, 8)} '
          '${digits.substring(8, 10)} ${digits.substring(10)}';
    }
    return raw;
  }

  void _openEditProfile(String locale) {
    final localSource = sl<LocalSource>();
    _openRoute(
      Routes.editProfile,
      arguments: EditProfilePageArgs(
        firstName: _fullName(locale),
        id: localSource.getUserId() ?? '',
        phoneNumber: localSource.getPhoneNumber() ?? '',
        profilePhoto: localSource.getAvatarUrl() ?? '',
        address: localSource.getUserAddress() ?? '',
      ),
    );
  }

  void _setDarkMode(bool dark) {
    HapticFeedback.selectionClick();
    final bloc = context.read<AppBloc>();
    if (dark) {
      bloc.add(AppThemeSwitchDark(darkTheme: darkThemes.values.first));
    } else {
      bloc.add(AppThemeSwitchLight(lightTheme: lightThemes.values.first));
    }
  }

  void _showLanguageSheet(String locale) {
    HapticFeedback.lightImpact();
    showModalBottomSheet(
      context: context,
      // Root navigator orqali butun ekranni qoplab chiqadi
      // (aks holda modal ichki Navigator'da "qamalib" qoladi).
      useRootNavigator: true,
      backgroundColor: _kSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        Widget option(String code, String label) {
          final selected = locale == code;
          return ListTile(
            onTap: () {
              sheetContext.read<AppBloc>().add(AppChangeLocale(code));
              Navigator.of(sheetContext).pop();
            },
            title: Text(
              label,
              style: TextStyle(
                fontSize: 15,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
                color: _kText,
              ),
            ),
            trailing: selected
                ? const Icon(Icons.check_circle_rounded, color: _kAccent)
                : null,
          );
        }

        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                option('uz', _t(locale, 'uzbek')),
                option('ru', _t(locale, 'russian')),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _performLogout(BuildContext sheetContext) async {
    final localSource = sl<LocalSource>();
    final phoneNumber = localSource.getPhoneNumber() ?? '';
    final password = localSource.getUserPassword() ?? '';
    final pinCode = localSource.getPinCode() ?? '';
    await localSource.clear();
    // Boshqa hisob bilan kirganda gol, tarif va kundalik mukofot qaytadan tekshiriladi
    DailyReward.reset();
    LigaAnnounce.reset();
    GolStore.total.value = null;
    GolStore.ligaJoined.value = true;
    TariffService.reset();
    localSource.setPhoneNumber(phoneNumber);
    localSource.setUserPassword(password);
    localSource.setPinCode(pinCode);
    if (sheetContext.mounted) Navigator.of(sheetContext).pop();
    Navigator.of(rootNavigatorKey.currentContext!, rootNavigator: true)
        .pushNamedAndRemoveUntil(
      Routes.auth,
      (route) => false,
      arguments: AuthPageArgs(),
    );
  }

  /// "Tizimdan chiqish" — pastdan chiqadigan tasdiqlash oynasi
  void _showLogoutDialog(String locale) {
    HapticFeedback.lightImpact();
    const danger = Color(0xFFEF4444);

    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.5),
      builder: (sheetContext) {
        final bottomInset = MediaQuery.of(sheetContext).viewPadding.bottom;
        return Container(
          padding: EdgeInsets.fromLTRB(20, 10, 20, 18 + bottomInset),
          decoration: BoxDecoration(
            color: AppPalette.isDark ? AppPalette.surface : AppPalette.sheet,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 5,
                  decoration: BoxDecoration(
                    color: AppPalette.track,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
              const SizedBox(height: 28),
              // Qizil nurli qora ikonka
              Center(
                child: Container(
                  width: 76,
                  height: 76,
                  decoration: BoxDecoration(
                    color: AppPalette.midnight,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.fromBorderSide(AppPalette.darkTileSide),
                    boxShadow: [
                      BoxShadow(
                        color: danger.withValues(alpha: 0.35),
                        blurRadius: 32,
                        spreadRadius: 4,
                      ),
                    ],
                  ),
                  child: const Icon(Icons.logout_rounded,
                      color: Colors.white, size: 34),
                ),
              ),
              const SizedBox(height: 22),
              Text(
                _t(locale, 'logoutTitle'),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.4,
                  color: AppPalette.text,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                _t(locale, 'logoutMessage'),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 16,
                  height: 1.4,
                  fontWeight: FontWeight.w500,
                  color: AppPalette.text.withValues(alpha: 0.6),
                ),
              ),
              const SizedBox(height: 20),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  color: AppPalette.isDark ? AppPalette.sheet : AppPalette.iconBg,
                  borderRadius: BorderRadius.circular(20),
                  border: AppPalette.isDark
                      ? Border.all(color: AppPalette.hairline)
                      : null,
                ),
                child: Row(
                  children: [
                    Icon(Icons.info_outline_rounded,
                        size: 22, color: AppPalette.text),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Text(
                        _t(locale, 'logoutHint'),
                        style: TextStyle(
                          fontSize: 14,
                          height: 1.35,
                          fontWeight: FontWeight.w500,
                          color: AppPalette.text.withValues(alpha: 0.8),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              SizedBox(
                height: 56,
                child: Material(
                  color: danger,
                  shape: const StadiumBorder(),
                  child: InkWell(
                    customBorder: const StadiumBorder(),
                    onTap: () {
                      HapticFeedback.mediumImpact();
                      _performLogout(sheetContext);
                    },
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.logout_rounded,
                            color: Colors.white, size: 22),
                        const SizedBox(width: 12),
                        Text(
                          _t(locale, 'logoutConfirm'),
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 56,
                child: Material(
                  color: AppPalette.isDark
                      ? const Color(0xFF2C303A)
                      : const Color(0xFFE8E8EC),
                  shape: const StadiumBorder(),
                  child: InkWell(
                    customBorder: const StadiumBorder(),
                    onTap: () => Navigator.of(sheetContext).pop(),
                    child: Center(
                      child: Text(
                        _t(locale, 'cancel'),
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w900,
                          color: AppPalette.text,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // ---------------------------------------------------------------------
  // Sahifa
  // ---------------------------------------------------------------------
  @override
  Widget build(BuildContext context) {
    final viewPadding = MediaQueryData.fromView(View.of(context)).padding;

    return BlocBuilder<AppBloc, AppState>(
      builder: (context, appState) {
        final locale = appState.appLocale ?? 'uz';
        final localSource = sl<LocalSource>();
        final fullName = _fullName(locale);
        final phone = _formatPhone(localSource.getPhoneNumber() ?? '');
        final initial = fullName.isNotEmpty ? fullName[0].toUpperCase() : 'A';
        final isStudent = (localSource.getUserRole() ?? 'student') == 'student';
        final version =
            (localSource.getAppVersion() ?? '').split(',').first.trim();

        return Scaffold(
          backgroundColor: _kSheet,
          body: Stack(
            children: [
              _buildScrollBody(locale, fullName, phone, initial, isStudent,
                  version, viewPadding),
              _buildCollapsedBar(locale, viewPadding.top),
            ],
          ),
        );
      },
    );
  }

  /// Aylantirilganda tepada paydo bo'ladigan oq sarlavha (status bar ham qorayadi).
  Widget _buildCollapsedBar(String locale, double topInset) {
    return ValueListenableBuilder<bool>(
      valueListenable: _collapsed,
      builder: (context, collapsed, _) {
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: collapsed && !AppPalette.isDark
              ? SystemUiOverlayStyle.dark
              : SystemUiOverlayStyle.light,
          child: IgnorePointer(
            ignoring: !collapsed,
            child: AnimatedOpacity(
              opacity: collapsed ? 1 : 0,
              duration: const Duration(milliseconds: 180),
              child: Container(
                height: topInset + 56,
                padding: EdgeInsets.fromLTRB(12, topInset, 12, 0),
                decoration: BoxDecoration(
                  color: _kSheet,
                  border: Border(bottom: BorderSide(color: _kHairline)),
                ),
                child: Row(
                  children: [
                    _buildBackButton(dark: true),
                    Expanded(
                      child: Text(
                        _t(locale, 'title'),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: _kText,
                        ),
                      ),
                    ),
                    const SizedBox(width: 42),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildScrollBody(
    String locale,
    String fullName,
    String phone,
    String initial,
    bool isStudent,
    String version,
    EdgeInsets viewPadding,
  ) {
    return Builder(
      builder: (context) {
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle.light,
          child: SingleChildScrollView(
              controller: _scroll,
              physics: const ClampingScrollPhysics(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildHero(locale, fullName, phone, initial, viewPadding.top),
                  // Balans kartasi hero va och varaq chegarasida "suzib" turadi
                  Transform.translate(
                    offset: const Offset(0, -46),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: _kSide),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _buildBalanceCard(locale),
                          const SizedBox(height: 12),
                          _buildTariffCard(locale),
                          _sectionLabel(_t(locale, 'sectionProfile')),
                          _card([
                            _menuRow(
                              icon: Icons.person_outline_rounded,
                              title: _t(locale, 'profilInfo'),
                              subtitle: _t(locale, 'profilInfoSub'),
                              onTap: () => _openEditProfile(locale),
                            ),
                            _menuRow(
                              icon: Icons.receipt_long_outlined,
                              title: _t(locale, 'myPayments'),
                              subtitle: _t(locale, 'myPaymentsSub'),
                              onTap: () => _openRoute(Routes.payments),
                            ),
                            if (isStudent)
                              _menuRow(
                                icon: Icons.emoji_events_outlined,
                                title: at(locale, 'menu'),
                                subtitle: at(locale, 'menuSub'),
                                onTap: () => _openRoute(Routes.achievements),
                              ),
                            _menuRow(
                              icon: Icons.history_rounded,
                              title: rt(locale, 'menuHistory'),
                              subtitle: rt(locale, 'menuHistorySub'),
                              onTap: () => _openRoute(Routes.walletHistory),
                            ),
                            _menuRow(
                              icon: Icons.workspace_premium_outlined,
                              title: _t(locale, 'certificates'),
                              subtitle: _t(locale, 'certificatesSub'),
                              onTap: _showComingSoon,
                            ),
                          ]),
                          _sectionLabel(_t(locale, 'sectionSettings')),
                          _card([
                            // 2 ta qurilma cheklovi faqat o'quvchilarga tegishli
                            if (isStudent)
                              _menuRow(
                                icon: Icons.devices_outlined,
                                title: DeviceTexts.get(locale, 'tab'),
                                subtitle: DeviceTexts.get(locale, 'tabSub'),
                                onTap: () => _openRoute(Routes.devices),
                              ),
                            _menuRow(
                              icon: Icons.language_rounded,
                              title: _t(locale, 'language'),
                              subtitle: _t(locale, 'languageSub'),
                              value: locale == 'ru'
                                  ? _t(locale, 'russian')
                                  : _t(locale, 'uzbek'),
                              onTap: () => _showLanguageSheet(locale),
                            ),
                            _menuRow(
                              icon: AppPalette.isDark
                                  ? Icons.dark_mode_outlined
                                  : Icons.light_mode_outlined,
                              title: _t(locale, 'darkMode'),
                              subtitle: _t(locale, 'darkModeSub'),
                              showChevron: false,
                              onTap: () => _setDarkMode(!AppPalette.isDark),
                              trailing: CupertinoSwitch(
                                value: AppPalette.isDark,
                                activeColor: _kAccent,
                                onChanged: _setDarkMode,
                              ),
                            ),
                          ]),
                          _sectionLabel(_t(locale, 'sectionSupport')),
                          ValueListenableBuilder<bool?>(
                            valueListenable: TariffService.isPro,
                            builder: (context, isPro, _) {
                              final showTelegram =
                                  isPro == false && TariffService.isStudent;
                              return _card([
                                _menuRow(
                                  icon: Icons.headset_mic_outlined,
                                  title: _t(locale, 'help'),
                                  subtitle: _t(locale, 'helpSub'),
                                  onTap: () => _openRoute(Routes.faq),
                                ),
                                if (showTelegram)
                                  _menuRow(
                                    icon: Icons.send_outlined,
                                    title: rt(locale, 'menuContact'),
                                    subtitle: rt(locale, 'menuContactSub'),
                                    onTap: () => launchUrl(
                                      Uri.parse(kTelegramHelpUrl),
                                      mode: LaunchMode.externalApplication,
                                    ),
                                  ),
                                _menuRow(
                                  icon: Icons.shield_outlined,
                                  title: _t(locale, 'privacy'),
                                  subtitle: _t(locale, 'privacySub'),
                                  onTap: _showComingSoon,
                                ),
                              ]);
                            },
                          ),
                          const SizedBox(height: 16),
                          _card([
                            _menuRow(
                              icon: Icons.logout_rounded,
                              title: _t(locale, 'logout'),
                              onTap: () => _showLogoutDialog(locale),
                              showChevron: false,
                            ),
                          ]),
                          const SizedBox(height: 18),
                          if (version.isNotEmpty)
                            Text(
                              'IQMath · v$version',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: _kMuted,
                              ),
                            ),
                          SizedBox(height: viewPadding.bottom + 8),
                        ],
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

  // ---------------------------------------------------------------------
  // HERO: sarlavha, avatar, ism, telefon, "Profilni tahrirlash"
  // ---------------------------------------------------------------------
  Widget _buildHero(
    String locale,
    String fullName,
    String phone,
    String initial,
    double topInset,
  ) {
    return ColoredBox(
      color: _kMidnight,
      child: Stack(
        children: [
          const Positioned.fill(
            child: CustomPaint(painter: MathTilesPainter()),
          ),
          Column(
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(_kSide, topInset + 8, _kSide, 0),
                child: Row(
                  children: [
                    _buildBackButton(),
                    const SizedBox(width: 12),
                    Text(
                      _t(locale, 'title'),
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: _kWhite,
                        letterSpacing: -0.4,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              _buildAvatar(locale, initial),
              const SizedBox(height: 12),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: _kSide),
                child: Text(
                  fullName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: _kWhite,
                    letterSpacing: -0.5,
                  ),
                ),
              ),
              if (phone.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(
                  phone,
                  style: TextStyle(
                    fontSize: 14,
                    color: _kWhite.withOpacity(0.6),
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
              const SizedBox(height: 14),
              _buildEditProfileButton(locale),
              const SizedBox(height: 70),
              // Och varaqning yumaloq yuqori burchaklari
              Container(
                height: 28,
                decoration: BoxDecoration(
                  color: _kSheet,
                  borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(28)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // Profil chap tomondan ochiladigan drawer (qarang: MainPage.drawer) —
  // uni yopish uchun orqaga qaytish tugmasi.
  Widget _buildBackButton({bool dark = false}) {
    return Material(
      color: dark ? _kIconBg : _kWhite.withOpacity(0.10),
      shape: const CircleBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {
          HapticFeedback.lightImpact();
          mainScaffoldKey.currentState?.closeDrawer();
        },
        child: SizedBox(
          width: 42,
          height: 42,
          child: Icon(
            Icons.arrow_back_rounded,
            size: 22,
            color: dark ? _kText : _kWhite,
          ),
        ),
      ),
    );
  }

  Widget _buildEditProfileButton(String locale) {
    return Material(
      color: Colors.transparent,
      shape: StadiumBorder(
        side: BorderSide(color: _kWhite.withOpacity(0.7), width: 1.4),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _openEditProfile(locale),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 9),
          child: Text(
            _t(locale, 'editProfile'),
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: _kWhite,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAvatar(String locale, String initial) {
    final avatarUrl = sl<LocalSource>().getAvatarUrl();
    final letter = Text(
      initial,
      style: const TextStyle(
        fontSize: 34,
        fontWeight: FontWeight.w800,
        color: _kInk,
      ),
    );

    return GestureDetector(
      onTap: () => _openEditProfile(locale),
      child: SizedBox(
        width: 92,
        height: 92,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              width: 92,
              height: 92,
              alignment: Alignment.center,
              clipBehavior: Clip.antiAlias,
              decoration: const BoxDecoration(
                color: _kWhite,
                shape: BoxShape.circle,
              ),
              // Profil rasmi bo'lsa — rasm, bo'lmasa ismning bosh harfi
              child: avatarUrl != null && avatarUrl.isNotEmpty
                  ? Image.network(
                      avatarUrl,
                      width: 92,
                      height: 92,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => letter,
                    )
                  : letter,
            ),
            Positioned(
              right: -2,
              bottom: 0,
              child: Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: _kInk,
                  shape: BoxShape.circle,
                  border: Border.all(color: _kWhite, width: 2),
                ),
                child: const Icon(Icons.edit_rounded, size: 14, color: _kWhite),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------
  // Balans: Gol / Ball / Tanga / so'm
  // ---------------------------------------------------------------------
  Widget _buildBalanceCard(String locale) {
    return ListenableBuilder(
      listenable: Listenable.merge([GolStore.total, GolStore.ligaJoined]),
      builder: (context, _) {
        final gol = GolStore.total.value;
        final items = <(IconData, String, String)>[
          if (GolStore.ligaJoined.value)
            (
              Icons.track_changes_rounded,
              gol == null ? '…' : '$gol',
              _t(locale, 'gol'),
            ),
          (
            Icons.star_border_rounded,
            _statsLoading ? '…' : '$_score',
            _t(locale, 'ball'),
          ),
          (
            Icons.toll_outlined,
            _statsLoading ? '…' : '$_coin',
            _t(locale, 'coin'),
          ),
          (
            Icons.account_balance_wallet_outlined,
            _statsLoading ? '…' : '$_sum',
            _t(locale, 'sum'),
          ),
        ];

        return Material(
          color: _kSurface,
          borderRadius: BorderRadius.circular(22),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => _openRoute(Routes.walletHistory),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: IntrinsicHeight(
                child: Row(
                  children: [
                    for (var i = 0; i < items.length; i++) ...[
                      if (i > 0)
                        VerticalDivider(
                          width: 1,
                          thickness: 1,
                          color: _kHairline,
                        ),
                      Expanded(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(items[i].$1, size: 20, color: _kText),
                            const SizedBox(height: 6),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                items[i].$2,
                                style: TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.w800,
                                  color: _kText,
                                  letterSpacing: -0.5,
                                  height: 1.1,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures()
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              items[i].$3,
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: _kMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  // ---------------------------------------------------------------------
  // Tarif kartasi (qora): joriy tarif, qolgan kunlar, tugash sanasi
  // ---------------------------------------------------------------------
  Widget _buildTariffCard(String locale) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        TariffService.isPaid,
        TariffService.isPro,
        TariffService.daysLeft,
        TariffService.tariffName,
        TariffService.endDate,
        TariffService.totalDays,
        TariffService.loadFailed,
      ]),
      builder: (context, _) {
        final failed = TariffService.isPaid.value == null &&
            TariffService.loadFailed.value;
        final isLoading = TariffService.isPaid.value == null && !failed;
        final isPaid = TariffService.isPaid.value == true;
        final days = TariffService.daysLeft.value;
        final isTrial = !isPaid && days > 0;
        final hasPlan = isPaid || isTrial;
        final total = TariffService.totalDays.value;
        final endDate = TariffService.endDate.value;

        final rawName = TariffService.tariffName.value.trim();
        final planName = rawName.isNotEmpty
            ? rawName
            : (TariffService.isPro.value == true ? 'Start Pro' : 'Start');
        final title = failed
            ? _t(locale, 'loadFailed')
            : isLoading
                ? '…'
                : (hasPlan ? planName : _t(locale, 'noPlan'));

        final String caption;
        if (failed) {
          caption = _t(locale, 'loadFailedSub');
        } else if (!hasPlan) {
          caption = isLoading ? '' : _t(locale, 'noPlanSub');
        } else if (endDate.isEmpty) {
          caption = '$days ${_t(locale, 'daysLeft')}';
        } else {
          caption = locale == 'ru'
              ? '$days ${_t(locale, 'daysLeft')} · ${_t(locale, 'until')} $endDate'
              : '$days ${_t(locale, 'daysLeft')} · $endDate ${_t(locale, 'until')}';
        }
        final progress =
            total > 0 ? (days / total).clamp(0.0, 1.0).toDouble() : null;

        return Material(
          color: _kMidnight,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
            side: AppPalette.darkTileSide,
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: failed ? () => TariffService.load(locale: locale) : _openTariffPlans,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 14, 14, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _t(locale, 'yourPlan'),
                              style: TextStyle(
                                fontSize: 13,
                                color: _kWhite.withOpacity(0.6),
                              ),
                            ),
                            Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 26,
                                      fontWeight: FontWeight.w800,
                                      color: _kWhite,
                                      letterSpacing: -0.8,
                                      height: 1.2,
                                    ),
                                  ),
                                ),
                                if (hasPlan) ...[
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: _kAccent,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Text(
                                      _t(locale, isPaid ? 'active' : 'trial'),
                                      style: const TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w700,
                                        color: _kWhite,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      if (!isLoading)
                        Material(
                          color: _kWhite,
                          shape: const StadiumBorder(),
                          clipBehavior: Clip.antiAlias,
                          child: InkWell(
                            onTap: failed
                                ? () => TariffService.load(locale: locale)
                                : _openTariffPlans,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 9,
                              ),
                              child: Text(
                                _t(
                                    locale,
                                    failed
                                        ? 'retry'
                                        : (isPaid ? 'extend' : 'choose')),
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: _kInk,
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  if (hasPlan && progress != null) ...[
                    const SizedBox(height: 12),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: SizedBox(
                        height: 6,
                        child: LinearProgressIndicator(
                          value: progress,
                          backgroundColor: _kTrack,
                          valueColor: const AlwaysStoppedAnimation(_kAccent),
                        ),
                      ),
                    ),
                  ],
                  if (caption.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Text(
                      caption,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        color: _kWhite.withOpacity(0.75),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  // ---------------------------------------------------------------------
  // Umumiy bo'lim widgetlari
  // ---------------------------------------------------------------------
  Widget _sectionLabel(String text) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 26, 4, 10),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w700,
          color: _kMuted,
          letterSpacing: 0.8,
        ),
      ),
    );
  }

  /// Oq konteyner; qatorlar orasiga ingichka chiziq qo'yiladi.
  Widget _card(List<Widget> rows) {
    return Material(
      color: _kSurface,
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0)
              Padding(
                padding: const EdgeInsets.only(left: 66),
                child: Divider(height: 1, thickness: 1, color: _kHairline),
              ),
            rows[i],
          ],
        ],
      ),
    );
  }

  Widget _menuRow({
    required IconData icon,
    required String title,
    String? subtitle,
    String? value,
    bool showChevron = true,
    Widget? trailing,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 64),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: _kIconBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, size: 21, color: _kText),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: _kText,
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: _kMuted,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (value != null) ...[
                const SizedBox(width: 8),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: _kMuted,
                  ),
                ),
              ],
              if (trailing != null) ...[
                const SizedBox(width: 8),
                trailing,
              ],
              if (showChevron) ...[
                const SizedBox(width: 4),
                Icon(Icons.chevron_right_rounded, size: 22, color: _kText),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
