import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:my_flutter_template/core/app_bloc/app_bloc.dart';
import 'package:my_flutter_template/core/theme/app_palette.dart';
import 'package:my_flutter_template/features/battle/domain/usecases/battle_usecases.dart';
import 'package:my_flutter_template/features/battle/presentation/blocs/setup/battle_setup_bloc.dart';
import 'package:my_flutter_template/features/battle/presentation/page_args/battle_room_page_args.dart';
import 'package:my_flutter_template/features/battle/presentation/widgets/battle_level_badge.dart';
import 'package:my_flutter_template/injector_container.dart';
import 'package:my_flutter_template/router/name_routes.dart';

class BattleLandingPage extends StatelessWidget {
  const BattleLandingPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => BattleSetupBloc(
        getBattleSubjectsUseCase: sl<GetBattleSubjectsUseCase>(),
        getBattleGradeStatsUseCase: sl<GetBattleGradeStatsUseCase>(),
        getBattleRatingUseCase: sl<GetBattleRatingUseCase>(),
        createBattleRoomUseCase: sl<CreateBattleRoomUseCase>(),
        joinBattleRoomUseCase: sl<JoinBattleRoomUseCase>(),
      )..add(const LoadBattleSetupEvent()),
      child: const _BattleLandingView(),
    );
  }
}

class _BattleLandingView extends StatefulWidget {
  const _BattleLandingView();

  @override
  State<_BattleLandingView> createState() => _BattleLandingViewState();
}

class _BattleLandingViewState extends State<_BattleLandingView> {
  int _mode = 0; // 0 = xona yaratish, 1 = xonaga qo'shilish
  final _codeController = TextEditingController();
  bool _showAllRules = false;
  bool _gradeExpanded = true;

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  void _switchTab(int index) {
    if (_mode == index) return;
    HapticFeedback.selectionClick();
    setState(() => _mode = index);
  }

  /// Kartalar uchun umumiy bezak: oq (qorong'ida to'q) fon, yengil soya.
  BoxDecoration _cardDecoration({double radius = 24}) {
    return BoxDecoration(
      color: AppPalette.surface,
      borderRadius: BorderRadius.circular(radius),
      border: AppPalette.isDark
          ? Border.all(color: AppPalette.hairline)
          : null,
      boxShadow: AppPalette.isDark
          ? null
          : [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 18,
                offset: const Offset(0, 6),
              ),
            ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AppBloc, AppState>(
      builder: (context, appState) {
        final locale = appState.appLocale ?? 'uz';
        final viewPadding = MediaQueryData.fromView(View.of(context)).padding;

        return BlocConsumer<BattleSetupBloc, BattleSetupState>(
          listenWhen: (previous, current) =>
              previous.readyRoomId != current.readyRoomId &&
              current.readyRoomId != null,
          listener: (context, state) {
            Navigator.of(context).pushReplacementNamed(
              Routes.battleRoom,
              arguments: BattleRoomPageArgs(roomId: state.readyRoomId!),
            );
          },
          builder: (context, state) {
            final loading = state.status == BattleSetupStatus.loading;
            return AnnotatedRegion<SystemUiOverlayStyle>(
              value: SystemUiOverlayStyle.light,
              child: Scaffold(
                backgroundColor: AppPalette.sheet,
                body: RefreshIndicator(
                  color: AppPalette.accent,
                  edgeOffset: viewPadding.top,
                  onRefresh: () async {
                    context
                        .read<BattleSetupBloc>()
                        .add(const LoadBattleSetupEvent());
                  },
                  child: ListView(
                    padding: EdgeInsets.only(bottom: 32 + viewPadding.bottom),
                    children: [
                      _header(context, state, locale, viewPadding.top),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
                        child: loading
                            ? const Padding(
                                padding: EdgeInsets.only(top: 60),
                                child: Center(
                                  child: CircularProgressIndicator(
                                    color: AppPalette.accent,
                                  ),
                                ),
                              )
                            : Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  if (state.errorMessage != null)
                                    _errorBanner(state.errorMessage!.message),
                                  _statsRow(state, locale),
                                  const SizedBox(height: 16),
                                  _setupCard(context, state, locale),
                                  const SizedBox(height: 16),
                                  _rulesCard(locale),
                                ],
                              ),
                      ),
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

  // ---------------------------------------------------------------------
  // Qora sarlavha: yuqori panel + reyting bloki + varaq cheti
  // ---------------------------------------------------------------------
  Widget _header(
    BuildContext context,
    BattleSetupState state,
    String locale,
    double topInset,
  ) {
    final rating = state.rating;
    return Container(
      color: AppPalette.midnight,
      child: Stack(
        children: [
          // Fon bezagi: to'q sariq nur va xira belgilar
          Positioned(
            top: -60,
            right: -40,
            child: Container(
              width: 220,
              height: 220,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    AppPalette.accent.withValues(alpha: 0.30),
                    AppPalette.accent.withValues(alpha: 0.0),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            right: 18,
            top: topInset + 70,
            child: Icon(
              Icons.bolt_rounded,
              size: 120,
              color: Colors.white.withValues(alpha: 0.04),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(height: topInset),
              _topBar(context, locale),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 26),
                child: rating == null
                    ? const SizedBox(
                        height: 96,
                        child: Center(
                          child: CircularProgressIndicator(
                            color: AppPalette.accent,
                          ),
                        ),
                      )
                    : rating.isInPlacement
                        ? _placementProgress(rating, locale)
                        : _ratingDetails(rating, locale),
              ),
              // Varaqning yumaloq cheti
              Container(
                height: 26,
                decoration: BoxDecoration(
                  color: AppPalette.sheet,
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

  Widget _topBar(BuildContext context, String locale) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: Row(
        children: [
          _circleIconButton(
            icon: Icons.arrow_back_ios_new_rounded,
            iconColor: Colors.white,
            onTap: () => Navigator.of(context).maybePop(),
          ),
          const SizedBox(width: 12),
          Container(
            width: 30,
            height: 30,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppPalette.accent,
              borderRadius: BorderRadius.circular(9),
            ),
            child: const Icon(Icons.bolt_rounded, size: 19, color: Colors.white),
          ),
          const SizedBox(width: 8),
          const Text(
            'Battle',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w900,
              color: Colors.white,
              letterSpacing: -0.4,
            ),
          ),
          const Spacer(),
          _circleIconButton(
            icon: Icons.emoji_events_rounded,
            iconColor: AppPalette.accent,
            tooltip: locale == 'ru' ? 'Рейтинг' : 'Reyting',
            onTap: () => Navigator.pushNamed(context, Routes.battleLeaderboard),
          ),
          const SizedBox(width: 10),
          _circleIconButton(
            icon: Icons.history_rounded,
            iconColor: Colors.white,
            tooltip: locale == 'ru' ? 'История' : 'Tarix',
            onTap: () => Navigator.pushNamed(context, Routes.battleHistory),
          ),
        ],
      ),
    );
  }

  Widget _circleIconButton({
    required IconData icon,
    required Color iconColor,
    required VoidCallback onTap,
    String? tooltip,
  }) {
    final button = Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          HapticFeedback.lightImpact();
          onTap();
        },
        customBorder: const CircleBorder(),
        child: Container(
          width: 42,
          height: 42,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.08),
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
          ),
          child: Icon(icon, size: 19, color: iconColor),
        ),
      ),
    );
    return tooltip == null ? button : Tooltip(message: tooltip, child: button);
  }

  Widget _errorBanner(String message) {
    const red = Color(0xFFE5484D);
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: red.withValues(alpha: 0.08),
        border: Border.all(color: red.withValues(alpha: 0.25)),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline_rounded, color: red, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(message,
                style: const TextStyle(color: red, fontSize: 12.5)),
          ),
        ],
      ),
    );
  }

  Widget _ratingDetails(rating, String locale) {
    final progress = rating.levelProgress.pctToNext;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          locale == 'ru' ? 'ВАШ РЕЙТИНГ' : 'SIZNING REYTINGINGIZ',
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.5),
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.2,
          ),
        ),
        const SizedBox(height: 10),
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            BattleLevelBadge(level: rating.level, size: 46),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        '${rating.elo}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 38,
                          height: 1.0,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -1,
                        ),
                      ),
                      const SizedBox(width: 6),
                      const Text(
                        'ELO',
                        style: TextStyle(
                          color: AppPalette.accent,
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            _wldChip(rating.wins, rating.losses, rating.draws, locale),
          ],
        ),
        if (progress != null) ...[
          const SizedBox(height: 18),
          Row(
            children: [
              Text(
                locale == 'ru' ? 'До следующего уровня' : 'Keyingi darajagacha',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.6),
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              Text(
                '$progress%',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: (progress / 100).clamp(0.0, 1.0),
              minHeight: 7,
              backgroundColor: Colors.white.withValues(alpha: 0.12),
              valueColor: const AlwaysStoppedAnimation(AppPalette.accent),
            ),
          ),
        ],
      ],
    );
  }

  Widget _placementProgress(rating, String locale) {
    final total = rating.matchesPlayed + rating.matchesLeftForPlacement;
    final pct = total > 0 ? ((rating.matchesPlayed / total) * 100).round() : 0;
    final left = rating.matchesLeftForPlacement;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          locale == 'ru' ? 'КВАЛИФИКАЦИЯ' : 'SARALASH',
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.5),
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.2,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          locale == 'ru' ? 'Определение уровня' : 'Daraja aniqlanmoqda',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 24,
            fontWeight: FontWeight.w900,
            letterSpacing: -0.4,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          locale == 'ru'
              ? '${rating.matchesPlayed}/$total квалификационных матчей'
              : "${rating.matchesPlayed}/$total saralash o'yini",
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.6),
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: Row(
                children: List.generate(total.clamp(1, 10), (i) {
                  final done = i < rating.matchesPlayed;
                  return Expanded(
                    child: Container(
                      height: 8,
                      margin: const EdgeInsets.only(right: 4),
                      decoration: BoxDecoration(
                        color: done
                            ? AppPalette.accent
                            : Colors.white.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  );
                }),
              ),
            ),
            const SizedBox(width: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                '$pct%',
                style: const TextStyle(
                  color: AppPalette.ink,
                  fontWeight: FontWeight.w800,
                  fontSize: 12.5,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.06),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
          ),
          child: Row(
            children: [
              Container(
                width: 26,
                height: 26,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppPalette.accent,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.bolt_rounded,
                    color: Colors.white, size: 15),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  left > 0
                      ? (locale == 'ru'
                          ? 'Осталось ещё $left игры, чтобы определить ваш уровень!'
                          : "Yana $left ta o'yin qolsin, sizning darajangiz aniqlanadi!")
                      : (locale == 'ru'
                          ? 'Квалификация завершена!'
                          : 'Saralash yakunlandi!'),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _wldChip(int wins, int losses, int draws, String locale) {
    Widget cell(String value, String label, Color color) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 14,
              fontWeight: FontWeight.w900,
            ),
          ),
          Text(
            label,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.45),
              fontSize: 9.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      );
    }

    final ru = locale == 'ru';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          cell('$wins', ru ? 'П' : 'G', AppPalette.accent),
          const SizedBox(width: 12),
          cell('$losses', ru ? 'Пр' : 'M', Colors.white),
          const SizedBox(width: 12),
          cell('$draws', ru ? 'Н' : 'D', Colors.white),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------
  // Statistika qatorlari
  // ---------------------------------------------------------------------
  Widget _statsRow(BattleSetupState state, String locale) {
    final rating = state.rating;
    final total = rating?.totalMatches ?? 0;
    final winRate = rating?.winRate ?? 0;
    final streak = rating?.winStreak ?? 0;

    final items = [
      (
        Icons.sports_esports_rounded,
        locale == 'ru' ? 'Матчи' : "O'yinlar",
        '$total',
      ),
      (
        Icons.percent_rounded,
        locale == 'ru' ? 'Победы' : "G'alaba",
        '${winRate.round()}%',
      ),
      (
        Icons.local_fire_department_rounded,
        locale == 'ru' ? 'Серия' : 'Ketma-ket',
        '$streak',
      ),
    ];

    return Row(
      children: [
        for (var i = 0; i < items.length; i++) ...[
          if (i > 0) const SizedBox(width: 10),
          Expanded(
            child: Container(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
              decoration: _cardDecoration(radius: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AppPalette.midnight,
                      borderRadius: BorderRadius.circular(11),
                      border: Border.fromBorderSide(AppPalette.darkTileSide),
                    ),
                    child: Icon(items[i].$1, size: 17, color: AppPalette.accent),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    items[i].$3,
                    style: TextStyle(
                      fontSize: 20,
                      height: 1.0,
                      fontWeight: FontWeight.w900,
                      color: AppPalette.text,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    items[i].$2,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppPalette.muted,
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

  // ---------------------------------------------------------------------
  // Xona yaratish / qo'shilish
  // ---------------------------------------------------------------------
  Widget _setupCard(BuildContext context, BattleSetupState state, String locale) {
    final bloc = context.read<BattleSetupBloc>();

    return Container(
      decoration: _cardDecoration(),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(10),
            child: _modeToggle(locale),
          ),
          _mode == 0
              ? _createRoomTab(context, state, bloc, locale)
              : _joinRoomTab(context, state, bloc, locale),
        ],
      ),
    );
  }

  Widget _modeToggle(String locale) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppPalette.iconBg,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Expanded(
            child: _modeButton(
              icon: Icons.flash_on_rounded,
              label: locale == 'ru' ? 'Создать' : 'Xona yaratish',
              selected: _mode == 0,
              onTap: () => _switchTab(0),
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: _modeButton(
              icon: Icons.group_add_rounded,
              label: locale == 'ru' ? 'Присоединиться' : 'Xonaga qo\'shilish',
              selected: _mode == 1,
              onTap: () => _switchTab(1),
            ),
          ),
        ],
      ),
    );
  }

  Widget _modeButton({
    required IconData icon,
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: selected ? AppPalette.text : Colors.transparent,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 16,
              color: selected ? AppPalette.accent : AppPalette.muted,
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 12.5,
                  color: selected ? AppPalette.onText : AppPalette.muted,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _primaryButton({
    required String label,
    required bool enabled,
    required bool busy,
    required VoidCallback onPressed,
  }) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: enabled ? onPressed : null,
        style: ElevatedButton.styleFrom(
          elevation: 0,
          backgroundColor: AppPalette.accent,
          disabledBackgroundColor: AppPalette.track,
          foregroundColor: Colors.white,
          disabledForegroundColor: AppPalette.muted,
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
        ),
        child: busy
            ? const SizedBox(
                height: 20,
                width: 20,
                child:
                    CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    label,
                    style: const TextStyle(
                        fontWeight: FontWeight.w800, fontSize: 15),
                  ),
                  const SizedBox(width: 8),
                  const Icon(Icons.arrow_forward_rounded, size: 18),
                ],
              ),
      ),
    );
  }

  Widget _createRoomTab(
    BuildContext context,
    BattleSetupState state,
    BattleSetupBloc bloc,
    String locale,
  ) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _gradeStepHeader(locale),
          const SizedBox(height: 12),
          state.selectedGrade == null || _gradeExpanded
              ? _gradeGrid(state, bloc)
              : _gradeCollapsed(state),
          if (state.selectedGrade != null) ...[
            const SizedBox(height: 22),
            _stepHeader(2, locale == 'ru' ? 'Выберите предметы' : 'Fan(lar)ni tanlang'),
            const SizedBox(height: 10),
            ...state.subjectsForSelectedGrade.map((subject) {
              final selected = state.selectedSubjectIds.contains(subject.id);
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: GestureDetector(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    bloc.add(ToggleSubjectEvent(subject.id));
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                    decoration: BoxDecoration(
                      color: selected
                          ? AppPalette.accent.withValues(alpha: 0.08)
                          : AppPalette.iconBg,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: selected ? AppPalette.accent : Colors.transparent,
                        width: 1.5,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          selected
                              ? Icons.check_circle_rounded
                              : Icons.circle_outlined,
                          size: 19,
                          color: selected ? AppPalette.accent : AppPalette.muted,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            subject.name(locale),
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13.5,
                              color: AppPalette.text,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
            const SizedBox(height: 22),
            _stepHeader(
                3, locale == 'ru' ? 'Настройки' : 'Qo\'shimcha sozlamalar'),
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _settingField(
                    label: locale == 'ru' ? 'Кол-во вопросов' : "Savollar soni",
                    value: state.questionCount,
                    options: const [5, 10, 15, 20],
                    onChanged: (v) => bloc.add(ChangeQuestionCountEvent(v)),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _settingField(
                    label: locale == 'ru' ? 'Секунд на вопрос' : 'Savolga vaqt (soniya)',
                    value: state.secondsPerQuestion,
                    options: const [30, 45, 60, 90, 120],
                    onChanged: (v) => bloc.add(ChangeSecondsPerQuestionEvent(v)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            _primaryButton(
              label: locale == 'ru' ? 'Начать Battle' : 'Battle boshlash',
              enabled: state.canCreateRoom,
              busy: state.isSubmitting,
              onPressed: () => bloc.add(const CreateBattleRoomEvent()),
            ),
          ],
        ],
      ),
    );
  }

  Widget _stepHeader(int step, String title) {
    return Row(
      children: [
        Container(
          width: 24,
          height: 24,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: AppPalette.midnight,
            borderRadius: BorderRadius.circular(8),
            border: Border.fromBorderSide(AppPalette.darkTileSide),
          ),
          child: Text(
            '$step',
            style: const TextStyle(
              fontWeight: FontWeight.w900,
              fontSize: 12.5,
              color: AppPalette.accent,
            ),
          ),
        ),
        const SizedBox(width: 9),
        Flexible(
          child: Text(
            title,
            style: TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w800,
              color: AppPalette.text,
            ),
          ),
        ),
      ],
    );
  }

  Widget _gradeStepHeader(String locale) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _stepHeader(1, locale == 'ru' ? 'Выберите класс' : 'Sinfni tanlang'),
        const SizedBox(height: 4),
        Padding(
          padding: const EdgeInsets.only(left: 33),
          child: Text(
            locale == 'ru'
                ? 'С каким классом хотите сразиться?'
                : 'Qaysi sinf bilan bellashmoqchisiz?',
            style: const TextStyle(fontSize: 11.5, color: AppPalette.muted),
          ),
        ),
      ],
    );
  }

  Widget _gradeGrid(BattleSetupState state, BattleSetupBloc bloc) {
    final grades = state.availableGrades;
    return GridView.builder(
      shrinkWrap: true,
      padding: EdgeInsets.zero,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: grades.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 4,
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
        childAspectRatio: 0.9,
      ),
      itemBuilder: (context, index) {
        final grade = grades[index];
        final isTestlar = int.tryParse(grade) == null;
        final selected = state.selectedGrade == grade;

        return GestureDetector(
          onTap: () {
            HapticFeedback.selectionClick();
            bloc.add(SelectGradeEvent(grade));
            setState(() => _gradeExpanded = false);
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            decoration: BoxDecoration(
              color: selected ? AppPalette.midnight : AppPalette.iconBg,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: selected ? AppPalette.accent : Colors.transparent,
                width: 1.5,
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                isTestlar
                    ? const Icon(Icons.menu_book_rounded,
                        size: 26, color: AppPalette.accent)
                    : Text(
                        grade,
                        style: TextStyle(
                          fontSize: 26,
                          height: 1.1,
                          fontWeight: FontWeight.w900,
                          color: selected ? Colors.white : AppPalette.text,
                        ),
                      ),
                const SizedBox(height: 3),
                Text(
                  isTestlar ? 'Testlar' : 'sinf',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: selected ? AppPalette.accent : AppPalette.muted,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _gradeCollapsed(BattleSetupState state) {
    final grade = state.selectedGrade!;
    final isTestlar = int.tryParse(grade) == null;

    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        setState(() => _gradeExpanded = true);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          color: AppPalette.iconBg,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppPalette.midnight,
                borderRadius: BorderRadius.circular(11),
                border: Border.fromBorderSide(AppPalette.darkTileSide),
              ),
              child: isTestlar
                  ? const Icon(Icons.menu_book_rounded,
                      size: 17, color: AppPalette.accent)
                  : Text(
                      grade,
                      style: const TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 15,
                        color: AppPalette.accent,
                      ),
                    ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                isTestlar ? 'Testlar' : '$grade-sinf',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 14,
                  color: AppPalette.text,
                ),
              ),
            ),
            Container(
              width: 28,
              height: 28,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppPalette.surface,
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.keyboard_arrow_down_rounded,
                  size: 18, color: AppPalette.text),
            ),
          ],
        ),
      ),
    );
  }

  Widget _joinRoomTab(
    BuildContext context,
    BattleSetupState state,
    BattleSetupBloc bloc,
    String locale,
  ) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _stepHeader(1, locale == 'ru' ? 'Код комнаты' : 'Xona kodi'),
          const SizedBox(height: 4),
          Padding(
            padding: const EdgeInsets.only(left: 33),
            child: Text(
              locale == 'ru'
                  ? 'Введите код, который отправил друг'
                  : "Do'stingiz yuborgan kodni kiriting",
              style: const TextStyle(fontSize: 11.5, color: AppPalette.muted),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _codeController,
            textCapitalization: TextCapitalization.characters,
            maxLength: 8,
            cursorColor: AppPalette.accent,
            style: TextStyle(
              fontWeight: FontWeight.w900,
              fontSize: 22,
              letterSpacing: 6,
              color: AppPalette.text,
            ),
            textAlign: TextAlign.center,
            decoration: InputDecoration(
              counterText: '',
              hintText: 'ABC123',
              hintStyle: TextStyle(
                color: AppPalette.muted.withValues(alpha: 0.6),
                fontWeight: FontWeight.w800,
                letterSpacing: 6,
              ),
              filled: true,
              fillColor: AppPalette.iconBg,
              contentPadding: const EdgeInsets.symmetric(vertical: 18),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(18),
                borderSide: BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(18),
                borderSide:
                    const BorderSide(color: AppPalette.accent, width: 1.5),
              ),
            ),
            onChanged: (value) => bloc.add(ChangeJoinCodeEvent(value)),
          ),
          const SizedBox(height: 20),
          _primaryButton(
            label: locale == 'ru' ? 'Присоединиться' : 'Xonaga qo\'shilish',
            enabled: state.canJoinRoom,
            busy: state.isSubmitting,
            onPressed: () => bloc.add(const JoinBattleRoomEvent()),
          ),
        ],
      ),
    );
  }

  Widget _settingField({
    required String label,
    required int value,
    required List<int> options,
    required ValueChanged<int> onChanged,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppPalette.iconBg,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              color: AppPalette.muted,
            ),
          ),
          const SizedBox(height: 4),
          DropdownButtonHideUnderline(
            child: DropdownButton<int>(
              value: value,
              isExpanded: true,
              dropdownColor: AppPalette.surface,
              borderRadius: BorderRadius.circular(14),
              icon: Icon(Icons.keyboard_arrow_down_rounded,
                  size: 18, color: AppPalette.text),
              items: options
                  .map(
                    (o) => DropdownMenuItem(
                      value: o,
                      child: Text(
                        '$o',
                        style: TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 16,
                          color: AppPalette.text,
                        ),
                      ),
                    ),
                  )
                  .toList(),
              onChanged: (v) {
                if (v != null) onChanged(v);
              },
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------
  // Qoidalar kartasi
  // ---------------------------------------------------------------------
  Widget _rulesCard(String locale) {
    final rules = locale == 'ru'
        ? const [
            (Icons.access_time_filled_rounded,
                'Оба игрока отвечают на одинаковые вопросы одновременно.'),
            (Icons.bolt_rounded,
                'Побеждает игрок, который отвечает быстро и правильно.'),
            (Icons.star_rounded, 'Неправильные ответы также учитываются.'),
            (Icons.trending_up_rounded, 'Результат влияет на ваш ELO-рейтинг.'),
          ]
        : const [
            (Icons.access_time_filled_rounded,
                "Ikkala o'yinchi bir xil savollarga bir vaqtda javob beradi."),
            (Icons.bolt_rounded,
                "Tez va to'g'ri javob bergan o'yinchi g'alaba qozonadi."),
            (Icons.star_rounded, 'Xato javoblar hisobga olinadi.'),
            (Icons.trending_up_rounded,
                "Natija sizning ELO reytingingizga ta'sir qiladi."),
          ];

    final visibleRules = _showAllRules ? rules : rules.take(3).toList();

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppPalette.midnight,
                  borderRadius: BorderRadius.circular(11),
                  border: Border.fromBorderSide(AppPalette.darkTileSide),
                ),
                child: const Icon(Icons.shield_rounded,
                    size: 17, color: AppPalette.accent),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  locale == 'ru' ? 'Правила игры' : "O'yin qoidalari",
                  style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: AppPalette.text),
                ),
              ),
              if (rules.length > 3)
                GestureDetector(
                  onTap: () => setState(() => _showAllRules = !_showAllRules),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                    decoration: BoxDecoration(
                      color: AppPalette.text,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _showAllRules
                              ? (locale == 'ru' ? 'Свернуть' : 'Yopish')
                              : (locale == 'ru' ? 'Все' : 'Barchasi'),
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            color: AppPalette.onText,
                          ),
                        ),
                        const SizedBox(width: 3),
                        Icon(
                          _showAllRules
                              ? Icons.keyboard_arrow_up_rounded
                              : Icons.keyboard_arrow_down_rounded,
                          size: 15,
                          color: AppPalette.onText,
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          AnimatedSize(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: Column(
              children: [
                for (var i = 0; i < visibleRules.length; i++)
                  Padding(
                    padding: EdgeInsets.only(
                        bottom: i == visibleRules.length - 1 ? 0 : 10),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppPalette.iconBg,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 28,
                            height: 28,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: AppPalette.surface,
                              borderRadius: BorderRadius.circular(9),
                            ),
                            child: Icon(visibleRules[i].$1,
                                size: 15, color: AppPalette.accent),
                          ),
                          const SizedBox(width: 11),
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Text(
                                visibleRules[i].$2,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  height: 1.4,
                                  fontWeight: FontWeight.w600,
                                  color: AppPalette.text
                                      .withValues(alpha: 0.75),
                                ),
                              ),
                            ),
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
    );
  }
}
