import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:my_flutter_template/core/theme/app_palette.dart';

// Fanlar va Diagnostika sahifalari uchun umumiy komponentlar —
// saytdagi `SubjectsStats.jsx` (StatsCard), `StatsCarousel.jsx`,
// `SectionHeader.jsx` va `subjectTheme.js` ning mobil ekvivalenti.

const Color kSubjectTitleColor = Color(0xFF0F1B3D);
const Color kSubjectMutedColor = Color(0xFF6B7385);
const Color kSubjectSubtleColor = Color(0xFF8A93A6);
const Color kSubjectTrackColor = Color(0xFFEDF0F5);
const Color kStatsCompletedColor = Color(0xFF2BC4A0);
const Color kStatsInProgressColor = Color(0xFFF5C26B);
const Color kStatsNotStartedColor = Color(0xFFCBD5E1);

/// Fan bo'limi ranglari — ilovaning yagona uslubi: qora + to'q sariq aksent
/// (bosh sahifa bilan bir xil). Fanlar bir-biridan ikonkasi bilan farqlanadi.
class SubjectTheme {
  final Color accent;
  final Color _soft;

  const SubjectTheme(this.accent, this._soft);

  /// Aksentning och foni; qorong'i rejimda — aksentning shaffof varianti.
  Color get soft => AppPalette.isDark ? accent.withValues(alpha: 0.16) : _soft;

  static const _brand = SubjectTheme(AppPalette.accent, Color(0xFFFFEDE4));

  static SubjectTheme of(String name, int index) => _brand;
}

int subjectPercent(num part, num total) =>
    total > 0 ? math.min(100, (part * 100 / total).round()) : 0;

bool isGradeName(String? className) =>
    className != null && RegExp(r'^\d+$').hasMatch(className);

// ═══════════════════════════ Statistika karuseli ═══════════════════════════

/// Har bir karta to'liq kenglikda, 4 soniyada o'zi keyingisiga o'tadi
/// (oxiridan boshiga qaytadi); qo'l bilan surilsa 6 soniya to'xtab turadi.
class StatsCarousel extends StatefulWidget {
  final List<Widget> children;

  const StatsCarousel({super.key, required this.children});

  @override
  State<StatsCarousel> createState() => _StatsCarouselState();
}

class _StatsCarouselState extends State<StatsCarousel> {
  static const _interval = Duration(seconds: 4);
  static const _resumeDelay = Duration(seconds: 6);

  final PageController _controller = PageController();
  Timer? _timer;
  DateTime _pausedUntil = DateTime.fromMillisecondsSinceEpoch(0);
  int _active = 0;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(_interval, (_) => _next());
  }

  void _next() {
    final count = widget.children.length;
    if (count < 2 || !_controller.hasClients) return;
    if (DateTime.now().isBefore(_pausedUntil)) return;
    _controller.animateToPage(
      (_active + 1) % count,
      duration: const Duration(milliseconds: 500),
      curve: Curves.easeInOut,
    );
  }

  void _pause() => _pausedUntil = DateTime.now().add(_resumeDelay);

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final count = widget.children.length;
    // Karta balandligi sobit (PageView talabi); shrift kattalashtirilsa
    // ham sig'ishi uchun foydalanuvchi shrift masshtabiga ko'paytiriladi.
    final height = MediaQuery.textScalerOf(context).scale(330);

    return Column(
      children: [
        SizedBox(
          height: height,
          child: Listener(
            onPointerDown: (_) => _pause(),
            child: PageView.builder(
              controller: _controller,
              itemCount: count,
              onPageChanged: (index) => setState(() => _active = index),
              itemBuilder: (context, index) => Padding(
                padding: const EdgeInsets.symmetric(horizontal: 1),
                child: widget.children[index],
              ),
            ),
          ),
        ),
        if (count > 1) ...[
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < count; i++)
                GestureDetector(
                  onTap: () {
                    _pause();
                    _controller.animateToPage(
                      i,
                      duration: const Duration(milliseconds: 400),
                      curve: Curves.easeInOut,
                    );
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    width: i == _active ? 20 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: i == _active
                          ? AppPalette.accent
                          : AppPalette.track,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

class StatsLegendItem {
  final Color color;
  final String label;
  final num value;

  const StatsLegendItem({
    required this.color,
    required this.label,
    required this.value,
  });
}

/// Umumiy statistika kartasi: sarlavha, progress halqasi + 2×2 mini
/// plitkalar (legenda) va pastda sinflar kesimidagi gorizontal progress.
/// Ilova uslubi: oq karta, qora tugma/ikonka, to'q sariq aksent.
class SubjectStatsCard extends StatefulWidget {
  final String title;
  final SubjectTheme theme;
  final String gradesLabel;
  final int overall;
  final String overallLabel;
  final List<StatsLegendItem> legend;
  final List<({String label, int value})> grades;

  /// "Barchasini ko'rish" tugmasi — [collapsible] bo'lsa ko'rsatilmaydi.
  final String? seeAllLabel;
  final VoidCallback? onSeeAll;

  /// Sinf yozuvi: "7" -> "7-sinf" (berilmasa — o'zgarishsiz)
  final String Function(String grade)? gradeLabelBuilder;

  /// Ochilib-yopiladigan karta: default yopiq — faqat sarlavha va sinflar
  /// foizlari ko'rinadi; sarlavha bosilganda halqa va plitkalar ochiladi.
  final bool collapsible;

  const SubjectStatsCard({
    super.key,
    required this.title,
    required this.theme,
    required this.gradesLabel,
    required this.overall,
    required this.overallLabel,
    required this.legend,
    required this.grades,
    this.seeAllLabel,
    this.onSeeAll,
    this.gradeLabelBuilder,
    this.collapsible = false,
  });

  @override
  State<SubjectStatsCard> createState() => _SubjectStatsCardState();
}

class _SubjectStatsCardState extends State<SubjectStatsCard> {
  bool _expanded = false;

  bool get _showDetails => !widget.collapsible || _expanded;

  void _toggle() {
    HapticFeedback.selectionClick();
    setState(() => _expanded = !_expanded);
  }

  @override
  Widget build(BuildContext context) {
    final w = widget;

    final header = Row(
      children: [
        Container(
          width: 46,
          height: 46,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: AppPalette.midnight,
            borderRadius: BorderRadius.circular(13),
            border: Border.fromBorderSide(AppPalette.darkTileSide),
          ),
          child: SubjectIcon(name: w.title),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                w.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: AppPalette.text,
                  letterSpacing: -0.5,
                  height: 1.15,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                w.collapsible
                    ? '${w.gradesLabel} · ${w.overall}%'
                    : w.gradesLabel,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12.5, color: AppPalette.muted),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        if (w.collapsible)
          // Ochish / yopish strelkasi
          AnimatedRotation(
            turns: _expanded ? 0.5 : 0,
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOut,
            child: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: AppPalette.iconBg,
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.keyboard_arrow_down_rounded,
                  size: 24, color: AppPalette.text),
            ),
          )
        else if (w.seeAllLabel != null && w.onSeeAll != null)
          Material(
            color: AppPalette.text,
            shape: const StadiumBorder(),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: w.onSeeAll,
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      w.seeAllLabel!,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppPalette.onText,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(Icons.arrow_forward_rounded,
                        size: 14, color: AppPalette.onText),
                  ],
                ),
              ),
            ),
          ),
      ],
    );

    // Halqa | 2×2 mini plitkalar
    final details = Padding(
      padding: const EdgeInsets.only(top: 14),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              width: 96,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _Donut(value: w.overall, color: w.theme.accent),
                  const SizedBox(height: 6),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      w.overallLabel,
                      maxLines: 1,
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                        color: AppPalette.muted,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: VerticalDivider(
                width: 1,
                thickness: 1,
                color: AppPalette.hairline,
              ),
            ),
            Expanded(child: _LegendGrid(items: w.legend)),
          ],
        ),
      ),
    );

    return Material(
      color: AppPalette.surface,
      borderRadius: BorderRadius.circular(22),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        // Ochiladigan kartada butun karta bosilsa ochiladi / yopiladi
        onTap: w.collapsible ? _toggle : null,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            // Karuselda balandlik sobit — bo'sh joy bo'limlar orasiga taqsimlanadi
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              header,
              AnimatedSize(
                duration: const Duration(milliseconds: 240),
                curve: Curves.easeOutCubic,
                alignment: Alignment.topCenter,
                child: _showDetails
                    ? details
                    : const SizedBox(width: double.infinity),
              ),
              if (w.grades.isNotEmpty) ...[
                const SizedBox(height: 14),
                Divider(height: 1, thickness: 1, color: AppPalette.hairline),
                const SizedBox(height: 12),
                GradeProgressRow(
                  grades: w.grades,
                  color: w.theme.accent,
                  labelBuilder: w.gradeLabelBuilder,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Legenda — 2 ustunli mini plitkalar: katta son va kichik izoh.
class _LegendGrid extends StatelessWidget {
  final List<StatsLegendItem> items;

  const _LegendGrid({required this.items});

  @override
  Widget build(BuildContext context) {
    Widget tile(StatsLegendItem item) => Container(
          padding: const EdgeInsets.fromLTRB(10, 8, 8, 8),
          decoration: BoxDecoration(
            color: AppPalette.iconBg,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  '${item.value}',
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: AppPalette.text,
                    letterSpacing: -0.5,
                    height: 1.15,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              const SizedBox(height: 1),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  item.label,
                  maxLines: 1,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                    color: AppPalette.muted,
                  ),
                ),
              ),
            ],
          ),
        );

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var row = 0; row < items.length; row += 2) ...[
          if (row > 0) const SizedBox(height: 8),
          Row(
            children: [
              Expanded(child: tile(items[row])),
              const SizedBox(width: 8),
              Expanded(
                child: row + 1 < items.length
                    ? tile(items[row + 1])
                    : const SizedBox.shrink(),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

/// Sinflar bo'yicha progress: har bir sinf uchun foiz, ingichka chiziq va
/// sinf nomi; eng yuqori natija to'q sariq va qalin yozuvda.
class GradeProgressRow extends StatelessWidget {
  final List<({String label, int value})> grades;
  final Color color;
  final String Function(String grade)? labelBuilder;

  const GradeProgressRow({
    super.key,
    required this.grades,
    required this.color,
    this.labelBuilder,
  });

  @override
  Widget build(BuildContext context) {
    final maxValue = grades.map((g) => g.value).reduce(math.max);

    return Row(
      children: [
        for (var i = 0; i < grades.length; i++)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Column(
                children: [
                  Text(
                    '${grades[i].value}%',
                    maxLines: 1,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: grades[i].value == maxValue && maxValue > 0
                          ? AppPalette.text
                          : AppPalette.muted,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: grades[i].value / 100,
                      minHeight: 6,
                      backgroundColor: AppPalette.track,
                      valueColor: AlwaysStoppedAnimation(color),
                    ),
                  ),
                  const SizedBox(height: 6),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      labelBuilder?.call(grades[i].label) ?? grades[i].label,
                      maxLines: 1,
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                        color: AppPalette.muted,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class SubjectIcon extends StatelessWidget {
  final String name;

  const SubjectIcon({super.key, required this.name});

  @override
  Widget build(BuildContext context) {
    final key = name.toLowerCase();
    if (key.contains('geometr') || key.contains('геометр')) {
      return const Icon(Icons.change_history_rounded,
          size: 24, color: Colors.white);
    }
    final isAlgebra = key.contains('algebra') || key.contains('алгебр');
    return Text(
      isAlgebra ? 'f(x)' : '√x',
      style: TextStyle(
        fontFamily: 'serif',
        fontSize: isAlgebra ? 17 : 19,
        fontStyle: isAlgebra ? FontStyle.italic : FontStyle.normal,
        color: Colors.white,
        height: 1,
      ),
    );
  }
}

class _Donut extends StatelessWidget {
  final int value;
  final Color color;

  const _Donut({required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 80,
      height: 80,
      child: CustomPaint(
        painter: RingPainter(
          value: value / 100,
          color: color,
          stroke: 8,
          track: AppPalette.track,
        ),
        child: Center(
          child: Text(
            '$value%',
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w800,
              color: AppPalette.text,
            ),
          ),
        ),
      ),
    );
  }
}

/// Foiz halqasi (doira); [gradient] berilsa — gradientli yoy.
class RingPainter extends CustomPainter {
  final double value;
  final Color color;
  final double stroke;
  final Color track;
  final List<Color>? gradient;

  RingPainter({
    required this.value,
    required this.color,
    this.stroke = 8,
    this.track = const Color(0xFFEEF1F6),
    this.gradient,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(
        stroke / 2, stroke / 2, size.width - stroke, size.height - stroke);
    final trackPaint = Paint()
      ..color = track
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;
    canvas.drawArc(rect, 0, math.pi * 2, false, trackPaint);
    final v = value.clamp(0.0, 1.0);
    if (v <= 0) return;
    final arc = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    if (gradient != null) {
      arc.shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: gradient!,
      ).createShader(rect);
    } else {
      arc.color = color;
    }
    canvas.drawArc(rect, -math.pi / 2, math.pi * 2 * v, false, arc);
  }

  @override
  bool shouldRepaint(RingPainter old) =>
      old.value != value ||
      old.color != color ||
      old.track != track ||
      old.gradient != gradient;
}

/// Sinflar bo'yicha progress ustunlari; eng yuqorisi to'liq rangda
/// va foizi ustida ko'rsatiladi. Bo'sh sinf ham kamida 12% balandlikda.
class GradeBars extends StatelessWidget {
  final List<({String label, int value})> grades;
  final Color color;

  const GradeBars({super.key, required this.grades, required this.color});

  @override
  Widget build(BuildContext context) {
    if (grades.isEmpty) return const SizedBox.shrink();
    final maxValue = grades.map((g) => g.value).reduce(math.max);
    final maxIndex = grades.indexWhere((g) => g.value == maxValue);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < grades.length; i++)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Column(
                children: [
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        const badgeSpace = 22.0;
                        final isTop = i == maxIndex && maxValue > 0;
                        final usable =
                            math.max(0.0, constraints.maxHeight - badgeSpace);
                        final barHeight =
                            usable * math.max(12, grades[i].value) / 100;
                        return Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            if (isTop)
                              Container(
                                margin: const EdgeInsets.only(bottom: 4),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 5, vertical: 2),
                                decoration: BoxDecoration(
                                  color: color,
                                  borderRadius: BorderRadius.circular(5),
                                ),
                                child: Text(
                                  '${grades[i].value}%',
                                  maxLines: 1,
                                  style: const TextStyle(
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            Container(
                              width: 26,
                              height: barHeight,
                              decoration: BoxDecoration(
                                color: color.withValues(
                                    alpha: isTop
                                        ? 1
                                        : 0.3 + 0.55 * i / grades.length),
                                borderRadius: const BorderRadius.vertical(
                                    top: Radius.circular(6)),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    grades[i].label,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: AppPalette.muted,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// Bo'lim sarlavhasi: rangli chiziq, nom va izoh.
class SubjectSectionHeader extends StatelessWidget {
  final String title;
  final String subtitle;
  final Color accent;

  const SubjectSectionHeader({
    super.key,
    required this.title,
    required this.subtitle,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          margin: const EdgeInsets.only(top: 3),
          width: 5,
          height: 28,
          decoration: BoxDecoration(
            color: accent,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: AppPalette.text,
                  letterSpacing: -0.3,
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
    );
  }
}

// ═══════════════════════════ Kitob muqovasi ═══════════════════════════

/// Ilovaning o'z muqovasi (server rasmi o'rniga): qora fon, chapda katta
/// sinf raqami, o'ngda fanga mos matematik belgilar qiyshiq plitkalarda,
/// burchakda to'q sariq nur. O'lchamlar muqova balandligiga nisbatan.
class BookCover extends StatelessWidget {
  /// Kitob / fan nomi — belgilar to'plamini tanlash uchun
  final String subject;

  /// "1-sinf", "7 класс" yoki sinf bo'lmagan nom ("Testlar")
  final String gradeLabel;

  const BookCover({super.key, required this.subject, required this.gradeLabel});

  static const _mathSymbols = ['+', '×', '÷', '=', '%', '√'];
  static const _algebraSymbols = ['x²', 'f(x)', 'a+b', 'y', 'π', '∑'];
  static const _geometrySymbols = ['△', '∠', '○', '□', '⊥', '°'];

  List<String> _symbolsFor(int seed) {
    final key = subject.toLowerCase();
    final list = key.contains('algebra') || key.contains('алгебр')
        ? _algebraSymbols
        : key.contains('geometr') || key.contains('геометр')
            ? _geometrySymbols
            : _mathSymbols;
    // Har sinfda boshqa uchta belgi — kartalar bir xil ko'rinmasin
    return [for (var i = 0; i < 3; i++) list[(seed + i * 2) % list.length]];
  }

  @override
  Widget build(BuildContext context) {
    final digits = RegExp(r'\d+').firstMatch(gradeLabel)?.group(0);
    final seed = int.tryParse(digits ?? '') ?? gradeLabel.length;
    final symbols = _symbolsFor(seed);
    final isRu = gradeLabel.contains('класс');

    return LayoutBuilder(
      builder: (context, c) {
        final h = c.maxHeight;
        final w = c.maxWidth;
        final tile = h * 0.36;

        Widget symbolTile(String text, double angle, {bool accent = false}) {
          return Transform.rotate(
            angle: angle,
            child: Container(
              width: tile,
              height: tile,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: accent
                    ? AppPalette.accent
                    : Colors.white.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(tile * 0.28),
                border: accent
                    ? null
                    : Border.all(
                        color: Colors.white.withValues(alpha: 0.18), width: 1),
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Padding(
                  padding: EdgeInsets.all(tile * 0.14),
                  child: Text(
                    text,
                    style: TextStyle(
                      fontSize: tile * 0.5,
                      fontWeight: FontWeight.w600,
                      fontFamily: 'serif',
                      color: accent
                          ? Colors.white
                          : Colors.white.withValues(alpha: 0.75),
                      height: 1,
                    ),
                  ),
                ),
              ),
            ),
          );
        }

        return Container(
          color: AppPalette.midnight,
          child: Stack(
            clipBehavior: Clip.hardEdge,
            children: [
              // To'q sariq nur (o'ng yuqori)
              Positioned(
                right: -w * 0.18,
                top: -h * 0.9,
                child: Container(
                  width: w * 0.75,
                  height: w * 0.75,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        AppPalette.accent.withValues(alpha: 0.38),
                        AppPalette.accent.withValues(alpha: 0),
                      ],
                    ),
                  ),
                ),
              ),
              // Ingichka chiziqlar — daftar katagi
              Positioned.fill(
                child: CustomPaint(painter: _CoverLinesPainter()),
              ),
              // Sinf raqami (yoki nom)
              Positioned(
                left: h * 0.18,
                top: 0,
                bottom: 0,
                child: Center(
                  child: digits != null
                      ? Row(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            Text(
                              digits,
                              style: TextStyle(
                                // Ikki xonali sinf belgilarga tegmasligi uchun
                                fontSize:
                                    digits.length > 1 ? h * 0.54 : h * 0.66,
                                fontWeight: FontWeight.w900,
                                color: Colors.white,
                                letterSpacing: -h * 0.03,
                                height: 1,
                              ),
                            ),
                            SizedBox(width: h * 0.05),
                            Text(
                              isRu ? 'кл' : 'sinf',
                              style: TextStyle(
                                fontSize: h * 0.17,
                                fontWeight: FontWeight.w800,
                                color: AppPalette.accent,
                                height: 1,
                              ),
                            ),
                          ],
                        )
                      : Icon(Icons.menu_book_rounded,
                          size: h * 0.48, color: Colors.white),
                ),
              ),
              // Fanga mos belgilar
              Positioned(
                right: h * 0.58,
                top: h * 0.12,
                child: symbolTile(symbols[0], -0.18),
              ),
              Positioned(
                right: h * 0.14,
                top: h * 0.08,
                child: symbolTile(symbols[1], 0.14, accent: true),
              ),
              Positioned(
                right: h * 0.32,
                bottom: h * 0.08,
                child: symbolTile(symbols[2], -0.08),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Muqova fonidagi juda xira katak chiziqlari.
class _CoverLinesPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.05)
      ..strokeWidth = 1;
    final step = size.height / 4;
    for (double x = step; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = step; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _CoverLinesPainter oldDelegate) => false;
}
