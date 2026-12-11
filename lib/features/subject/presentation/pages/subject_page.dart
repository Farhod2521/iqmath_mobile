import 'dart:io' show Platform;
import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:gap/gap.dart';
import 'package:my_flutter_template/core/theme/app_palette.dart';
import 'package:my_flutter_template/core/widgets/hero_grid_painter.dart';
import 'package:my_flutter_template/features/main/presentation/widgets/custom_bottom_appbar.dart'
    show kMainNavBarHeight;
import 'package:my_flutter_template/core/utils/base_utils.dart';
import 'package:my_flutter_template/features/home/presentation/pages/home/widgets/payment_screen.dart';
import 'package:my_flutter_template/features/subject/data/models/subject_response.dart';
import 'package:my_flutter_template/features/subject/presentation/widget/topic_card.dart';
import 'package:my_flutter_template/generated/l10n.dart';
import 'package:my_flutter_template/router/app_routes.dart';
import 'package:my_flutter_template/router/name_routes.dart';
import '../../../../core/app_bloc/app_bloc.dart';
import '../bloc/subject_bloc/subject_bloc.dart';
import '../widget/book_card_widget.dart';
import 'package:flutter/material.dart';
import '../widget/subject_stats_widgets.dart';

bool _isGrade(String? className) =>
    className != null && RegExp(r'^\d+$').hasMatch(className);

/// Bitta fan bo'limi (Matematika, Algebra, ...) — sahifa va statistika uchun.
class _SubjectSection {
  final String title;
  final List<SubjectResponse> books;
  final List<SubjectResponse> graded; // faqat sinflarga bo'lingan, tartiblangan
  final SubjectTheme theme;

  _SubjectSection({
    required this.title,
    required this.books,
    required this.theme,
  }) : graded = books.where((b) => _isGrade(b.className)).toList()
          ..sort((a, b) =>
              int.parse(a.className!).compareTo(int.parse(b.className!)));

  int? get firstGrade =>
      graded.isEmpty ? null : int.parse(graded.first.className!);

  int? get lastGrade => graded.isEmpty ? null : int.parse(graded.last.className!);
}

class SubjectPage extends StatefulWidget {
  const SubjectPage({super.key});

  @override
  State<SubjectPage> createState() => _SubjectPageState();
}

class _SubjectPageState extends State<SubjectPage> {
  final Map<int, GlobalKey> _sectionKeys = {};

  /// Statistika kartasida ko'rsatilayotgan fan (sections indeksi)
  int? _selectedStats;

  @override
  void initState() {
    super.initState();
    context.read<SubjectBloc>().add(GetSubjectEvent());
  }

  Future<void> _refreshData() async {
    context.read<SubjectBloc>().add(GetSubjectEvent());
    await Future.delayed(const Duration(milliseconds: 500));
  }

  GlobalKey _keyFor(int index) =>
      _sectionKeys.putIfAbsent(index, () => GlobalKey());

  List<_SubjectSection> _buildSections(
    Map<String, List<SubjectResponse>>? grouped,
    String? locale,
  ) {
    final entries = (grouped ?? {}).entries.toList();
    return [
      for (var i = 0; i < entries.length; i++)
        _SubjectSection(
          title: BaseFunctions.getLanguageText(
            languageCode: locale,
            uz: entries[i].key,
            ru: entries[i].value.isNotEmpty
                ? (entries[i].value.first.nameRu ?? entries[i].key)
                : entries[i].key,
          ),
          books: entries[i].value,
          theme: SubjectTheme.of(
            entries[i].value.isNotEmpty
                ? (entries[i].value.first.nameUz ?? entries[i].key)
                : entries[i].key,
            i,
          ),
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final localization = AppLocalization.of(context);
    // Ichki navigator MediaQuery padding'ini olib tashlaydi —
    // tizim chetlari to'g'ridan-to'g'ri ekrandan olinadi (bosh sahifa kabi).
    final viewPadding = MediaQueryData.fromView(View.of(context)).padding;
    final navHeight =
        kMainNavBarHeight + (Platform.isIOS ? 0.0 : viewPadding.bottom);

    return BlocBuilder<AppBloc, AppState>(
      builder: (context, appState) {
        final locale = appState.appLocale;
        return BlocConsumer<SubjectBloc, SubjectState>(
          listener: (context, state) {},
          builder: (context, state) {
            final sections = _buildSections(state.groupedSubjects, locale);
            final statsSections = [
              for (var i = 0; i < sections.length; i++)
                if (sections[i].graded.isNotEmpty) i,
            ];
            final isLoading = state.status == SubjectStateStatus.loading;
            final selectedStats = statsSections.contains(_selectedStats)
                ? _selectedStats!
                : (statsSections.isEmpty ? 0 : statsSections.first);

            // Hero'dagi umumiy xulosa: barcha fanlar bo'yicha yakunlangan darslar
            num allTotal = 0, allDone = 0;
            for (final sec in sections) {
              for (final b in sec.graded) {
                allTotal += b.topicsCount ?? 0;
                allDone += b.completedTopics ?? 0;
              }
            }

            return AnnotatedRegion<SystemUiOverlayStyle>(
              value: SystemUiOverlayStyle.light,
              child: Scaffold(
                backgroundColor: AppPalette.sheet,
                body: CustomScrollView(
                  physics: const BouncingScrollPhysics(
                    parent: AlwaysScrollableScrollPhysics(),
                  ),
                  slivers: [
                    SliverToBoxAdapter(
                      child: _buildHero(
                        localization.subjects,
                        BaseFunctions.getLanguageText(
                          languageCode: locale,
                          uz: 'Darsliklar, mashqlar va progress',
                          ru: 'Учебники, задания и прогресс',
                        ),
                        viewPadding.top,
                        summary: allTotal > 0
                            ? (
                                percent: subjectPercent(allDone, allTotal),
                                text: BaseFunctions.getLanguageText(
                                  languageCode: locale,
                                  uz: '${allDone.toInt()}/${allTotal.toInt()} dars',
                                  ru: '${allDone.toInt()}/${allTotal.toInt()} уроков',
                                ),
                              )
                            : null,
                      ),
                    ),
                    CupertinoSliverRefreshControl(onRefresh: _refreshData),
                    // Barcha bo'limlar bitta blokda quriladi — "Barchasini
                    // ko'rish" bosilganda istalgan bo'limga aylantirish uchun
                    // ularning hammasi doim chizilgan bo'lishi kerak.
                    SliverToBoxAdapter(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (isLoading && sections.isEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 80),
                              child: Column(
                                children: [
                                  const CupertinoActivityIndicator(radius: 14),
                                  const SizedBox(height: 14),
                                  Text(
                                    localization.loading,
                                    style: const TextStyle(
                                      fontSize: 14,
                                      color: AppPalette.muted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          if (statsSections.isNotEmpty) ...[
                            if (statsSections.length > 1)
                              _buildSubjectChips(sections, statsSections,
                                  selectedStats),
                            Padding(
                              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                              child: AnimatedSwitcher(
                                duration: const Duration(milliseconds: 220),
                                child: _StatsCard(
                                  key: ValueKey(selectedStats),
                                  section: sections[selectedStats],
                                  locale: locale,
                                ),
                              ),
                            ),
                          ],
                          // Tanlangan fan bo'limi birinchi chiqadi — sahifa
                          // joyidan qimirlamaydi, faqat ro'yxat tartibi o'zgaradi
                          for (final i in [
                            if (statsSections.isNotEmpty) selectedStats,
                            for (var k = 0; k < sections.length; k++)
                              if (statsSections.isEmpty || k != selectedStats) k,
                          ])
                            _CategorySection(
                              key: _keyFor(i),
                              section: sections[i],
                              locale: locale,
                              onRefresh: _refreshData,
                            ),
                        ],
                      ),
                    ),
                    SliverGap(navHeight + 80),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  /// Fan tanlash chiplari: tanlangani qora, qolganlari oq.
  Widget _buildSubjectChips(
    List<_SubjectSection> sections,
    List<int> statsSections,
    int selected,
  ) {
    Widget chip(int i) {
      final on = i == selected;
      return Material(
        color: on ? AppPalette.text : AppPalette.surface,
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () {
            if (on) return;
            HapticFeedback.selectionClick();
            setState(() => _selectedStats = i);
          },
          child: Container(
            height: 44,
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Text(
              sections[i].title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: on ? AppPalette.onText : AppPalette.text,
              ),
            ),
          ),
        ),
      );
    }

    // 3 tagacha fan — teng kenglikda, ko'p bo'lsa — gorizontal aylantiriladi
    if (statsSections.length <= 3) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
        child: Row(
          children: [
            for (var k = 0; k < statsSections.length; k++) ...[
              if (k > 0) const SizedBox(width: 8),
              Expanded(child: chip(statsSections[k])),
            ],
          ],
        ),
      );
    }
    return SizedBox(
      height: 48,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
        itemCount: statsSections.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, k) => chip(statsSections[k]),
      ),
    );
  }

  /// Qora sarlavha (bosh sahifadagi hero uslubida): logo, sahifa nomi,
  /// umumiy progress chipi va och varaqning yumaloq yuqori burchaklari.
  Widget _buildHero(
    String title,
    String subtitle,
    double topInset, {
    ({int percent, String text})? summary,
  }) {
    return ColoredBox(
      color: AppPalette.midnight,
      child: Stack(
        children: [
          const Positioned.fill(
            child: CustomPaint(painter: HeroGridPainter()),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(20, topInset + 14, 20, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Logo: iQ MATH
                    Row(
                      children: [
                        Container(
                          height: 30,
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: AppPalette.accent,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Text(
                            'iQ',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                              height: 1,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Text(
                          'MATH',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 38,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                  letterSpacing: -1.4,
                                  height: 1.05,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                subtitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                  color: Colors.white.withValues(alpha: 0.65),
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (summary != null) ...[
                          const SizedBox(width: 10),
                          Padding(
                            padding: const EdgeInsets.only(bottom: 18),
                            child: _summaryChip(summary.percent, summary.text),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 26),
              Container(
                height: 24,
                decoration: BoxDecoration(
                  color: AppPalette.sheet,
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

  /// "◯ 4% · 9/482 dars" — umumiy progress chipi
  Widget _summaryChip(int percent, String text) {
    return Container(
      height: 40,
      padding: const EdgeInsets.fromLTRB(10, 0, 14, 0),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 22,
            height: 22,
            child: CustomPaint(
              painter: RingPainter(
                // Juda kichik foiz ham ko'rinsin
                value: percent == 0 ? 0 : math.max(percent, 4) / 100,
                color: AppPalette.accent,
                stroke: 3.5,
                track: Colors.white.withValues(alpha: 0.15),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '$percent% · $text',
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              color: Colors.white,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════ Statistika kartasi ═══════════════════════════

/// Fan turi bo'yicha umumiy statistika: darslar holati va sinflar kesimidagi
/// progress (umumiy SubjectStatsCard asosida, saytdagi StatsCard).
class _StatsCard extends StatelessWidget {
  final _SubjectSection section;
  final String? locale;

  const _StatsCard({
    super.key,
    required this.section,
    required this.locale,
  });

  String _t(String uz, String ru) =>
      BaseFunctions.getLanguageText(languageCode: locale, uz: uz, ru: ru);

  @override
  Widget build(BuildContext context) {
    final graded = section.graded;
    final total = graded.fold<num>(0, (s, b) => s + (b.topicsCount ?? 0));
    final completed =
        graded.fold<num>(0, (s, b) => s + (b.completedTopics ?? 0));
    final inProgress =
        graded.fold<num>(0, (s, b) => s + (b.inProgressTopics ?? 0));
    final notStarted = math.max<num>(0, total - completed - inProgress);

    final first = section.firstGrade;
    final last = section.lastGrade;

    return SubjectStatsCard(
      title: section.title,
      theme: section.theme,
      gradesLabel: first == last
          ? _t('$first-sinf uchun', 'Для $first класса')
          : _t('$first-$last sinflar uchun', 'Для $first-$last классов'),
      overall: subjectPercent(completed, total),
      overallLabel: _t('Umumiy progress', 'Общий прогресс'),
      legend: [
        StatsLegendItem(
            color: AppPalette.text,
            label: _t('Jami darslar', 'Всего уроков'),
            value: total),
        StatsLegendItem(
            color: AppPalette.accent,
            label: _t('Yakunlangan', 'Завершено'),
            value: completed),
        StatsLegendItem(
            color: AppPalette.accent.withValues(alpha: 0.45),
            label: _t('Davom etilmoqda', 'В процессе'),
            value: inProgress),
        StatsLegendItem(
            color: AppPalette.track,
            label: _t('Boshlanmagan', 'Не начато'),
            value: notStarted),
      ],
      grades: [
        for (final b in graded)
          (
            label: b.className!,
            value: subjectPercent(b.completedTopics ?? 0, b.topicsCount ?? 0),
          ),
      ],
      gradeLabelBuilder: (g) => _t('$g-sinf', '$g класс'),
      // Default yopiq: faqat sinflar foizlari; bosilganda batafsil ochiladi
      collapsible: true,
    );
  }
}


// ═══════════════════════════ Fan bo'limi va kartalar ═══════════════════════════

class _CategorySection extends StatelessWidget {
  final _SubjectSection section;
  final String? locale;
  final VoidCallback onRefresh;

  const _CategorySection({
    super.key,
    required this.section,
    required this.locale,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    final books = section.books;
    final first = section.firstGrade;
    final last = section.lastGrade;
    final subtitle = first == null
        ? ''
        : first == last
            ? BaseFunctions.getLanguageText(
                languageCode: locale,
                uz: '$first-sinf uchun darsliklar va mashqlar',
                ru: 'Учебники и задания для $first класса',
              )
            : BaseFunctions.getLanguageText(
                languageCode: locale,
                uz: '$first-$last sinflar uchun darsliklar va mashqlar',
                ru: 'Учебники и задания для $first-$last классов',
              );

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 28, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Sarlavha: rangli chiziq, nom va izoh
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                margin: const EdgeInsets.only(top: 3),
                width: 5,
                height: 28,
                decoration: BoxDecoration(
                  color: section.theme.accent,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      section.title,
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: AppPalette.text,
                        letterSpacing: -0.5,
                      ),
                    ),
                    if (subtitle.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: const TextStyle(
                            fontSize: 12.5, color: AppPalette.muted),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // 2 ustunli setka; bir qatordagi kartalar balandligi teng
          for (var row = 0; row < books.length; row += 2)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(child: _buildCard(books[row])),
                    const SizedBox(width: 12),
                    Expanded(
                      child: row + 1 < books.length
                          ? _buildCard(books[row + 1])
                          : const SizedBox.shrink(),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildCard(SubjectResponse book) {
    final grade = book.className ?? '';
    final isRu = locale == 'ru';
    return BookCard(
      isOpen: book.isOpen ?? true,
      requiresPro: book.requiresPro,
      title: BaseFunctions.getLanguageText(
        languageCode: locale,
        uz: book.nameUz ?? '',
        ru: book.nameRu ?? '',
      ),
      gradeLabel: _isGrade(grade) ? (isRu ? '$grade-класс' : '$grade-sinf') : grade,
      topicsCount: book.topicsCount?.toInt() ?? 0,
      questionsCount: book.questionsCount?.toInt() ?? 0,
      progress: math.min(100, math.max(0, book.progress?.round() ?? 0)),
      accentColor: section.theme.accent,
      softColor: section.theme.soft,
      locale: locale,
      imagePath: 'https://api.iqmath.uz${book.imageUz ?? ''}',
      id: book.id.toString(),
      isDiagnostic: book.isDiagnostOpen ?? false,
      onRefresh: onRefresh,
    );
  }
}

class BookCard extends StatefulWidget {
  final String title;
  final String gradeLabel;
  final int topicsCount;
  final int questionsCount;
  final int progress;
  final Color accentColor;
  final Color softColor;
  final String? locale;
  final String imagePath;
  final String id;
  final bool isOpen;
  // Start tarifida tanlanmagan fan — "Start Pro" belgisi bilan yopiq
  final bool requiresPro;
  final bool isDiagnostic;
  final VoidCallback onRefresh;

  const BookCard({
    super.key,
    required this.title,
    required this.gradeLabel,
    required this.topicsCount,
    required this.questionsCount,
    required this.progress,
    required this.accentColor,
    required this.softColor,
    this.locale,
    required this.imagePath,
    required this.id,
    required this.isOpen,
    this.requiresPro = false,
    required this.isDiagnostic,
    required this.onRefresh,
  });

  @override
  State<BookCard> createState() => _BookCardState();
}

class _BookCardState extends State<BookCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 150),
      vsync: this,
    );
    _scaleAnimation = Tween<double>(
      begin: 1.0,
      end: 0.96,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    ));
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  void _showDiagnosticDialog() {
    showCupertinoModalPopup<void>(
      context: context,
      builder: (BuildContext context) {
        return BlocBuilder<AppBloc, AppState>(
          builder: (context, appState) {
            return Material(
              color: Colors.transparent,
              child: Container(
                decoration: BoxDecoration(
                  color: AppPalette.surface,
                  borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(20)),
                ),
                child: SafeArea(
                  top: false,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Drag indicator
                      Container(
                        margin: const EdgeInsets.only(top: 12, bottom: 8),
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: AppPalette.track,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),

                      // Icon
                      Container(
                        margin: const EdgeInsets.symmetric(vertical: 20),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppPalette.accent.withValues(alpha: 0.12),
                          shape: BoxShape.circle,
                        ),
                        child: Image.asset(
                          'assets/images/shield_icon.png',
                          width: 64,
                          height: 64,
                          errorBuilder: (context, error, stackTrace) {
                            return const Icon(
                              CupertinoIcons.checkmark_shield_fill,
                              size: 48,
                              color: AppPalette.accent,
                            );
                          },
                        ),
                      ),

                      // Title
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        child: Text(
                          BaseFunctions.getLanguageText(
                            languageCode: appState.appLocale,
                            uz: "Diagnostika testini boshlang",
                            ru: "Начните диагностический тест",
                          ),
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            color: AppPalette.text,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),

                      const SizedBox(height: 12),

                      // Description
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 32),
                        child: Text(
                          BaseFunctions.getLanguageText(
                            languageCode: appState.appLocale,
                            uz: "Bilimlar darajasini aniqlash uchun diagnostika testini yechishingiz lozim",
                            ru: "Вам необходимо пройти диагностический тест для определения уровня знаний",
                          ),
                          style: const TextStyle(
                            fontSize: 15,
                            color: AppPalette.muted,
                            height: 1.4,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),

                      const SizedBox(height: 24),

                      // Buttons
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Column(
                          children: [
                            // Start button
                            CupertinoButton(
                              padding: EdgeInsets.zero,
                              onPressed: () async {
                                Navigator.pop(context);
                                HapticFeedback.mediumImpact();
                                await Navigator.pushNamed(
                                  mainRootNavigatorKey.currentContext!,
                                  Routes.questions,
                                  arguments: QuestionPageArguments(
                                    topic: null,
                                    isDiagnostic: true,
                                    taskName: widget.title,
                                    subjectId: widget.id,
                                  ),
                                ).then((value) {
                                  widget.onRefresh();
                                });
                              },
                              child: Container(
                                width: double.infinity,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 16),
                                decoration: ShapeDecoration(
                                  color: AppPalette.text,
                                  shape: const StadiumBorder(),
                                ),
                                child: Text(
                                  BaseFunctions.getLanguageText(
                                    languageCode: appState.appLocale,
                                    uz: "Boshlash",
                                    ru: "Начать",
                                  ),
                                  style: TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w700,
                                    color: AppPalette.onText,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ),
                            ),

                            const SizedBox(height: 8),

                            // Cancel button
                            CupertinoButton(
                              onPressed: () {
                                Navigator.pop(context);
                              },
                              child: Text(
                                BaseFunctions.getLanguageText(
                                  languageCode: appState.appLocale,
                                  uz: "Bekor qilish",
                                  ru: "Отмена",
                                ),
                                style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w600,
                                  color: AppPalette.muted,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 8),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _handleTap() {
    if (!widget.isOpen) {
      // Agar ochilmagan bo'lsa, tarif rejasi ekraniga o'tish
      Navigator.push(
        mainRootNavigatorKey.currentContext!,
        MaterialPageRoute(
          builder: (context) => const TarifRejasiScreen(),
        ),
      );
    } else if (!widget.isDiagnostic) {
      // Agar diagnostika yechilmagan bo'lsa, dialog ko'rsatish
      _showDiagnosticDialog();
    } else {
      // Agar hammasi ok bo'lsa, oddiy subject detail ga o'tish
      Navigator.pushNamed(
        mainRootNavigatorKey.currentContext!,
        Routes.subjectDetail,
        arguments: SubjectDetailArguments(
          id: widget.id,
          subjectName: widget.title,
        ),
      ).then((value) {
        if (value.toString() == 'Telegram') {
          Navigator.pushNamed(
            mainRootNavigatorKey.currentContext!,
            Routes.telegramBot,
          );
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isRu = widget.locale == 'ru';
    final accent = widget.accentColor;

    return GestureDetector(
      onTapDown: (_) => _animationController.forward(),
      onTapUp: (_) {
        _animationController.reverse();
        _handleTap();
      },
      onTapCancel: () => _animationController.reverse(),
      child: ScaleTransition(
        scale: _scaleAnimation,
        child: Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: AppPalette.surface,
            borderRadius: BorderRadius.circular(22),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Muqova — ilovaning o'zida chiziladi (server rasmi o'rniga):
              // qora fon, sinf raqami, to'q sariq aksent, fanga mos belgilar
              ClipRRect(
                borderRadius: BorderRadius.circular(17),
                child: AspectRatio(
                  aspectRatio: 1920 / 819,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      BookCover(
                        subject: widget.title,
                        gradeLabel: widget.gradeLabel,
                      ),
                      if (!widget.isOpen)
                        Container(
                          color: Colors.black.withOpacity(0.2),
                          alignment: Alignment.center,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 36,
                                height: 36,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.92),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(CupertinoIcons.lock_fill,
                                    size: 16, color: AppPalette.ink),
                              ),
                              if (widget.requiresPro) ...[
                                const SizedBox(height: 4),
                                _startProBadge(),
                              ],
                            ],
                          ),
                        ),
                      if (widget.requiresPro)
                        Positioned(
                          left: 6,
                          top: 6,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 7, vertical: 2),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.95),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              isRu ? 'Неактивно' : 'Faol emas',
                              style: const TextStyle(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF5B6478),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),

              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(6, 10, 6, 6),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Sinf, fan nomi va strelka
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  widget.gradeLabel,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.w800,
                                    color: AppPalette.text,
                                    letterSpacing: -0.3,
                                    height: 1.15,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  widget.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                    color: AppPalette.muted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 6),
                          Container(
                            width: 30,
                            height: 30,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: widget.isOpen
                                  ? AppPalette.text
                                  : AppPalette.iconBg,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              widget.isOpen
                                  ? Icons.arrow_forward_rounded
                                  : CupertinoIcons.lock_fill,
                              size: 15,
                              color: widget.isOpen
                                  ? AppPalette.onText
                                  : AppPalette.muted,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),

                      if (widget.requiresPro) ...[
                        Text(
                          isRu
                              ? 'Все предметы — в тарифе Start Pro'
                              : 'Start Pro tarifida istalgan fan ochiq',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                            color: AppPalette.accent,
                            height: 1.25,
                          ),
                        ),
                        const SizedBox(height: 6),
                      ],

                      // Dars va mashq soni — bitta qatorda, kesilmasdan
                      _stat(
                        CupertinoIcons.book,
                        '${widget.topicsCount} ${isRu ? 'урок' : 'dars'}'
                        ' · ${widget.questionsCount} ${isRu ? 'пример' : 'mashq'}',
                      ),
                      const Spacer(),
                      const SizedBox(height: 10),

                      // Progress
                      Row(
                        children: [
                          Expanded(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(4),
                              child: LinearProgressIndicator(
                                value: widget.progress / 100,
                                minHeight: 6,
                                backgroundColor: AppPalette.track,
                                valueColor: AlwaysStoppedAnimation(accent),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '${widget.progress}%',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: AppPalette.text,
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
  }

  Widget _startProBadge() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: AppPalette.midnight,
        borderRadius: BorderRadius.circular(20),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(CupertinoIcons.star_fill, size: 10, color: AppPalette.accent),
          SizedBox(width: 3),
          Text(
            'Start Pro',
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  Widget _stat(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, size: 14, color: AppPalette.muted),
        const SizedBox(width: 5),
        Expanded(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              text,
              maxLines: 1,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: AppPalette.muted,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
