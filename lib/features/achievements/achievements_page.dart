import 'dart:math' as math;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/app_bloc/app_bloc.dart';
import '../../core/theme/app_palette.dart';
import '../../core/widgets/dash_ui.dart';
import '../rewards/confetti_overlay.dart';
import 'achievements_api.dart';
import 'achievements_texts.dart';

const _medalAsset = 'assets/images/achievement-medal.webp';
const _trophyAsset = 'assets/images/achievement-trophy.webp';

const _navy = Color(0xFF0B1B3F);
const _blue = Color(0xFF2F6BFF);
const _slate = Color(0xFF5A6A85);

/// Medal rangi (shart turi bo'yicha) — kartaning foni shu rangda bo'ladi.
class _Theme {
  const _Theme(this.main, this.soft);
  final Color main;
  final Color soft;
}

const _themes = <String, _Theme>{
  'topics_completed': _Theme(Color(0xFF2F6BFF), Color(0xFFE3ECFF)),
  'correct_answers': _Theme(Color(0xFF14AE8E), Color(0xFFD9F6EC)),
  'streak_days': _Theme(Color(0xFFF36F1A), Color(0xFFFFE6D6)),
  'active_days_30': _Theme(Color(0xFF31ABF0), Color(0xFFDBF1FD)),
  'subject_mastery': _Theme(Color(0xFF8151F0), Color(0xFFECE4FF)),
  'diagnostics_taken': _Theme(Color(0xFF1FB5BF), Color(0xFFD8F5F6)),
  'diagnostic_score': _Theme(Color(0xFF1FB5BF), Color(0xFFD8F5F6)),
  'total_score': _Theme(Color(0xFFF5A70B), Color(0xFFFFF1D2)),
  'total_coins': _Theme(Color(0xFFF5A70B), Color(0xFFFFF1D2)),
};
_Theme _themeOf(Map item) => _themes[item['condition_type']] ?? const _Theme(Color(0xFFF5A70B), Color(0xFFFFF1D2));

const _categoryByCondition = {
  'topics_completed': 'learning',
  'correct_answers': 'learning',
  'subject_mastery': 'learning',
  'streak_days': 'activity',
  'active_days_30': 'activity',
  'diagnostics_taken': 'results',
  'diagnostic_score': 'results',
  'total_score': 'results',
  'total_coins': 'results',
};
String _categoryOf(Map item) => _categoryByCondition[item['condition_type']] ?? 'special';

const _categories = [
  ('all', 'catAll', Icons.grid_view_rounded, Color(0xFF2F6BFF)),
  ('learning', 'catLearning', Icons.menu_book_rounded, Color(0xFF14AE8E)),
  ('activity', 'catActivity', Icons.local_fire_department_rounded, Color(0xFFF36F1A)),
  ('results', 'catResults', Icons.bar_chart_rounded, Color(0xFF8151F0)),
  ('special', 'catSpecial', Icons.star_rounded, Color(0xFFF5A70B)),
];

const _tierRank = {'gold': 0, 'silver': 1, 'bronze': 2};
const _tierLabel = {'gold': 'tierGold', 'silver': 'tierSilver', 'bronze': 'tierBronze'};
const _tierColors = {
  'gold': (Color(0xFFFFF1C7), Color(0xFFB7791F)),
  'silver': (Color(0xFFEEF1F6), Color(0xFF64748B)),
  'bronze': (Color(0xFFFDE7D7), Color(0xFFB45309)),
};

/// "24.12.2026"
String _date(dynamic iso) {
  final d = parseDate(iso);
  if (d == null) return '—';
  String two(int v) => v.toString().padLeft(2, '0');
  return '${two(d.day)}.${two(d.month)}.${d.year}';
}

const _grayscale = ColorFilter.matrix(<double>[
  0.2126, 0.7152, 0.0722, 0, 0, //
  0.2126, 0.7152, 0.0722, 0, 0, //
  0.2126, 0.7152, 0.0722, 0, 0, //
  0, 0, 0, 0.45, 0,
]);

/// O'quvchining yutuqlari: statistika, toifalar, olingan va olinmagan medallar
/// (saytdagi /dashboard/student/achievements bilan bir xil).
class AchievementsPage extends StatefulWidget {
  const AchievementsPage({super.key});

  @override
  State<AchievementsPage> createState() => _AchievementsPageState();
}

class _AchievementsPageState extends State<AchievementsPage> {
  List<Map<String, dynamic>> _items = [];
  bool _loading = true;
  bool _error = false;
  bool _claimed = false;
  String _category = 'all';
  String _sort = 'newest';
  int _confettiKey = 0;
  bool _showConfetti = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _error = false);
    try {
      final data = await AchievementsApi.list();
      if (!mounted) return;
      setState(() {
        _items = asMapList(data['achievements']);
        _loading = false;
      });
      // Yangi medal bo'lsa — zarlar sochiladi va "ko'rildi" deb belgilanadi
      if (!_claimed && _items.any((item) => item['is_new'] == true)) {
        _claimed = true;
        Future.delayed(const Duration(milliseconds: 350), _celebrate);
        AchievementsApi.claimAll().catchError((_) {});
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = true;
        });
      }
    }
  }

  void _celebrate() {
    if (!mounted) return;
    HapticFeedback.mediumImpact();
    setState(() {
      _confettiKey++;
      _showConfetti = true;
    });
    Future.delayed(const Duration(milliseconds: 3300), () {
      if (mounted) setState(() => _showConfetti = false);
    });
  }

  String _pick(Map item, String field, String locale) => pickLang(item, field, locale);

  @override
  Widget build(BuildContext context) {
    final locale = context.select<AppBloc, String>((b) => b.state.appLocale ?? 'uz');
    context.select<AppBloc, ThemeMode?>((b) => b.state.themeMode);
    final topInset = MediaQuery.of(context).padding.top;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppPalette.isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: AppPalette.isDark ? AppPalette.sheet : const Color(0xFFF5F8FE),
        body: Stack(
          children: [
            RefreshIndicator(
              color: _blue,
              edgeOffset: topInset,
              onRefresh: _load,
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  SliverToBoxAdapter(child: SizedBox(height: topInset + 8)),
                  SliverToBoxAdapter(child: _topBar(locale)),
                  SliverToBoxAdapter(child: _hero(locale)),
                  if (_loading)
                    const SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.only(top: 80),
                        child: Center(child: CircularProgressIndicator(color: _blue)),
                      ),
                    )
                  else if (_error)
                    SliverToBoxAdapter(child: _errorBox(locale))
                  else if (_items.isEmpty)
                    SliverToBoxAdapter(child: _emptyBox(at(locale, 'empty')))
                  else ...[
                    SliverToBoxAdapter(child: _stats(locale)),
                    SliverToBoxAdapter(child: _categoryBar(locale)),
                    ..._earnedSliver(locale),
                    ..._lockedSliver(locale),
                  ],
                  SliverToBoxAdapter(child: SizedBox(height: MediaQuery.of(context).padding.bottom + 28)),
                ],
              ),
            ),
            if (_showConfetti)
              Positioned.fill(child: IgnorePointer(child: ConfettiOverlay(key: ValueKey(_confettiKey), count: 160))),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------
  // Sarlavha
  // ---------------------------------------------------------------------
  Widget _topBar(String locale) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 16, 6),
      child: Row(
        children: [
          Material(
            color: AppPalette.surface,
            shape: CircleBorder(side: BorderSide(color: AppPalette.hairline)),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: () => Navigator.of(context).maybePop(),
              child: SizedBox(
                width: 42,
                height: 42,
                child: Icon(Icons.arrow_back_rounded, color: AppPalette.text, size: 21),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _hero(String locale) {
    final dark = AppPalette.isDark;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
      child: Container(
        height: 132,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: dark ? AppPalette.hairline : const Color(0xFFE3EAFB)),
          gradient: LinearGradient(
            colors: dark
                ? [AppPalette.surface, const Color(0xFF1C2540)]
                : const [Colors.white, Color(0xFFF4F7FF), Color(0xFFE6EDFF)],
          ),
        ),
        child: Stack(
          children: [
            Positioned.fill(child: CustomPaint(painter: _WavePainter(dark ? const Color(0xFF26314F) : const Color(0xFFDCE5FF)))),
            Positioned(
              right: -6,
              bottom: 4,
              child: Image.asset(_trophyAsset, height: 74)
                  .animate(onPlay: (c) => c.repeat(reverse: true))
                  .moveY(begin: 0, end: -5, duration: 1800.ms, curve: Curves.easeInOut),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 120, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [Color(0xFFEEF3FF), Color(0xFFD6E2FF)],
                          ),
                        ),
                        padding: const EdgeInsets.all(6),
                        child: Image.asset(_medalAsset),
                      ).animate().scale(begin: const Offset(0.5, 0.5), duration: 500.ms, curve: Curves.elasticOut),
                      const SizedBox(width: 10),
                      Flexible(
                        child: Text(
                          at(locale, 'title'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.5,
                            color: dark ? Colors.white : _navy,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    at(locale, 'subtitle'),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 13, height: 1.3, color: dark ? Colors.white60 : _slate),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------
  // Statistika: to'plam halqasi + 3 ta rangli plitka
  // ---------------------------------------------------------------------
  Widget _stats(String locale) {
    final total = _items.length;
    final earned = _items.where((item) => item['earned'] == true).length;
    final percent = total == 0 ? 0.0 : earned / total;

    Widget tile(IconData icon, Color from, Color to, Color tint, int value, String label, int index) {
      return Expanded(
        child: Container(
          padding: const EdgeInsets.fromLTRB(12, 12, 10, 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppPalette.isDark ? AppPalette.hairline : Colors.white, width: 2),
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: AppPalette.isDark ? [AppPalette.surface, AppPalette.surface] : [Colors.white, tint],
            ),
            boxShadow: [BoxShadow(color: to.withValues(alpha: 0.10), blurRadius: 16, offset: const Offset(0, 6))],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [from, to]),
                  boxShadow: [BoxShadow(color: to.withValues(alpha: 0.45), blurRadius: 10, offset: const Offset(0, 4))],
                ),
                child: Icon(icon, color: Colors.white, size: 20),
              ),
              const SizedBox(height: 10),
              Text(
                '$value',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, height: 1, color: AppPalette.isDark ? Colors.white : _navy),
              ),
              const SizedBox(height: 3),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppPalette.isDark ? Colors.white60 : _slate),
              ),
            ],
          ),
        ).animate().fadeIn(delay: (80 * index).ms, duration: 300.ms).slideY(begin: 0.15, end: 0),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
      child: Column(
        children: [
          // To'plam halqasi
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppPalette.isDark ? AppPalette.surface : null,
              gradient: AppPalette.isDark
                  ? null
                  : const LinearGradient(colors: [Color(0xFFF1F5FF), Color(0xFFE2EAFF)]),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: AppPalette.isDark ? AppPalette.hairline : const Color(0xFFD6E2FF)),
            ),
            child: Row(
              children: [
                SizedBox(
                  width: 70,
                  height: 70,
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: percent),
                    duration: const Duration(milliseconds: 1100),
                    curve: Curves.easeOutCubic,
                    builder: (context, value, _) => CustomPaint(
                      painter: _RingPainter(value, AppPalette.isDark ? const Color(0xFF2C303A) : Colors.white),
                      child: Center(
                        child: Text(
                          '${(value * 100).round()}%',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: AppPalette.isDark ? Colors.white : _navy),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        at(locale, 'collection'),
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppPalette.isDark ? Colors.white : _navy),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '$earned / $total',
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: _blue),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        earned >= total ? at(locale, 'collectionDone') : at(locale, 'collectionSub', {'n': total - earned}),
                        style: TextStyle(fontSize: 12, color: AppPalette.isDark ? Colors.white60 : _slate),
                      ),
                    ],
                  ),
                ),
                Image.asset(_medalAsset, height: 46),
              ],
            ),
          ).animate().fadeIn(duration: 300.ms),
          const SizedBox(height: 10),
          Row(
            children: [
              tile(Icons.emoji_events_rounded, const Color(0xFFFFC94D), const Color(0xFFF59E0B), const Color(0xFFFFF3DC), total,
                  at(locale, 'total'), 1),
              const SizedBox(width: 10),
              tile(Icons.verified_rounded, const Color(0xFF4ADE80), const Color(0xFF16A34A), const Color(0xFFE2F8EA), earned,
                  at(locale, 'earned'), 2),
              const SizedBox(width: 10),
              tile(Icons.lock_rounded, const Color(0xFFA78BFA), const Color(0xFF7C3AED), const Color(0xFFEFE8FF), total - earned,
                  at(locale, 'locked'), 3),
            ],
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------
  // Toifalar (gorizontal chiplar)
  // ---------------------------------------------------------------------
  Widget _categoryBar(String locale) {
    final counts = <String, int>{'all': _items.length};
    for (final item in _items) {
      final key = _categoryOf(item);
      counts[key] = (counts[key] ?? 0) + 1;
    }
    final visible = _categories.where((c) => c.$1 == 'all' || (counts[c.$1] ?? 0) > 0).toList();

    return SizedBox(
      height: 64,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
        scrollDirection: Axis.horizontal,
        itemCount: visible.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final (key, label, icon, color) = visible[index];
          final active = _category == key;
          return GestureDetector(
            onTap: () {
              HapticFeedback.selectionClick();
              setState(() => _category = key);
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              padding: const EdgeInsets.fromLTRB(6, 6, 10, 6),
              decoration: BoxDecoration(
                color: active ? color : AppPalette.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: active ? color : AppPalette.hairline),
                boxShadow: active ? [BoxShadow(color: color.withValues(alpha: 0.35), blurRadius: 12, offset: const Offset(0, 4))] : null,
              ),
              child: Row(
                children: [
                  Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: active ? Colors.white.withValues(alpha: 0.22) : color.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(icon, size: 18, color: active ? Colors.white : color),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    at(locale, label),
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: active ? Colors.white : AppPalette.text,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                    decoration: BoxDecoration(
                      color: active ? Colors.white.withValues(alpha: 0.25) : AppPalette.iconBg,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '${counts[key] ?? 0}',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: active ? Colors.white : _slate),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  // ---------------------------------------------------------------------
  // Olingan yutuqlar
  // ---------------------------------------------------------------------
  List<Map<String, dynamic>> get _inCategory =>
      _items.where((item) => _category == 'all' || _categoryOf(item) == _category).toList();

  List<Widget> _earnedSliver(String locale) {
    final list = _inCategory.where((item) => item['earned'] == true).toList();
    int order(Map m) => asInt(m['order']);
    switch (_sort) {
      case 'tier':
        list.sort((a, b) {
          final r = (_tierRank[a['tier']] ?? 3).compareTo(_tierRank[b['tier']] ?? 3);
          return r != 0 ? r : order(a).compareTo(order(b));
        });
      case 'order':
        list.sort((a, b) => order(a).compareTo(order(b)));
      default:
        list.sort((a, b) => '${b['awarded_at'] ?? ''}'.compareTo('${a['awarded_at'] ?? ''}'));
    }

    return [
      SliverToBoxAdapter(
        child: _sectionHeader(
          icon: Icons.check_rounded,
          iconBg: const Color(0xFF22C55E),
          iconColor: Colors.white,
          title: at(locale, 'earnedSection', {'n': list.length}),
          trailing: list.length > 1 ? _sortButton(locale) : null,
        ),
      ),
      if (list.isEmpty)
        SliverToBoxAdapter(child: _emptyBox(at(locale, 'noEarned')))
      else
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          sliver: SliverGrid(
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              mainAxisExtent: 222,
            ),
            delegate: SliverChildBuilderDelegate(
              (context, index) => _EarnedCard(
                item: list[index],
                title: _pick(list[index], 'title', locale),
                description: _pick(list[index], 'description', locale),
                locale: locale,
                index: index,
                onTap: () => _openDetail(list[index], locale),
              ),
              childCount: list.length,
            ),
          ),
        ),
    ];
  }

  Widget _sortButton(String locale) {
    const options = ['newest', 'tier', 'order'];
    String label(String key) => at(locale, 'sort${key[0].toUpperCase()}${key.substring(1)}');
    return PopupMenuButton<String>(
      initialValue: _sort,
      onSelected: (value) => setState(() => _sort = value),
      color: AppPalette.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      itemBuilder: (_) => [
        for (final key in options)
          PopupMenuItem(
            value: key,
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    label(key),
                    style: TextStyle(
                      fontWeight: key == _sort ? FontWeight.w800 : FontWeight.w500,
                      color: key == _sort ? _blue : AppPalette.text,
                    ),
                  ),
                ),
                if (key == _sort) const Icon(Icons.check_rounded, size: 18, color: _blue),
              ],
            ),
          ),
      ],
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label(_sort), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: _blue)),
          const Icon(Icons.keyboard_arrow_down_rounded, size: 20, color: _blue),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------
  // Olinmagan yutuqlar
  // ---------------------------------------------------------------------
  List<Widget> _lockedSliver(String locale) {
    final list = _inCategory.where((item) => item['earned'] != true).toList()
      ..sort((a, b) {
        final r = asNum(b['progress']).compareTo(asNum(a['progress']));
        return r != 0 ? r : asInt(a['order']).compareTo(asInt(b['order']));
      });

    return [
      SliverToBoxAdapter(
        child: _sectionHeader(
          icon: Icons.lock_rounded,
          iconBg: const Color(0xFFEDE7FF),
          iconColor: const Color(0xFF6D3FE0),
          title: at(locale, 'lockedSection', {'n': list.length}),
          top: 22,
        ),
      ),
      if (list.isEmpty)
        SliverToBoxAdapter(child: _emptyBox(at(locale, 'noLocked'), success: true))
      else
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          sliver: SliverGrid(
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              mainAxisExtent: 218,
            ),
            delegate: SliverChildBuilderDelegate(
              (context, index) => _LockedCard(
                item: list[index],
                title: _pick(list[index], 'title', locale),
                description: _pick(list[index], 'description', locale),
                index: index,
                onTap: () => _openDetail(list[index], locale),
              ),
              childCount: list.length,
            ),
          ),
        ),
    ];
  }

  // ---------------------------------------------------------------------
  // Yordamchi bloklar
  // ---------------------------------------------------------------------
  Widget _sectionHeader({
    required IconData icon,
    required Color iconBg,
    required Color iconColor,
    required String title,
    Widget? trailing,
    double top = 12,
  }) {
    return Padding(
      padding: EdgeInsets.fromLTRB(18, top, 16, 12),
      child: Row(
        children: [
          Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(color: iconBg, shape: BoxShape.circle),
            child: Icon(icon, size: 15, color: iconColor),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              title,
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: AppPalette.isDark ? Colors.white : _navy),
            ),
          ),
          if (trailing != null) trailing,
        ],
      ),
    );
  }

  Widget _emptyBox(String text, {bool success = false}) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
      decoration: BoxDecoration(
        color: AppPalette.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppPalette.hairline),
      ),
      child: Column(
        children: [
          Opacity(opacity: success ? 1 : 0.5, child: Image.asset(_medalAsset, height: 52)),
          const SizedBox(height: 10),
          Text(
            text,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: success ? const Color(0xFF0D9F6E) : AppPalette.muted,
            ),
          ),
        ],
      ),
    );
  }

  Widget _errorBox(String locale) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 60, 16, 0),
      child: Column(
        children: [
          Icon(Icons.cloud_off_rounded, size: 46, color: AppPalette.muted),
          const SizedBox(height: 10),
          Text(at(locale, 'error'), style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppPalette.text)),
          const SizedBox(height: 14),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: _blue, shape: const StadiumBorder()),
            onPressed: () {
              setState(() => _loading = true);
              _load();
            },
            child: Text(at(locale, 'retry')),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------
  // Batafsil oyna
  // ---------------------------------------------------------------------
  void _openDetail(Map<String, dynamic> item, String locale) {
    final earned = item['earned'] == true;
    final theme = _themeOf(item);
    if (earned) _celebrate();
    HapticFeedback.lightImpact();

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) {
        final tier = item['tier'] as String?;
        return Container(
          decoration: BoxDecoration(
            color: AppPalette.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
          ),
          padding: EdgeInsets.fromLTRB(22, 10, 22, MediaQuery.of(context).padding.bottom + 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 42,
                height: 5,
                decoration: BoxDecoration(color: AppPalette.track, borderRadius: BorderRadius.circular(4)),
              ),
              const SizedBox(height: 16),
              Container(
                width: 170,
                height: 170,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(colors: [
                    (earned ? theme.main : Colors.grey).withValues(alpha: 0.30),
                    (earned ? theme.soft : AppPalette.iconBg).withValues(alpha: 0.0),
                  ]),
                ),
                alignment: Alignment.center,
                child: _MedalImage(url: '${item['image'] ?? ''}', size: 136, locked: !earned)
                    .animate()
                    .scale(begin: const Offset(0.4, 0.4), duration: 650.ms, curve: Curves.elasticOut)
                    .then()
                    .shimmer(duration: 1200.ms, color: Colors.white.withValues(alpha: earned ? 0.5 : 0)),
              ),
              const SizedBox(height: 8),
              if (earned && tier != null) _TierChip(tier: tier, locale: locale),
              const SizedBox(height: 10),
              Text(
                pickLang(item, 'title', locale),
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: AppPalette.isDark ? Colors.white : _navy),
              ),
              const SizedBox(height: 6),
              Text(
                pickLang(item, 'description', locale),
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 15, height: 1.35, color: AppPalette.isDark ? Colors.white70 : _slate),
              ),
              const SizedBox(height: 16),
              if (earned)
                _DatePill(text: at(locale, 'earnedAt', {'date': _date(item['awarded_at'])}))
              else ...[
                Row(
                  children: [
                    Text(at(locale, 'progress'),
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppPalette.text)),
                    const Spacer(),
                    Text(
                      '${asInt(item['value'])} / ${asInt(item['threshold'])}',
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: theme.main),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                _ProgressBar(percent: asNum(item['progress']).toDouble(), color: theme.main, height: 10),
              ],
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: earned ? theme.main : _blue,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(
                    at(locale, earned ? 'great' : 'close'),
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

// =======================================================================
// Kartalar
// =======================================================================

class _EarnedCard extends StatelessWidget {
  const _EarnedCard({
    required this.item,
    required this.title,
    required this.description,
    required this.locale,
    required this.index,
    required this.onTap,
  });

  final Map<String, dynamic> item;
  final String title;
  final String description;
  final String locale;
  final int index;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = _themeOf(item);
    final isNew = item['is_new'] == true;
    final dark = AppPalette.isDark;

    Widget card = Material(
      color: AppPalette.surface,
      borderRadius: BorderRadius.circular(22),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: isNew ? const Color(0xFFF9A8D4) : (dark ? AppPalette.hairline : const Color(0xFFEEF1F6)),
              width: isNew ? 2 : 1,
            ),
          ),
          child: Stack(
            children: [
              _Backdrop(theme: theme),
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 14, 10, 12),
                child: Column(
                  children: [
                    SizedBox(
                      width: 92,
                      height: 92,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          Container(
                            width: 70,
                            height: 70,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              boxShadow: [BoxShadow(color: theme.main.withValues(alpha: 0.35), blurRadius: 26)],
                            ),
                          ),
                          _MedalImage(url: '${item['image'] ?? ''}', size: 88),
                        ],
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: dark ? Colors.white : _navy),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 11.5, height: 1.3, color: dark ? Colors.white60 : _slate),
                    ),
                    const Spacer(),
                    _DatePill(text: _date(item['awarded_at']), compact: true),
                  ],
                ),
              ),
              if (isNew)
                Positioned(
                  left: 8,
                  top: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                    decoration: BoxDecoration(color: const Color(0xFFFFE7F1), borderRadius: BorderRadius.circular(20)),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.auto_awesome_rounded, size: 11, color: Color(0xFFDB2777)),
                        const SizedBox(width: 3),
                        Text(
                          at(locale, 'isNew'),
                          style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: Color(0xFFDB2777)),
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

    // Yangi medal "sakrab" chiqadi, qolganlari silliq paydo bo'ladi
    return isNew
        ? card
            .animate()
            .scale(begin: const Offset(0.6, 0.6), delay: (250 + index * 90).ms, duration: 650.ms, curve: Curves.elasticOut)
            .fadeIn(delay: (250 + index * 90).ms)
        : card.animate().fadeIn(delay: (math.min(index, 8) * 50).ms, duration: 300.ms).slideY(begin: 0.12, end: 0);
  }
}

class _LockedCard extends StatelessWidget {
  const _LockedCard({
    required this.item,
    required this.title,
    required this.description,
    required this.index,
    required this.onTap,
  });

  final Map<String, dynamic> item;
  final String title;
  final String description;
  final int index;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = _themeOf(item);
    final dark = AppPalette.isDark;
    final progress = asNum(item['progress']).toDouble();

    return Material(
      color: AppPalette.surface,
      borderRadius: BorderRadius.circular(22),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: dark ? AppPalette.hairline : const Color(0xFFEEF1F6)),
          ),
          child: Stack(
            children: [
              _Backdrop(theme: theme, muted: true),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 14, 12, 12),
                child: Column(
                  children: [
                    SizedBox(
                      width: 86,
                      height: 86,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          _MedalImage(url: '${item['image'] ?? ''}', size: 80, locked: true),
                          Positioned(
                            bottom: 0,
                            child: Container(
                              width: 26,
                              height: 26,
                              decoration: BoxDecoration(
                                color: AppPalette.surface,
                                shape: BoxShape.circle,
                                boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.12), blurRadius: 6)],
                              ),
                              child: const Icon(Icons.lock_rounded, size: 14, color: _slate),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: dark ? Colors.white70 : const Color(0xFF374151)),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(child: _ProgressBar(percent: progress, color: theme.main)),
                        const SizedBox(width: 6),
                        Text(
                          '${progress.round()}%',
                          style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: dark ? Colors.white70 : const Color(0xFF374151)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${asInt(item['value'])} / ${asInt(item['threshold'])}',
                      style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: Color(0xFF9AA4B2)),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 11, height: 1.3, color: dark ? Colors.white54 : _slate),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ).animate().fadeIn(delay: (math.min(index, 8) * 50).ms, duration: 300.ms).slideY(begin: 0.12, end: 0);
  }
}

/// Medal ortidagi fon: tepadan yumshoq rang va o'ng burchakda barg shakli.
class _Backdrop extends StatelessWidget {
  const _Backdrop({required this.theme, this.muted = false});
  final _Theme theme;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    final soft = muted
        ? (AppPalette.isDark ? const Color(0xFF242833) : const Color(0xFFF1F3F7))
        : (AppPalette.isDark ? theme.main.withValues(alpha: 0.16) : theme.soft);
    return Positioned.fill(
      child: Stack(
        children: [
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            height: 110,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [soft, soft.withValues(alpha: 0)],
                ),
              ),
            ),
          ),
          Positioned(
            right: -14,
            top: -12,
            child: CustomPaint(size: const Size(84, 72), painter: _LeafPainter(soft)),
          ),
        ],
      ),
    );
  }
}

class _MedalImage extends StatelessWidget {
  const _MedalImage({required this.url, required this.size, this.locked = false});
  final String url;
  final double size;
  final bool locked;

  @override
  Widget build(BuildContext context) {
    Widget image = url.isEmpty
        ? Image.asset(_medalAsset, width: size, height: size)
        : CachedNetworkImage(
            imageUrl: url,
            width: size,
            height: size,
            fit: BoxFit.contain,
            fadeInDuration: const Duration(milliseconds: 200),
            placeholder: (_, __) => SizedBox(width: size, height: size),
            errorWidget: (_, __, ___) => Image.asset(_medalAsset, width: size, height: size),
          );
    if (locked) image = ColorFiltered(colorFilter: _grayscale, child: image);
    return image;
  }
}

class _DatePill extends StatelessWidget {
  const _DatePill({required this.text, this.compact = false});
  final String text;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: compact ? 8 : 12, vertical: compact ? 4 : 7),
      decoration: BoxDecoration(
        color: AppPalette.isDark ? AppPalette.iconBg : const Color(0xFFF5F7FA),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.calendar_today_rounded, size: compact ? 11 : 14, color: _slate),
          SizedBox(width: compact ? 4 : 6),
          Text(
            text,
            style: TextStyle(
              fontSize: compact ? 11 : 13,
              fontWeight: FontWeight.w600,
              color: AppPalette.isDark ? Colors.white70 : const Color(0xFF374151),
            ),
          ),
        ],
      ),
    );
  }
}

class _TierChip extends StatelessWidget {
  const _TierChip({required this.tier, required this.locale});
  final String tier;
  final String locale;

  @override
  Widget build(BuildContext context) {
    final colors = _tierColors[tier] ?? _tierColors['gold']!;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(color: colors.$1, borderRadius: BorderRadius.circular(20)),
      child: Text(
        at(locale, _tierLabel[tier] ?? 'tierGold'),
        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: colors.$2),
      ),
    );
  }
}

class _ProgressBar extends StatelessWidget {
  const _ProgressBar({required this.percent, required this.color, this.height = 7});
  final double percent;
  final Color color;
  final double height;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(height),
      child: Container(
        height: height,
        color: AppPalette.track,
        alignment: Alignment.centerLeft,
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: (percent / 100).clamp(0, 1)),
          duration: const Duration(milliseconds: 900),
          curve: Curves.easeOutCubic,
          builder: (_, value, __) => FractionallySizedBox(
            widthFactor: value,
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(height),
                gradient: LinearGradient(colors: [color, color.withValues(alpha: 0.7)]),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// =======================================================================
// Chizmalar
// =======================================================================

class _RingPainter extends CustomPainter {
  _RingPainter(this.value, this.track);
  final double value;
  final Color track;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 8.0;
    final rect = Offset.zero & size;
    final circle = rect.deflate(stroke / 2);
    canvas.drawArc(circle, 0, math.pi * 2, false, Paint()
      ..color = track
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke);
    if (value <= 0) return;
    canvas.drawArc(
      circle,
      -math.pi / 2,
      math.pi * 2 * value,
      false,
      Paint()
        ..shader = const SweepGradient(
          colors: [Color(0xFF5D8BFF), Color(0xFF1F4FE0), Color(0xFF5D8BFF)],
          transform: GradientRotation(-math.pi / 2),
        ).createShader(rect)
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = stroke,
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.value != value || old.track != track;
}

class _WavePainter extends CustomPainter {
  _WavePainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final back = Path()
      ..moveTo(w * 0.35, h)
      ..cubicTo(w * 0.55, h * 0.55, w * 0.7, h * 0.7, w * 0.82, h * 0.6)
      ..cubicTo(w * 0.92, h * 0.5, w * 0.97, h * 0.55, w, h * 0.5)
      ..lineTo(w, h)
      ..close();
    final front = Path()
      ..moveTo(w * 0.5, h)
      ..cubicTo(w * 0.65, h * 0.75, w * 0.8, h * 0.85, w, h * 0.72)
      ..lineTo(w, h)
      ..close();
    canvas.drawPath(back, Paint()..color = color.withValues(alpha: 0.55));
    canvas.drawPath(front, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_WavePainter old) => old.color != color;
}

class _LeafPainter extends CustomPainter {
  _LeafPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final path = Path()
      ..moveTo(w, 0)
      ..lineTo(w, h * 0.72)
      ..cubicTo(w * 0.72, h * 0.98, w * 0.3, h * 0.86, w * 0.18, h * 0.52)
      ..cubicTo(w * 0.08, h * 0.24, w * 0.32, 0, w * 0.62, 0)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_LeafPainter old) => old.color != color;
}
