import 'dart:io' show Platform;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:my_flutter_template/core/app_bloc/app_bloc.dart';
import 'package:my_flutter_template/core/local_source/local_source.dart';
import 'package:my_flutter_template/core/theme/app_palette.dart';
import 'package:my_flutter_template/core/widgets/dash_ui.dart' show asInt;
import 'package:my_flutter_template/features/home/presentation/pages/home/widgets/payment_screen.dart'
    show TarifRejasiScreen;
import 'package:my_flutter_template/features/home/presentation/widgets/notifications_popup.dart';
import 'package:my_flutter_template/features/home_dashboard/data/models/home_dashboard_model.dart';
import 'package:my_flutter_template/features/home_dashboard/domain/usecases/get_home_dashboard_usecase.dart';
import 'package:my_flutter_template/features/main/presentation/bloc/main_bloc.dart';
import 'package:my_flutter_template/features/main/presentation/widgets/custom_bottom_appbar.dart'
    show kMainNavBarHeight;
import 'package:my_flutter_template/features/rewards/rewards_api.dart';
import 'package:my_flutter_template/features/subject/data/models/topic_model.dart';
import 'package:my_flutter_template/features/subject/presentation/widget/topic_card.dart'
    show QuestionPageArguments;
import 'package:my_flutter_template/injector_container.dart';
import 'package:my_flutter_template/router/app_routes.dart';
import 'package:my_flutter_template/router/name_routes.dart';

/// Bosh sahifa ranglari — qora / oq / bitta to'q sariq aksent.
/// Hero va Battle plitkasi har doim qora; och varaq, plitkalar va ulardagi
/// matnlar yorug'/qorong'i rejimga qarab o'zgaradi (qarang: [AppPalette]).
const Color _kMidnight = AppPalette.midnight;
const Color _kWhite = Colors.white;
const Color _kInk = AppPalette.ink;
const Color _kMuted = AppPalette.muted;
const Color _kAccent = AppPalette.accent;
Color get _kSheet => AppPalette.sheet;
Color get _kSurface => AppPalette.surface;
Color get _kText => AppPalette.text;
Color get _kTrack => AppPalette.track;

const double _kRadius = 22;
const double _kSide = 20;
const double _kGap = 10;

/// Bento qismining balandligi (Battle | Kurslar + Diagnostika).
const double _kBentoHeight = 184;

/// Qora hero balandligi (status bar'siz).
const double _kHeroHeight = 340;

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late Future<HomeDashboardModel?> _dashboardFuture;
  late Future<Map<String, dynamic>?> _dailyFuture;

  @override
  void initState() {
    super.initState();
    _dashboardFuture = _loadDashboard();
    _dailyFuture = _loadDaily();
    GolStore.refresh();
  }

  Future<HomeDashboardModel?> _loadDashboard() async {
    final result =
        await sl<GetHomeDashboardUseCase>()(GetHomeDashboardParams());
    return result.fold((_) => null, (data) => data);
  }

  /// Kunlik mukofot holati (faqat o'quvchi uchun; boshqalarda null)
  Future<Map<String, dynamic>?> _loadDaily() async {
    try {
      return await RewardsApi.dailyStatus();
    } catch (_) {
      return null;
    }
  }

  Future<void> _refresh() async {
    HapticFeedback.lightImpact();
    setState(() {
      _dashboardFuture = _loadDashboard();
      _dailyFuture = _loadDaily();
    });
    GolStore.refresh();
    TariffService.load(locale: context.read<AppBloc>().state.appLocale ?? 'uz');
    await _dashboardFuture;
  }

  // ---------------------------------------------------------------------------
  // Navigatsiya
  // ---------------------------------------------------------------------------
  void _openProfile() {
    HapticFeedback.lightImpact();
    // Profil — chap tomondan ochiladigan drawer (bottom-nav tabi emas).
    mainScaffoldKey.currentState?.openDrawer();
  }

  void _switchMainPage(MainPages page) {
    HapticFeedback.lightImpact();
    context.read<MainBloc>().add(MainPageChangeEvent(page));
  }

  void _pushRoute(String route) {
    HapticFeedback.lightImpact();
    Navigator.pushNamed(mainRootNavigatorKey.currentContext!, route);
  }

  void _openTariffPlans() {
    HapticFeedback.lightImpact();
    Navigator.of(mainRootNavigatorKey.currentContext!).push(
      MaterialPageRoute(builder: (_) => const TarifRejasiScreen()),
    );
  }

  /// "Davom etish" — frontenddagi
  /// /dashboard/student/subjects/{subjectId}/{chapterId}/{topicId} bilan bir xil:
  /// to'g'ridan-to'g'ri o'sha mavzuning savollariga o'tkazadi.
  /// QuestionPage faqat `topic.id`ni o'qiydi.
  void _openContinueLearning(
    ContinueLearningModel? continueLearning,
    String locale,
  ) {
    HapticFeedback.lightImpact();
    final topicId = continueLearning?.topicId;
    if (topicId == null) {
      _switchMainPage(MainPages.subjects);
      return;
    }

    Navigator.pushNamed(
      mainRootNavigatorKey.currentContext!,
      Routes.questions,
      arguments: QuestionPageArguments(
        topic: TopicModel(
          id: topicId,
          chapter: continueLearning?.chapterId ?? 0,
          nameUz: continueLearning?.chapterNameUz ?? '',
          nameRu: continueLearning?.chapterNameRu ?? '',
          videoUrlUz: '',
          videoUrlRu: '',
          contentUz: '',
          contentRu: '',
          isLocked: false,
          isOpen: true,
          score: 0.0,
        ),
        isDiagnostic: false,
        taskName: continueLearning?.chapterName(locale),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Matnlar
  // ---------------------------------------------------------------------------
  String _t(String locale, String key) {
    const uz = {
      'hello': 'Salom,',
      'continueLabel': 'Davom etamiz',
      'startLabel': 'Boshlaymiz',
      'startTitle': "O'qishni boshlang",
      'startMeta': 'Kurslardan birini tanlang',
      'continueButton': 'Davom etish',
      'startButton': 'Kurslarni ochish',
      'chapter': "bo'lim",
      'battle': 'Battle',
      'battleSub': "Do'stingiz bilan 1:1",
      'battleStart': 'Boshlash',
      'new': 'Yangi',
      'liga': 'Liga',
      'ligaJoin': "Qo'shiling",
      'ligaSub': 'Eng yaxshi natijalar uchun raqobatlash',
      'ligaView': "Ko'rish",
      'points': 'ball',
      'goal': 'Bugungi maqsad',
      'problems': 'masala',
      'courses': 'Kurslar',
      'diagnostics': 'Diagnostika',
      'calculator': 'Kalkulyator',
      'quickMath': 'Tez masala',
      'yourPlan': 'Tarifingiz',
      'active': 'FAOL',
      'trial': 'SINOV',
      'noPlan': 'Faollashmagan',
      'noPlanSub': "Ma'qul tarifni tanlang",
      'daysLeft': 'kun qoldi',
      'until': 'gacha',
      'extend': 'Uzaytirish',
      'choose': 'Tarif tanlash',
      'coursesLabel': 'Barcha fanlar',
      'open': 'Ochish',
      'diagLabel': 'Bilimni tekshiring',
      'diagMeta': 'Darajani aniqlang',
      'myResults': 'Mening natijalarim',
      'resultsSub': "Barcha fanlar bo'yicha",
      'topics': 'Mavzular',
      'solved': 'Masalalar',
      'avgScore': "O'rtacha natija",
      'dailyReward': 'Kunlik mukofot',
      'dayN': '-kun',
      'dailySub': 'Har kuni kirib, +1 gol oling',
      'streakIn': 'Ketma-ket kirish',
      'leftDays': 'Yana {n} kun',
      'giftToday': "Sovg'a bugun!",
      'gol': 'gol',
      'loadFailed': 'Yuklanmadi',
      'loadFailedSub': "Internetni tekshirib, qayta urinib ko'ring",
      'retry': 'Qayta urinish',
    };
    const ru = {
      'hello': 'Привет,',
      'continueLabel': 'Продолжим',
      'startLabel': 'Начнём',
      'startTitle': 'Начните обучение',
      'startMeta': 'Выберите один из курсов',
      'continueButton': 'Продолжить',
      'startButton': 'Открыть курсы',
      'chapter': 'раздел',
      'battle': 'Battle',
      'battleSub': 'С другом 1 на 1',
      'battleStart': 'Начать',
      'new': 'Новое',
      'liga': 'Лига',
      'ligaJoin': 'Присоединяйтесь',
      'ligaSub': 'Соревнуйтесь за лучшие результаты',
      'ligaView': 'Смотреть',
      'points': 'балл',
      'goal': 'Цель на сегодня',
      'problems': 'задач',
      'courses': 'Курсы',
      'diagnostics': 'Диагностика',
      'calculator': 'Калькулятор',
      'quickMath': 'Быстрая задача',
      'yourPlan': 'Ваш тариф',
      'active': 'АКТИВЕН',
      'trial': 'ПРОБНЫЙ',
      'noPlan': 'Не активирован',
      'noPlanSub': 'Выберите подходящий тариф',
      'daysLeft': 'дн. осталось',
      'until': 'до',
      'extend': 'Продлить',
      'choose': 'Выбрать тариф',
      'coursesLabel': 'Все предметы',
      'open': 'Открыть',
      'diagLabel': 'Проверьте знания',
      'diagMeta': 'Узнайте уровень',
      'myResults': 'Мои результаты',
      'resultsSub': 'По всем предметам',
      'topics': 'Темы',
      'solved': 'Задачи',
      'avgScore': 'Средний результат',
      'dailyReward': 'Ежедневная награда',
      'dayN': '-й день',
      'dailySub': 'Заходите каждый день и получайте +1 гол',
      'streakIn': 'Вход подряд',
      'leftDays': 'Ещё {n} дн.',
      'giftToday': 'Подарок сегодня!',
      'gol': 'гол',
      'loadFailed': 'Не загружено',
      'loadFailedSub': 'Проверьте интернет и попробуйте снова',
      'retry': 'Повторить',
    };
    return (locale == 'ru' ? ru : uz)[key] ?? key;
  }

  // ---------------------------------------------------------------------------
  // Sahifa: hero, bento, tarif, natijalar va kunlik mukofot (aylantiriladi).
  // ---------------------------------------------------------------------------
  @override
  Widget build(BuildContext context) {
    // Ichki navigator MediaQuery padding'ini olib tashlaydi —
    // shu sababli tizim chetlari to'g'ridan-to'g'ri ekrandan olinadi.
    final viewPadding = MediaQueryData.fromView(View.of(context)).padding;
    final navHeight =
        kMainNavBarHeight + (Platform.isIOS ? 0.0 : viewPadding.bottom);

    return BlocBuilder<AppBloc, AppState>(
      builder: (context, state) {
        final locale = state.appLocale ?? 'uz';

        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle.light,
          child: Scaffold(
            backgroundColor: _kSheet,
            body: FutureBuilder<HomeDashboardModel?>(
              future: _dashboardFuture,
              builder: (context, snapshot) {
                final data = snapshot.data;
                return RefreshIndicator(
                  onRefresh: _refresh,
                  color: _kAccent,
                  backgroundColor: _kSurface,
                  edgeOffset: viewPadding.top,
                  child: CustomScrollView(
                    physics: const AlwaysScrollableScrollPhysics(
                      parent: ClampingScrollPhysics(),
                    ),
                    slivers: [
                      SliverToBoxAdapter(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            SizedBox(
                              height: viewPadding.top + _kHeroHeight,
                              child: _buildHero(locale, data, viewPadding.top),
                            ),
                            Padding(
                              padding: EdgeInsets.fromLTRB(
                                _kSide,
                                0,
                                _kSide,
                                navHeight + 16,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  SizedBox(
                                    height: _kBentoHeight,
                                    child: _buildBento(locale, data),
                                  ),
                                  const SizedBox(height: _kGap),
                                  _buildTariffTile(locale),
                                  const SizedBox(height: 16),
                                  _buildResults(locale, data?.stats),
                                  _buildDailyReward(locale),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }

  // ---------------------------------------------------------------------------
  // HERO: salomlashuv, streak, bildirishnoma va "Davom etamiz"
  // ---------------------------------------------------------------------------
  Widget _buildHero(String locale, HomeDashboardModel? data, double topInset) {
    final header = data?.header;
    final storedName = sl<LocalSource>().getFirstName() ?? '';
    final name = (header?.firstName.isNotEmpty ?? false)
        ? header!.firstName
        : _greetingName(storedName);

    final cl = data?.continueLearning;
    final hasCourse = cl != null && cl.topicId != null;
    final percent = (cl?.percent ?? 0).clamp(0, 100);
    final title = hasCourse
        ? (cl.chapterName(locale).isNotEmpty
            ? cl.chapterName(locale)
            : cl.subjectName(locale))
        : _t(locale, 'startTitle');
    final meta = hasCourse
        ? [
            if (cl.subjectName(locale).isNotEmpty) cl.subjectName(locale),
            if (cl.chapterOrder != null)
              '${cl.chapterOrder}-${_t(locale, 'chapter')}',
            '$percent%',
          ].join(' · ')
        : _t(locale, 'startMeta');

    return ColoredBox(
      color: _kMidnight,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(_kSide, topInset + 10, 14, 0),
                child: Row(
                  children: [
                    _avatar(storedName.isNotEmpty ? storedName : name),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _t(locale, 'hello'),
                            style: TextStyle(
                              fontSize: 14,
                              color: _kWhite.withOpacity(0.6),
                            ),
                          ),
                          Text(
                            name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              color: _kWhite,
                              letterSpacing: -0.4,
                              height: 1.2,
                            ),
                          ),
                        ],
                      ),
                    ),
                    _coinChip(header?.coin ?? 0),
                    const SizedBox(width: 4),
                    _bellButton(locale),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              const Spacer(flex: 3),
              Padding(
                padding: const EdgeInsets.fromLTRB(_kSide, 0, 96, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _t(locale, hasCourse ? 'continueLabel' : 'startLabel'),
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: _kWhite.withOpacity(0.6),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 34,
                        fontWeight: FontWeight.w800,
                        color: _kWhite,
                        letterSpacing: -1.2,
                        height: 1.05,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      meta,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: _kWhite.withOpacity(0.6),
                      ),
                    ),
                    if (hasCourse) ...[
                      const SizedBox(height: 12),
                      _bar(
                        value: percent / 100,
                        track: _kWhite.withOpacity(0.15),
                        height: 4,
                      ),
                    ],
                    const SizedBox(height: 16),
                    _pillButton(
                      label: _t(
                        locale,
                        hasCourse ? 'continueButton' : 'startButton',
                      ),
                      onTap: () => _openContinueLearning(cl, locale),
                      background: _kWhite,
                      foreground: _kInk,
                      large: true,
                      arrow: true,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              const Spacer(flex: 2),
              // Och varaqning yumaloq yuqori burchaklari
              Container(
                height: 24,
                decoration: BoxDecoration(
                  color: _kSheet,
                  borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(26)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// "ABDIKARIMOV FARHOD" -> "Farhod"
  String _greetingName(String fullName) {
    final parts = fullName.split(' ').where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '';
    final word = parts.length > 1 ? parts[1] : parts[0];
    return word[0].toUpperCase() + word.substring(1).toLowerCase();
  }

  Widget _avatar(String fullName) {
    final parts = fullName.split(' ').where((p) => p.isNotEmpty).toList();
    // Familiya + ism bo'lsa ism harfi, aks holda birinchi harf
    final source =
        parts.length > 1 ? parts[1] : (parts.isEmpty ? '' : parts[0]);
    final letter = source.isEmpty ? '?' : source[0].toUpperCase();
    return GestureDetector(
      onTap: _openProfile,
      child: Container(
        width: 48,
        height: 48,
        alignment: Alignment.center,
        decoration: const BoxDecoration(
          color: _kWhite,
          shape: BoxShape.circle,
        ),
        child: Text(
          letter,
          style: const TextStyle(
            color: _kInk,
            fontSize: 20,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }

  /// Son: 12450 → "12 450"
  String _formatNumber(int value) {
    final digits = value.abs().toString();
    final buf = StringBuffer(value < 0 ? '-' : '');
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) buf.write('\u202F');
      buf.write(digits[i]);
    }
    return buf.toString();
  }

  /// Tanga soni (hero'da, qo'ng'iroqcha yonida)
  Widget _coinChip(int coins) {
    return Container(
      height: 42,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: _kWhite.withOpacity(0.08),
        borderRadius: BorderRadius.circular(21),
        border: Border.all(color: _kWhite.withOpacity(0.10)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.monetization_on_rounded,
            size: 21,
            color: Color(0xFFFFC23A),
          ),
          const SizedBox(width: 6),
          Text(
            _formatNumber(coins),
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: _kWhite,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }

  Widget _bellButton(String locale) {
    return Builder(
      builder: (buttonContext) => Material(
        color: Colors.transparent,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: () {
            HapticFeedback.lightImpact();
            // Oyna shu tugma ostida ochiladi
            final box = buttonContext.findRenderObject() as RenderBox;
            showNotificationsPopup(
              context,
              anchor: box.localToGlobal(Offset.zero) & box.size,
              locale: locale,
              onOpenAll: () => Navigator.pushNamed(
                mainRootNavigatorKey.currentContext!,
                Routes.notification,
              ),
            );
          },
          child: SizedBox(
            width: 48,
            height: 48,
            child: Stack(
              alignment: Alignment.center,
              children: [
                const Icon(
                  Icons.notifications_none_rounded,
                  size: 29,
                  color: _kWhite,
                ),
                Positioned(
                  right: 12,
                  top: 11,
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      color: _kAccent,
                      shape: BoxShape.circle,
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

  // ---------------------------------------------------------------------------
  // BENTO: Liga (katta qora) + Kurslar + Diagnostika.
  // Bo'sh qolgan balandlikni to'liq egallaydi.
  // ---------------------------------------------------------------------------
  Widget _buildBento(String locale, HomeDashboardModel? data) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(child: _ligaTile(locale)),
        const SizedBox(width: _kGap),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: _coursesTile(locale, data?.stats)),
              const SizedBox(height: _kGap),
              Expanded(child: _diagnosticsTile(locale)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _ligaTile(String locale) {
    return _tile(
      color: _kMidnight,
      side: AppPalette.darkTileSide,
      onTap: () => _pushRoute(Routes.liga),
      padding: EdgeInsets.zero,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Pastki o'ngdagi shohsupa + toj (yorug'lik bilan)
          Positioned(
            right: -14,
            bottom: -12,
            width: 92,
            child: IgnorePointer(
              child: Image.asset(
                'assets/images/liga_podium.webp',
                fit: BoxFit.contain,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Image.asset(
                      'assets/images/liga_trophy.webp',
                      height: 34,
                      fit: BoxFit.contain,
                    ),
                    const Spacer(),
                    _badge(_t(locale, 'new'), _kAccent, _kWhite),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  _t(locale, 'liga'),
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: _kWhite,
                    letterSpacing: -0.6,
                    height: 1.15,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _t(locale, 'ligaSub'),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.3,
                    color: _kWhite.withOpacity(0.7),
                  ),
                ),
                const Spacer(),
                Material(
                  color: _kWhite,
                  shape: const StadiumBorder(),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () => _pushRoute(Routes.liga),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(14, 7, 11, 7),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _t(locale, 'ligaView'),
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: _kInk,
                            ),
                          ),
                          const SizedBox(width: 5),
                          const Icon(
                            Icons.arrow_forward_rounded,
                            size: 16,
                            color: _kInk,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Bento o'ng ustuni: Kurslar va Diagnostika (Liga plitkasi uslubida)
  // ---------------------------------------------------------------------------
  Widget _infoTile({
    required String label,
    required String title,
    required String meta,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return _tile(
      onTap: onTap,
      padding: const EdgeInsets.fromLTRB(16, 8, 12, 8),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _label(label),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    title,
                    style: TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.w800,
                      color: _kText,
                      letterSpacing: -0.6,
                      height: 1.15,
                    ),
                  ),
                ),
                Text(
                  meta,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: _kAccent,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          Icon(icon, size: 28, color: _kText),
        ],
      ),
    );
  }

  Widget _coursesTile(String locale, HomeStatsModel? stats) {
    final chapters = stats?.chapterCount ?? 0;
    return _infoTile(
      label: _t(locale, 'coursesLabel'),
      title: _t(locale, 'courses'),
      meta: chapters > 0
          ? '$chapters ${_t(locale, 'chapter')}'
          : _t(locale, 'open'),
      icon: Icons.menu_book_outlined,
      onTap: () => _switchMainPage(MainPages.subjects),
    );
  }

  Widget _diagnosticsTile(String locale) {
    return _infoTile(
      label: _t(locale, 'diagLabel'),
      title: _t(locale, 'diagnostics'),
      meta: _t(locale, 'diagMeta'),
      icon: Icons.track_changes_rounded,
      onTap: () => _switchMainPage(MainPages.diagnostics),
    );
  }

  // ---------------------------------------------------------------------------
  // Bo'lim sarlavhasi
  // ---------------------------------------------------------------------------
  Widget _sectionTitle(String text, {Widget? trailing}) {
    return Padding(
      padding: const EdgeInsets.only(left: 2, bottom: 10),
      child: Row(
        children: [
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.w900,
                color: _kText,
                letterSpacing: -0.5,
              ),
            ),
          ),
          if (trailing != null) trailing,
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Mening natijalarim: chapda o'rtacha natija doirasi, o'ngda mavzular va masalalar
  // ---------------------------------------------------------------------------
  Widget _buildResults(String locale, HomeStatsModel? stats) {
    final avg = (stats?.averageScorePercent ?? 0).round().clamp(0, 100);
    final dark = AppPalette.isDark;
    void open() => _switchMainPage(MainPages.subjects);

    Widget row({
      required IconData icon,
      required Color iconBg,
      required String value,
      required String caption,
    }) {
      return InkWell(
        onTap: open,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, size: 22, color: _kAccent),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        value,
                        style: TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.w900,
                          color: _kText,
                          letterSpacing: -0.6,
                          height: 1.15,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                    Text(
                      caption,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: _kMuted,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded,
                  size: 22, color: _kMuted.withOpacity(0.8)),
            ],
          ),
        ),
      );
    }

    return _tile(
      onTap: open,
      padding: const EdgeInsets.all(10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Sarlavha karta ichida ("Kunlik mukofot" kabi)
          Padding(
            padding: const EdgeInsets.fromLTRB(6, 4, 4, 12),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _t(locale, 'myResults'),
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w900,
                          color: _kText,
                          letterSpacing: -0.4,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _t(locale, 'resultsSub'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w500,
                          color: _kMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: AppPalette.isDark
                        ? const Color(0xFF2A1C16)
                        : const Color(0xFFFFEEE6),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: const Icon(Icons.insights_rounded,
                      size: 19, color: _kAccent),
                ),
              ],
            ),
          ),
          IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Chap: o'rtacha natija (och to'q sariq panel)
            Expanded(
              flex: 9,
              child: Container(
                padding: const EdgeInsets.fromLTRB(8, 16, 8, 14),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: dark
                        ? const [Color(0xFF2A1C16), Color(0xFF21160F)]
                        : const [Color(0xFFFFF4EE), Color(0xFFFFEBE0)],
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox(
                      width: 92,
                      height: 92,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          CircularProgressIndicator(
                            value: avg / 100,
                            strokeWidth: 9,
                            strokeCap: StrokeCap.round,
                            backgroundColor: dark
                                ? _kWhite.withOpacity(0.10)
                                : _kWhite,
                            valueColor:
                                const AlwaysStoppedAnimation<Color>(_kAccent),
                          ),
                          Center(
                            child: Text(
                              stats == null ? '—' : '$avg%',
                              style: TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.w900,
                                color: _kText,
                                letterSpacing: -0.8,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        _t(locale, 'avgScore'),
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: _kMuted,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 12),
            // O'ng: mavzular va masalalar
            Expanded(
              flex: 11,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  row(
                    icon: Icons.menu_book_rounded,
                    iconBg: dark
                        ? const Color(0xFF2A1C16)
                        : const Color(0xFFFFEEE6),
                    value: stats == null
                        ? '—'
                        : '${stats.completedTopicCount}/${stats.topicCount}',
                    caption: _t(locale, 'topics'),
                  ),
                  Divider(height: 1, thickness: 1, color: AppPalette.hairline),
                  row(
                    icon: Icons.check_rounded,
                    iconBg: AppPalette.iconBg,
                    value: stats == null
                        ? '—'
                        : _formatNumber(stats.solvedQuestionsCount),
                    caption: _t(locale, 'solved'),
                  ),
                ],
              ),
            ),
          ],
        ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Kunlik mukofot: chapda ketma-ket kunlar (qora panel), o'ngda 7 kunlik yo'l
  // ---------------------------------------------------------------------------
  Widget _buildDailyReward(String locale) {
    return FutureBuilder<Map<String, dynamic>?>(
      future: _dailyFuture,
      builder: (context, snapshot) {
        final data = snapshot.data;
        final days = (data?['days'] as List?)
                ?.whereType<Map>()
                .map((e) => Map<String, dynamic>.from(e))
                .toList() ??
            const <Map<String, dynamic>>[];
        // O'quvchi bo'lmasa yoki yuklanmasa — bo'lim ko'rsatilmaydi
        if (days.isEmpty) return const SizedBox.shrink();
        final todayDay = asInt(data!['today_day']);
        final claimedUntil = days.lastIndexWhere((d) => d['state'] == 'claimed');
        final left = days.length - todayDay;

        return Padding(
          padding: const EdgeInsets.only(top: _kGap),
          child: _tile(
            onTap: () => HapticFeedback.selectionClick(),
            padding: const EdgeInsets.all(10),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _dailyStreakPanel(locale, todayDay),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(0, 4, 2, 2),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    FittedBox(
                                      fit: BoxFit.scaleDown,
                                      alignment: Alignment.centerLeft,
                                      child: Text(
                                        _t(locale, 'dailyReward'),
                                        style: TextStyle(
                                          fontSize: 17,
                                          fontWeight: FontWeight.w900,
                                          color: _kText,
                                          letterSpacing: -0.4,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      _t(locale, 'dailySub'),
                                      maxLines: 2,
                                      style: const TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w500,
                                        color: _kMuted,
                                        height: 1.25,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 6),
                              _giftPill(locale, left),
                            ],
                          ),
                          const Spacer(),
                          const SizedBox(height: 12),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              for (var i = 0; i < days.length; i++)
                                Expanded(
                                  child: _dayStep(
                                    locale,
                                    days[i],
                                    index: i,
                                    count: days.length,
                                    claimedUntil: claimedUntil,
                                    isToday:
                                        asInt(days[i]['day']) == todayDay,
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  /// Chap qora panel: gol belgisi, "N-kun", "Ketma-ket kirish"
  Widget _dailyStreakPanel(String locale, int todayDay) {
    return Container(
      width: 104,
      decoration: BoxDecoration(
        color: _kMidnight,
        borderRadius: BorderRadius.circular(18),
        border: AppPalette.isDark
            ? Border.all(color: _kWhite.withOpacity(0.08))
            : null,
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          // Pastdan iliq to'q sariq nur
          Positioned(
            left: -30,
            right: -30,
            bottom: -70,
            child: IgnorePointer(
              child: Container(
                height: 130,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(colors: [
                    _kAccent.withOpacity(0.45),
                    _kAccent.withOpacity(0),
                  ]),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(6, 14, 6, 12),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: _kAccent.withOpacity(0.55),
                        blurRadius: 18,
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.sports_soccer_rounded,
                    size: 34,
                    color: _kAccent,
                  ),
                ),
                const SizedBox(height: 6),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    '$todayDay${_t(locale, 'dayN')}',
                    style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w900,
                      color: _kWhite,
                      letterSpacing: -0.8,
                      height: 1.1,
                    ),
                  ),
                ),
                const SizedBox(height: 2),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    _t(locale, 'streakIn'),
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: _kWhite.withOpacity(0.65),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// "🎁 Yana N kun" — 7-kundagi sovg'agacha
  Widget _giftPill(String locale, int left) {
    final text = left <= 0
        ? _t(locale, 'giftToday')
        : _t(locale, 'leftDays').replaceAll('{n}', '$left');
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 6, 10, 6),
      decoration: BoxDecoration(
        color: AppPalette.isDark
            ? const Color(0xFF2A1C16)
            : const Color(0xFFFFEEE6),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.card_giftcard_rounded, size: 15, color: _kAccent),
          const SizedBox(width: 5),
          Text(
            text,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
              color: _kAccent,
            ),
          ),
        ],
      ),
    );
  }

  /// Yo'ldagi bitta kun: doira (✓ / bugun / qulf / sovg'a) + ulovchi chiziq + nom
  Widget _dayStep(
    String locale,
    Map<String, dynamic> day, {
    required int index,
    required int count,
    required int claimedUntil,
    required bool isToday,
  }) {
    final n = asInt(day['day']);
    final claimed = day['state'] == 'claimed';
    final isLast = index == count - 1;
    const size = 26.0;

    Color lineColor(bool done) => done ? _kAccent : _kTrack;

    final Widget circle;
    if (isToday) {
      circle = Container(
        width: size + 4,
        height: size + 4,
        decoration: BoxDecoration(
          color: _kAccent,
          shape: BoxShape.circle,
          border: Border.all(color: _kAccent.withOpacity(0.25), width: 4),
          boxShadow: [
            BoxShadow(color: _kAccent.withOpacity(0.35), blurRadius: 8),
          ],
        ),
        child: Center(
          child: Container(
            width: 8,
            height: 8,
            decoration:
                const BoxDecoration(color: _kWhite, shape: BoxShape.circle),
          ),
        ),
      );
    } else if (claimed) {
      circle = Container(
        width: size,
        height: size,
        decoration:
            const BoxDecoration(color: _kAccent, shape: BoxShape.circle),
        child: const Icon(Icons.check_rounded, size: 16, color: _kWhite),
      );
    } else if (isLast) {
      circle = Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: AppPalette.isDark
              ? const Color(0xFF2A1C16)
              : const Color(0xFFFFEEE6),
          shape: BoxShape.circle,
        ),
        child: const Icon(Icons.card_giftcard_rounded,
            size: 15, color: _kAccent),
      );
    } else {
      circle = Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: AppPalette.iconBg,
          shape: BoxShape.circle,
        ),
        child: Icon(Icons.lock_rounded,
            size: 13, color: _kMuted.withOpacity(0.9)),
      );
    }

    return Column(
      children: [
        SizedBox(
          height: size + 6,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Container(
                      height: 3,
                      color: index == 0
                          ? Colors.transparent
                          : lineColor(index <= claimedUntil),
                    ),
                  ),
                  Expanded(
                    child: Container(
                      height: 3,
                      color: isLast
                          ? Colors.transparent
                          : lineColor(index < claimedUntil),
                    ),
                  ),
                ],
              ),
              circle,
            ],
          ),
        ),
        const SizedBox(height: 5),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            '$n${_t(locale, 'dayN')}',
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: isToday ? FontWeight.w900 : FontWeight.w600,
              color: isToday ? _kText : _kMuted,
            ),
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // Tarif plitkasi (ixcham): joriy tarif, tugash sanasi, qolgan kunlar.
  // Tarif yo'q / tugagan bo'lsa — tarif tanlashga chaqiradi.
  // ---------------------------------------------------------------------------
  Widget _buildTariffTile(String locale) {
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
        // Yuklanmagan va so'rov xato bilan tugagan — "…" o'rniga qayta urinish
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

        final String title = failed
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

        void retry() {
          HapticFeedback.lightImpact();
          TariffService.load(locale: locale);
        }

        return _tile(
          onTap: failed ? retry : _openTariffPlans,
          padding: const EdgeInsets.fromLTRB(16, 12, 14, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _label(_t(locale, 'yourPlan')),
              Row(
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        Flexible(
                          child: Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 26,
                              fontWeight: FontWeight.w800,
                              color: _kText,
                              letterSpacing: -0.8,
                              height: 1.2,
                            ),
                          ),
                        ),
                        if (hasPlan) ...[
                          const SizedBox(width: 8),
                          _badge(
                            _t(locale, isPaid ? 'active' : 'trial'),
                            _kAccent,
                            _kWhite,
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (!isLoading)
                    _pillButton(
                      label: _t(
                          locale,
                          failed ? 'retry' : (isPaid ? 'extend' : 'choose')),
                      onTap: failed ? retry : _openTariffPlans,
                      background: _kText,
                      foreground: AppPalette.onText,
                    ),
                ],
              ),
              if (hasPlan && progress != null) ...[
                const SizedBox(height: 10),
                _bar(value: progress, track: _kTrack, height: 6),
              ],
              if (caption.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  caption,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12.5, color: _kMuted),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  // ---------------------------------------------------------------------------
  // Umumiy kichik vidjetlar
  // ---------------------------------------------------------------------------
  Widget _tile({
    required Widget child,
    required VoidCallback onTap,
    Color? color,
    BorderSide side = BorderSide.none,
    EdgeInsets padding = const EdgeInsets.fromLTRB(16, 12, 12, 12),
  }) {
    return Material(
      color: color ?? _kSurface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(_kRadius),
        side: side,
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(padding: padding, child: child),
      ),
    );
  }

  Widget _label(String text) {
    return Text(
      text,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: const TextStyle(
        fontSize: 12.5,
        fontWeight: FontWeight.w500,
        color: _kMuted,
      ),
    );
  }

  Widget _badge(String text, Color background, Color foreground) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          color: foreground,
          letterSpacing: 0.2,
        ),
      ),
    );
  }

  Widget _bar({
    required double value,
    required Color track,
    double height = 4,
  }) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(height),
      child: SizedBox(
        height: height,
        child: LinearProgressIndicator(
          value: value.clamp(0.0, 1.0),
          backgroundColor: track,
          valueColor: const AlwaysStoppedAnimation(_kAccent),
        ),
      ),
    );
  }

  Widget _pillButton({
    required String label,
    required VoidCallback onTap,
    required Color background,
    required Color foreground,
    bool large = false,
    bool arrow = false,
  }) {
    return Material(
      color: background,
      shape: const StadiumBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: large ? 22 : 15,
            vertical: large ? 12 : 8,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: large ? 15 : 13.5,
                  fontWeight: FontWeight.w700,
                  color: foreground,
                ),
              ),
              if (arrow) ...[
                const SizedBox(width: 8),
                Icon(Icons.arrow_forward_rounded, size: 19, color: foreground),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
