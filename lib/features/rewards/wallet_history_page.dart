import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/app_bloc/app_bloc.dart';
import '../../core/theme/app_palette.dart';
import '../../core/widgets/dash_ui.dart';
import 'rewards_api.dart';
import 'rewards_texts.dart';

const _green = Color(0xFF16A34A);
const _red = Color(0xFFDC2626);

/// Tarix: ball, tanga, so'm va gol bo'yicha barcha kirim/chiqimlar (saytdagi /dashboard/student/history).
class WalletHistoryPage extends StatefulWidget {
  const WalletHistoryPage({super.key});

  @override
  State<WalletHistoryPage> createState() => _WalletHistoryPageState();
}

class _WalletHistoryPageState extends State<WalletHistoryPage> {
  static const _pageSize = 20;
  static const _tabs = ['all', 'score', 'coin', 'som', 'gol'];

  final _scroll = ScrollController();
  String _tab = 'all';
  DateTimeRange? _range;

  final List<Map<String, dynamic>> _rows = [];
  Map<String, dynamic> _summary = {};
  int _count = 0;
  int _page = 0;
  bool _loading = false;
  bool _error = false;
  int _requestId = 0;

  bool get _hasMore => _rows.length < _count;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      if (_scroll.position.pixels > _scroll.position.maxScrollExtent - 300) _loadMore();
    });
    _reload();
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _reload() async {
    _rows.clear();
    _page = 0;
    _count = 0;
    await _loadMore(force: true);
  }

  Future<void> _loadMore({bool force = false}) async {
    if (_loading && !force) return;
    if (!force && !_hasMore) return;
    final id = ++_requestId;
    setState(() {
      _loading = true;
      _error = false;
    });
    try {
      final data = await RewardsApi.walletHistory(
        currency: _tab == 'all' ? null : _tab,
        dateFrom: _range?.start,
        dateTo: _range?.end,
        page: _page + 1,
        pageSize: _pageSize,
      );
      if (!mounted || id != _requestId) return; // filtr o'zgargan — eski javob tashlanadi
      setState(() {
        _page += 1;
        _count = asInt(data['count']);
        _summary = asMap(data['summary']);
        _rows.addAll(asMapList(data['results']));
      });
    } catch (_) {
      if (mounted && id == _requestId) setState(() => _error = true);
    } finally {
      if (mounted && id == _requestId) setState(() => _loading = false);
    }
  }

  void _selectTab(String tab) {
    if (tab == _tab) return;
    HapticFeedback.selectionClick();
    setState(() => _tab = tab);
    _reload();
  }

  Future<void> _pickRange(String locale) async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      // Ilova tili bilan ochiladi
      context: context,
      firstDate: DateTime(2023),
      lastDate: now,
      initialDateRange: _range,
      helpText: rt(locale, 'history'),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(colorScheme: const ColorScheme.light(primary: AppPalette.accent)),
        child: child!,
      ),
    );
    if (picked == null) return;
    setState(() => _range = picked);
    _reload();
  }

  @override
  Widget build(BuildContext context) {
    final locale = context.select<AppBloc, String>((b) => b.state.appLocale ?? 'uz');
    // Qorong'i/yorug' rejim almashganda sahifa qayta chizilsin
    context.select<AppBloc, ThemeMode?>((b) => b.state.themeMode);
    final topInset = MediaQueryData.fromView(View.of(context)).padding.top;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppPalette.sheet,
        body: RefreshIndicator(
          color: AppPalette.accent,
          edgeOffset: topInset,
          onRefresh: _reload,
          child: CustomScrollView(
            controller: _scroll,
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(child: _hero(locale, topInset)),
              SliverToBoxAdapter(child: _filters(locale)),
              ..._list(locale),
              const SliverToBoxAdapter(child: SizedBox(height: 32)),
            ],
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------
  // Qora sarlavha: orqaga, nom, 2x2 hisob plitkalari, varaq cheti
  // ---------------------------------------------------------------------
  Widget _hero(String locale, double topInset) {
    return Container(
      color: AppPalette.midnight,
      child: Stack(
        children: [
          Positioned(
            top: -70,
            right: -50,
            child: Container(
              width: 240,
              height: 240,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(colors: [
                  AppPalette.accent.withValues(alpha: 0.28),
                  AppPalette.accent.withValues(alpha: 0.0),
                ]),
              ),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(height: topInset),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                child: Row(
                  children: [
                    Material(
                      color: Colors.white.withValues(alpha: 0.08),
                      shape: CircleBorder(side: BorderSide(color: Colors.white.withValues(alpha: 0.08))),
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: () => Navigator.of(context).maybePop(),
                        child: const SizedBox(
                          width: 42,
                          height: 42,
                          child: Icon(Icons.arrow_back_rounded, color: Colors.white, size: 21),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      rt(locale, 'history'),
                      style: const TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                        letterSpacing: -0.6,
                        height: 1.1,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      rt(locale, 'historySub'),
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: Colors.white.withValues(alpha: 0.55),
                      ),
                    ),
                  ],
                ),
              ),
              _summaryGrid(locale),
              // Varaqning yumaloq cheti
              Container(
                height: 26,
                decoration: BoxDecoration(
                  color: AppPalette.sheet,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _summaryGrid(String locale) {
    final loading = _summary.isEmpty && _loading;

    Widget card(String key, String unit, String label, {bool accent = false}) {
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: accent ? AppPalette.accent : Colors.white.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(20),
          border: accent ? null : Border.all(color: Colors.white.withValues(alpha: 0.08)),
        ),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: accent ? 0.2 : 0.08),
                borderRadius: BorderRadius.circular(13),
              ),
              child: Center(child: _currencyIcon(key, 24, onDark: true)),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text.rich(
                      TextSpan(children: [
                        TextSpan(
                          text: loading ? '…' : fmtMoney(_summary[key] ?? 0),
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                          ),
                        ),
                        TextSpan(
                          text: ' $unit',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: Colors.white.withValues(alpha: accent ? 0.85 : 0.6),
                          ),
                        ),
                      ]),
                    ),
                  ),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Colors.white.withValues(alpha: accent ? 0.85 : 0.5),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 22),
      child: Column(
        children: [
          Row(children: [
            Expanded(child: card('gol', rt(locale, 'gol'), rt(locale, 'totalGol'), accent: true)),
            const SizedBox(width: 10),
            Expanded(child: card('som', rt(locale, 'som'), rt(locale, 'totalSom'))),
          ]),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(child: card('coin', rt(locale, 'coin'), rt(locale, 'totalCoin'))),
            const SizedBox(width: 10),
            Expanded(child: card('score', rt(locale, 'score'), rt(locale, 'totalScore'))),
          ]),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------
  // Filtrlar: valyuta tablari va sana oralig'i
  // ---------------------------------------------------------------------
  Widget _filters(String locale) {
    const labels = {'all': 'tabAll', 'score': 'tabScore', 'coin': 'tabCoin', 'som': 'tabSom', 'gol': 'tabGol'};
    final rangeText = _range == null
        ? rt(locale, 'allTime')
        : '${fmtDate(_range!.start.toIso8601String())} – ${fmtDate(_range!.end.toIso8601String())}';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 44,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: _tabs.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (_, i) {
              final key = _tabs[i];
              final active = key == _tab;
              return GestureDetector(
                onTap: () => _selectTab(key),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: BoxDecoration(
                    color: active ? AppPalette.text : AppPalette.surface,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: active ? AppPalette.text : AppPalette.hairline),
                  ),
                  child: Row(
                    children: [
                      key == 'all'
                          ? Icon(Icons.grid_view_rounded,
                              size: 17, color: active ? AppPalette.accent : AppPalette.text)
                          : _currencyIcon(key, 18, onDark: active),
                      const SizedBox(width: 7),
                      Text(
                        rt(locale, labels[key]!),
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: active ? AppPalette.onText : AppPalette.text,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: Row(
            children: [
              Material(
                color: AppPalette.surface,
                shape: StadiumBorder(side: BorderSide(color: AppPalette.hairline)),
                child: InkWell(
                  customBorder: const StadiumBorder(),
                  onTap: () => _pickRange(locale),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(6, 6, 12, 6),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            color: AppPalette.midnight,
                            shape: BoxShape.circle,
                            border: Border.fromBorderSide(AppPalette.darkTileSide),
                          ),
                          child: const Icon(Icons.calendar_month_rounded, size: 15, color: AppPalette.accent),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          rangeText,
                          style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: AppPalette.text),
                        ),
                        const SizedBox(width: 4),
                        const Icon(Icons.expand_more_rounded, size: 18, color: AppPalette.muted),
                      ],
                    ),
                  ),
                ),
              ),
              if (_range != null) ...[
                const SizedBox(width: 6),
                Material(
                  color: AppPalette.iconBg,
                  shape: const CircleBorder(),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: () {
                      setState(() => _range = null);
                      _reload();
                    },
                    child: SizedBox(
                      width: 34,
                      height: 34,
                      child: Icon(Icons.close_rounded, size: 18, color: AppPalette.text),
                    ),
                  ),
                ),
              ],
              const Spacer(),
              if (_count > 0)
                Text(
                  rtf(locale, 'records', _count),
                  style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppPalette.muted),
                ),
            ],
          ),
        ),
        const SizedBox(height: 14),
      ],
    );
  }

  List<Widget> _list(String locale) {
    if (_rows.isEmpty) {
      Widget body;
      if (_loading) {
        body = const Padding(
          padding: EdgeInsets.only(top: 60),
          child: Center(child: CircularProgressIndicator(color: AppPalette.accent)),
        );
      } else if (_error) {
        body = Padding(
          padding: const EdgeInsets.only(top: 50),
          child: Column(
            children: [
              Text(rt(locale, 'error'), style: const TextStyle(fontSize: 15, color: _red)),
              const SizedBox(height: 14),
              Material(
                color: AppPalette.text,
                shape: const StadiumBorder(),
                child: InkWell(
                  customBorder: const StadiumBorder(),
                  onTap: _reload,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                    child: Text(
                      rt(locale, 'retry'),
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppPalette.onText),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      } else {
        body = Padding(
          padding: const EdgeInsets.only(top: 50),
          child: Column(
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(color: AppPalette.iconBg, borderRadius: BorderRadius.circular(22)),
                child: const Icon(Icons.history_rounded, size: 34, color: AppPalette.muted),
              ),
              const SizedBox(height: 14),
              Text(rt(locale, 'empty'), style: const TextStyle(fontSize: 15, color: AppPalette.muted)),
            ],
          ),
        );
      }
      return [SliverToBoxAdapter(child: body)];
    }
    return [
      SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        sliver: SliverList(
          delegate: SliverChildBuilderDelegate(
            (context, i) => _rowCard(_rows[i], locale),
            childCount: _rows.length,
          ),
        ),
      ),
      if (_hasMore || _loading)
        const SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.all(16),
            child: Center(
              child: SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(strokeWidth: 2.5, color: AppPalette.accent),
              ),
            ),
          ),
        ),
    ];
  }

  Widget _rowCard(Map<String, dynamic> row, String locale) {
    final source = '${row['source'] ?? 'other'}';
    final icon = _sourceIcons[source] ?? _sourceIcons['other']!;
    final amount = asInt(row['amount']);
    final currency = '${row['currency'] ?? ''}';
    final balance = row['balance_after'];
    final description = '${row['description'] ?? ''}'.trim();
    const tabKeys = {'score': 'tabScore', 'coin': 'tabCoin', 'som': 'tabSom', 'gol': 'tabGol'};
    final positive = amount >= 0;
    final amountColor = positive ? _green : _red;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppPalette.surface,
        borderRadius: BorderRadius.circular(22),
        border: AppPalette.isDark ? Border.all(color: AppPalette.hairline) : null,
        boxShadow: AppPalette.isDark
            ? null
            : [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 14, offset: const Offset(0, 4))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: AppPalette.midnight,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.fromBorderSide(AppPalette.darkTileSide),
                ),
                child: Icon(icon, size: 22, color: AppPalette.accent),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      rt(locale, 'src_$source'),
                      style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800, color: AppPalette.text),
                    ),
                    if (description.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        description,
                        style: TextStyle(
                          fontSize: 13,
                          height: 1.35,
                          color: AppPalette.text.withValues(alpha: 0.65),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: amountColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '${positive ? '+' : '−'}${fmtMoney(amount.abs())}',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: amountColor),
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Divider(height: 1, color: AppPalette.hairline),
          ),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(color: AppPalette.iconBg, borderRadius: BorderRadius.circular(20)),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _currencyIcon(currency, 15),
                    const SizedBox(width: 5),
                    Text(
                      rt(locale, tabKeys[currency] ?? 'tabAll'),
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppPalette.text),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Icon(Icons.schedule_rounded, size: 13, color: AppPalette.muted),
              const SizedBox(width: 3),
              Expanded(
                child: Text(
                  fmtWhen(row['created_at'], locale),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12, color: AppPalette.muted),
                ),
              ),
              if (balance != null)
                Text.rich(TextSpan(children: [
                  TextSpan(
                    text: '${rt(locale, 'balance')}: ',
                    style: const TextStyle(fontSize: 12, color: AppPalette.muted),
                  ),
                  TextSpan(
                    text: fmtMoney(balance),
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: AppPalette.text),
                  ),
                ])),
            ],
          ),
        ],
      ),
    );
  }
}

/// Manba → ikonka (hammasi qora quti ichida to'q sariq rangda chiziladi)
const Map<String, IconData> _sourceIcons = {
  'daily_login': Icons.event_available_rounded,
  'lesson': Icons.play_arrow_rounded,
  'weekly_test': Icons.emoji_events_rounded,
  'battle': Icons.sports_kabaddi_rounded,
  'reward': Icons.card_giftcard_rounded,
  'fine': Icons.gpp_maybe_rounded,
  'convert': Icons.swap_horiz_rounded,
  'shop': Icons.shopping_cart_rounded,
  'book': Icons.menu_book_rounded,
  'transfer': Icons.send_rounded,
  'other': Icons.radio_button_checked_rounded,
};

/// Valyuta belgisi: gol — futbol to'pi, qolganlari ilovadagi 3D rasmlar
Widget _currencyIcon(String currency, double size, {bool onDark = false}) {
  const images = {
    'score': 'assets/images/stat_ball.webp',
    'coin': 'assets/images/stat_coins.webp',
    'som': 'assets/images/stat_money.webp',
  };
  final image = images[currency];
  if (image == null) {
    return Icon(Icons.sports_soccer_rounded, size: size, color: onDark ? Colors.white : AppPalette.text);
  }
  return Image.asset(image, width: size, height: size, fit: BoxFit.contain);
}
