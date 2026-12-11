import 'dart:io' show Platform;
import 'dart:math' as math;

import 'package:flutter/cupertino.dart' show showCupertinoDialog;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:my_flutter_template/core/app_bloc/app_bloc.dart';
import 'package:my_flutter_template/core/local_source/local_source.dart';
import 'package:my_flutter_template/core/theme/app_palette.dart';
import 'package:my_flutter_template/core/widgets/dash_ui.dart' show asInt;
import 'package:my_flutter_template/core/widgets/hero_grid_painter.dart';
import 'package:my_flutter_template/core/widgets/swords_icon.dart';
import 'package:my_flutter_template/features/home/presentation/pages/home/widgets/payment_screen.dart'
    show TarifRejasiScreen;
import 'package:my_flutter_template/features/home/presentation/widgets/notifications_popup.dart';
import 'package:my_flutter_template/features/home_dashboard/data/models/home_dashboard_model.dart';
import 'package:my_flutter_template/features/home_dashboard/domain/usecases/get_home_dashboard_usecase.dart';
import 'package:my_flutter_template/features/liga/liga_api.dart';
import 'package:my_flutter_template/features/main/presentation/bloc/main_bloc.dart';
import 'package:my_flutter_template/features/main/presentation/widgets/custom_bottom_appbar.dart'
    show kMainNavBarHeight;
import 'package:my_flutter_template/features/main/presentation/widgets/quich_math_feature.dart'
    show QuickMathDialog;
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

/// Bento qismining balandligi (Battle | Liga + Bugungi maqsad).
const double _kBentoHeight = 172;

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late Future<HomeDashboardModel?> _dashboardFuture;
  late Future<Map<String, dynamic>?> _ligaFuture;

  @override
  void initState() {
    super.initState();
    _dashboardFuture = _loadDashboard();
    _ligaFuture = _loadLiga();
    GolStore.refresh();
  }

  Future<HomeDashboardModel?> _loadDashboard() async {
    final result =
        await sl<GetHomeDashboardUseCase>()(GetHomeDashboardParams());
    return result.fold((_) => null, (data) => data);
  }

  Future<Map<String, dynamic>?> _loadLiga() async {
    try {
      return await LigaApi.current();
    } catch (_) {
      return null;
    }
  }

  Future<void> _refresh() async {
    HapticFeedback.lightImpact();
    setState(() {
      _dashboardFuture = _loadDashboard();
      _ligaFuture = _loadLiga();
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

  /// Suzuvchi f(x) tugmasi bosh sahifada yashirin — shu plitka uning o'rnida.
  void _openQuickMath() {
    HapticFeedback.lightImpact();
    showCupertinoDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const QuickMathDialog(),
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
      'noPlan': "Tarif yo'q",
      'noPlanSub': 'Barcha darslar ochiladi',
      'daysLeft': 'kun qoldi',
      'until': 'gacha',
      'extend': 'Uzaytirish',
      'choose': 'Tarif tanlash',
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
      'noPlan': 'Нет тарифа',
      'noPlanSub': 'Откроются все уроки',
      'daysLeft': 'дн. осталось',
      'until': 'до',
      'extend': 'Продлить',
      'choose': 'Выбрать тариф',
      'loadFailed': 'Не загружено',
      'loadFailedSub': 'Проверьте интернет и попробуйте снова',
      'retry': 'Повторить',
    };
    return (locale == 'ru' ? ru : uz)[key] ?? key;
  }

  // ---------------------------------------------------------------------------
  // Sahifa: hamma narsa bitta ekranga sig'adi (aylantirish yo'q).
  // Faqat juda past ekranlarda bento eng kichik o'lchamida qolib,
  // sahifa aylantiriladigan bo'ladi.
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
                      SliverFillRemaining(
                        hasScrollBody: false,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // Ortiqcha bo'sh joyni hero oladi — pastdagi
                            // kartalar doim o'z tabiiy o'lchamida qoladi.
                            Expanded(
                              child: _buildHero(locale, data, viewPadding.top),
                            ),
                            Padding(
                              padding: EdgeInsets.fromLTRB(
                                _kSide,
                                0,
                                _kSide,
                                navHeight + 12,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  SizedBox(
                                    height: _kBentoHeight,
                                    child: _buildBento(locale, data?.header),
                                  ),
                                  const SizedBox(height: _kGap),
                                  _buildQuickActions(locale),
                                  const SizedBox(height: _kGap),
                                  _buildTariffTile(locale),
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
          const Positioned.fill(
            child: CustomPaint(painter: HeroGridPainter()),
          ),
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
                    _streakChip(header?.streakDays ?? 0),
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

  Widget _streakChip(int days) {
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
            Icons.local_fire_department_rounded,
            size: 21,
            color: _kAccent,
          ),
          const SizedBox(width: 5),
          Text(
            '$days',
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
  // BENTO: Battle (katta qora) + Liga + Bugungi maqsad.
  // Bo'sh qolgan balandlikni to'liq egallaydi.
  // ---------------------------------------------------------------------------
  Widget _buildBento(String locale, HomeHeaderModel? header) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(child: _battleTile(locale)),
        const SizedBox(width: _kGap),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: _ligaTile(locale)),
              const SizedBox(height: _kGap),
              Expanded(child: _goalTile(locale, header)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _battleTile(String locale) {
    return _tile(
      color: _kMidnight,
      side: AppPalette.darkTileSide,
      onTap: () => _pushRoute(Routes.battle),
      padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SwordsIcon(size: 32, color: _kWhite),
              const Spacer(),
              _badge(_t(locale, 'new'), _kAccent, _kWhite),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            _t(locale, 'battle'),
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              color: _kWhite,
              letterSpacing: -0.6,
              height: 1.15,
            ),
          ),
          Text(
            _t(locale, 'battleSub'),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12.5,
              color: _kWhite.withOpacity(0.65),
            ),
          ),
          const Spacer(),
          _pillButton(
            label: _t(locale, 'battleStart'),
            onTap: () => _pushRoute(Routes.battle),
            background: _kWhite,
            foreground: _kInk,
          ),
        ],
      ),
    );
  }

  Widget _ligaTile(String locale) {
    return _tile(
      onTap: () => _pushRoute(Routes.liga),
      child: FutureBuilder<Map<String, dynamic>?>(
        future: _ligaFuture,
        builder: (context, snapshot) {
          final data = snapshot.data;
          final joined = data?['joined'] == true;
          final rank =
              joined && data?['rank'] != null ? asInt(data!['rank']) : null;
          final points = joined ? asInt(data!['points']) : null;
          final loading = snapshot.connectionState == ConnectionState.waiting;

          return Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _label(_t(locale, 'liga')),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(
                            loading ? '…' : (rank != null ? '#$rank' : '—'),
                            style: TextStyle(
                              fontSize: 32,
                              fontWeight: FontWeight.w800,
                              color: _kText,
                              letterSpacing: -1,
                              height: 1.15,
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                          ),
                          if (!loading) ...[
                            const SizedBox(width: 6),
                            Text(
                              rank != null
                                  ? '$points ${_t(locale, 'points')}'
                                  : _t(locale, 'ligaJoin'),
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: _kAccent,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.emoji_events_outlined,
                size: 30,
                color: _kText,
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _goalTile(String locale, HomeHeaderModel? header) {
    final done = header?.dailyDone ?? 0;
    final target = header?.dailyTarget ?? 5;
    final dots = math.min(target, 7);
    final lit = math.min(done, dots);

    return _tile(
      onTap: () => _switchMainPage(MainPages.subjects),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _label(_t(locale, 'goal')),
          const SizedBox(height: 4),
          Row(
            children: [
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    '$done/$target ${_t(locale, 'problems')}',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: _kText,
                      letterSpacing: -0.3,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              for (var i = 0; i < dots; i++)
                Container(
                  width: 7,
                  height: 7,
                  margin: EdgeInsets.only(left: i == 0 ? 0 : 4),
                  decoration: BoxDecoration(
                    color: i < lit ? _kAccent : _kTrack,
                    shape: BoxShape.circle,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Tezkor tugmalar: 4 ta kichik plitka
  // ---------------------------------------------------------------------------
  Widget _buildQuickActions(String locale) {
    final items = <(Widget, String, VoidCallback)>[
      (
        Icon(Icons.menu_book_outlined, size: 26, color: _kText),
        _t(locale, 'courses'),
        () => _switchMainPage(MainPages.subjects),
      ),
      (
        Icon(Icons.track_changes_rounded, size: 26, color: _kText),
        _t(locale, 'diagnostics'),
        () => _switchMainPage(MainPages.diagnostics),
      ),
      (
        Icon(Icons.calculate_outlined, size: 26, color: _kText),
        _t(locale, 'calculator'),
        () => _pushRoute(Routes.calculator),
      ),
      (
        Text(
          'f(x)',
          style: TextStyle(
            fontSize: 20,
            fontStyle: FontStyle.italic,
            fontWeight: FontWeight.w500,
            color: _kText,
            fontFamily: 'serif',
            height: 1.1,
          ),
        ),
        _t(locale, 'quickMath'),
        _openQuickMath,
      ),
    ];

    return Row(
      children: [
        for (var i = 0; i < items.length; i++) ...[
          if (i > 0) const SizedBox(width: _kGap),
          Expanded(
            child: _tile(
              onTap: items[i].$3,
              padding: const EdgeInsets.fromLTRB(4, 16, 4, 13),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(height: 28, child: Center(child: items[i].$1)),
                  const SizedBox(height: 9),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      items[i].$2,
                      maxLines: 1,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: _kText,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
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
