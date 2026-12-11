import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:http/http.dart' as http;
import 'package:my_flutter_template/core/app_bloc/app_bloc.dart';
import 'package:my_flutter_template/core/local_source/local_source.dart';
import 'package:my_flutter_template/core/widgets/upper_text_formatter.dart';
import 'package:my_flutter_template/features/home/data/models/payment_data_response.dart';
import 'package:my_flutter_template/features/home/presentation/page_parts/home_localizations.dart';
import 'package:my_flutter_template/features/screen_lock/presentation/widgets/upper_text_widget.dart';
import 'package:url_launcher/url_launcher.dart';
import 'dart:convert';

import '../../../../../../injector_container.dart';
import '../../../../data/models/subscription_plan.dart';

class TarifRejasiScreen extends StatefulWidget {
  const TarifRejasiScreen({super.key});

  @override
  State<TarifRejasiScreen> createState() => _TarifRejasiScreenState();
}

class _TarifRejasiScreenState extends State<TarifRejasiScreen> {
  List<SubscriptionPlan> plans = [];
  bool isLoading = true;
  String? errorMessage;

  @override
  void initState() {
    super.initState();
    fetchSubscriptionPlans();
  }

  Future<void> fetchSubscriptionPlans() async {
    try {
      final response = await http.get(
        Uri.parse('https://api.iqmath.uz/api/v1/payments/plans/'),
      );
      alice.onHttpResponse(response);

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        setState(() {
          plans = data
              .map((json) => SubscriptionPlan.fromJson(json))
              .where((plan) => plan.isActive)
              .toList();
          isLoading = false;
        });
      } else {
        setState(() {
          errorMessage = 'error';
          isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        errorMessage = 'internet';
        isLoading = false;
      });
    }
  }

  // ───────────────────────── UI ─────────────────────────
  static const _kDark = Color(0xFF14161B);
  static const _kDarkCard = Color(0xFF16181D);
  static const _kTile = Color(0xFF23262D);
  static const _kInk = Color(0xFF111111);
  static const _kMuted = Color(0xFF6B7078);
  static const _kGreyText = Color(0xFF8A8F98);
  static const _kOrange = Color(0xFFFF6A13);
  static const _kSheet = Color(0xFFF1F2F4);
  static const _kLightCard = Color(0xFFFAFAFB);

  int? _selectedMonths;

  /// Bazadagi tariflarning oylari (1, 3, 6, 12 ...), o'sish tartibida
  List<int> get _monthOptions {
    final list = plans.map((p) => p.months).toSet().toList()..sort();
    return list;
  }

  /// Tab ustidagi "-8%" — shu muddatni olsa 1 oylikka nisbatan qancha tejaladi.
  /// 1 oylik tarif bo'lmasa — eng katta chegirma foizi.
  int _tabSaving(int months) {
    if (months <= 1) return 0;
    int best = 0;
    for (final p in plans.where((p) => p.months == months)) {
      final base = plans.where((b) => b.months == 1 && _isPro(b) == _isPro(p));
      if (base.isNotEmpty && base.first.salePrice > 0) {
        final full = base.first.salePrice * months;
        final s = ((1 - p.salePrice / full) * 100).round();
        if (s > best) best = s;
      } else if (p.discountPercent > best) {
        best = p.discountPercent;
      }
    }
    return best;
  }

  bool _isPro(SubscriptionPlan p) {
    final name = '${p.nameUz ?? ''} ${p.nameRu ?? ''}'.toLowerCase();
    return name.contains('pro');
  }

  String _money(num v) => v.round().toString().replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+(?!\d))'), (m) => '${m[1]} ');

  String _som(String? locale) => locale == 'ru' ? 'сум' : "so'm";

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AppBloc, AppState>(
      builder: (context, appState) {
        final locale = appState.appLocale;

        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle.light,
          child: Scaffold(
            backgroundColor: _kDark,
            body: SafeArea(
              bottom: false,
              child: _body(locale),
            ),
          ),
        );
      },
    );
  }

  // ── Qorong'i sarlavha: orqaga, nom, matematik belgilar ──
  Widget _header(String? locale) {
    return SizedBox(
      width: double.infinity,
      height: 156,
      child: Stack(
        children: [
          // Matematik belgilar — butun sarlavha bo'ylab tarqatilgan
          Positioned.fill(
            child: IgnorePointer(
              child: LayoutBuilder(
                builder: (context, c) {
                  final w = c.maxWidth;
                  return Stack(
                    clipBehavior: Clip.none,
                    children: [
                      _mathTile('Σ',
                          left: w * 0.32, top: 10, size: 30, angle: -0.22),
                      _mathTile('π',
                          left: w * 0.56, top: 22, size: 32, angle: 0.14),
                      _mathTile('∫',
                          left: w - 48, top: 6, size: 28, angle: 0.2),
                      _mathTile('∞',
                          left: w - 58, top: 96, size: 30, angle: 0.1),
                      _mathTile('√',
                          left: w * 0.74, top: 52, size: 26, angle: -0.12),
                    ],
                  );
                },
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 20, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Material(
                  color: _kTile,
                  shape: CircleBorder(
                    side: BorderSide(color: Colors.white.withOpacity(0.08)),
                  ),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: () => Navigator.pop(context),
                    child: const SizedBox(
                      width: 44,
                      height: 44,
                      child: Icon(Icons.arrow_back_rounded,
                          color: Colors.white, size: 22),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  PaymentTranslations.t('selectPlan', locale),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 27,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  locale == 'ru'
                      ? 'Изучайте математику системно'
                      : "Matematikani tizimli o'rganing",
                  style: const TextStyle(
                    color: Color(0xFFA1A6AE),
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _mathTile(String symbol,
      {required double left,
      required double top,
      required double angle,
      double size = 56}) {
    return Positioned(
      left: left,
      top: top,
      child: Transform.rotate(
        angle: angle,
        child: Container(
          width: size,
          height: size,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.03),
            borderRadius: BorderRadius.circular(size * 0.27),
            border: Border.all(color: Colors.white.withOpacity(0.12), width: 1.2),
          ),
          child: Text(
            symbol,
            style: TextStyle(
              color: Colors.white.withOpacity(0.32),
              fontSize: size * 0.48,
              fontWeight: FontWeight.w400,
            ),
          ),
        ),
      ),
    );
  }

  Widget _body(String? locale) {
    if (isLoading) {
      return Column(
        children: [
          _header(locale),
          const Expanded(
            child: Center(
                child: CircularProgressIndicator(color: _kOrange)),
          ),
        ],
      );
    }
    if (errorMessage != null) {
      return Column(
        children: [
          _header(locale),
          Expanded(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.wifi_off_rounded,
                        size: 60, color: Colors.white.withOpacity(0.35)),
                    const SizedBox(height: 16),
                    Text(
                      errorMessage == 'error'
                          ? PaymentTranslations.t('errorLoadingData', locale)
                          : PaymentTranslations.t('internetError', locale),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          color: Color(0xFFA1A6AE), fontSize: 16),
                    ),
                    const SizedBox(height: 24),
                    _filledButton(
                      label: PaymentTranslations.t('retryButton', locale),
                      onTap: () {
                        setState(() {
                          isLoading = true;
                          errorMessage = null;
                        });
                        fetchSubscriptionPlans();
                      },
                      showArrow: false,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      );
    }

    final options = _monthOptions;
    if (options.isEmpty) return _header(locale);
    final selected =
        options.contains(_selectedMonths) ? _selectedMonths! : options.first;
    final visible = plans.where((p) => p.months == selected).toList()
      ..sort((a, b) => (_isPro(a) ? 1 : 0).compareTo(_isPro(b) ? 1 : 0));

    return Column(
      children: [
        _header(locale),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 18),
          child: _monthTabs(options, selected, locale),
        ),
        Expanded(
          child: Container(
            decoration: const BoxDecoration(
              color: _kSheet,
              borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
            ),
            clipBehavior: Clip.antiAlias,
            child: RefreshIndicator(
              onRefresh: fetchSubscriptionPlans,
              color: _kOrange,
              child: ListView(
                padding: EdgeInsets.fromLTRB(
                    14, 14, 14, 20 + MediaQuery.of(context).padding.bottom),
                children: [
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 250),
                    child: Column(
                      key: ValueKey(selected),
                      children: [
                        for (final plan in visible) ...[
                          _planCard(plan, locale),
                          const SizedBox(height: 14),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    locale == 'ru'
                        ? 'Оплата через Click и Payme · Отменить можно в любое время'
                        : "To'lov Click va Payme orqali · Istalgan vaqtda bekor qilish mumkin",
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: _kMuted,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ── Muddat tablari (1 / 3 / 12 oylik) ──
  Widget _monthTabs(List<int> options, int selected, String? locale) {
    final children = <Widget>[];
    for (var i = 0; i < options.length; i++) {
      final m = options[i];
      final on = m == selected;
      final saving = _tabSaving(m);

      if (i > 0) {
        final prevOn = options[i - 1] == selected;
        children.add(Container(
          width: 1,
          height: 26,
          color: (on || prevOn)
              ? Colors.transparent
              : Colors.white.withOpacity(0.14),
        ));
      }

      children.add(Expanded(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => setState(() => _selectedMonths = m),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOut,
            height: 50,
            decoration: BoxDecoration(
              color: on ? Colors.white : Colors.transparent,
              borderRadius: BorderRadius.circular(26),
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      locale == 'ru' ? '$m мес' : '$m oylik',
                      style: TextStyle(
                        fontSize: 16.5,
                        fontWeight: FontWeight.w700,
                        color: on ? _kInk : Colors.white,
                      ),
                    ),
                    if (saving > 0) ...[
                      const SizedBox(width: 7),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 7, vertical: 3),
                        decoration: BoxDecoration(
                          color: _kOrange,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '-$saving%',
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ));
    }

    return Container(
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: const Color(0xFF1D2026),
        borderRadius: BorderRadius.circular(32),
        border: Border.all(color: Colors.white.withOpacity(0.08)),
      ),
      child: Row(children: children),
    );
  }

  // ── Tarif kartasi ──
  Widget _planCard(SubscriptionPlan plan, String? locale) {
    final pro = _isPro(plan);
    final name = (locale == 'ru' ? plan.nameRu : plan.nameUz) ??
        plan.nameUz ??
        (pro ? 'Start Pro' : 'Start');
    final tagline = pro
        ? (locale == 'ru'
            ? 'Больше возможностей, выше результат'
            : "Ko'proq imkoniyat, yuqori natija")
        : (locale == 'ru'
            ? 'Идеальный выбор для старта'
            : 'Boshlash uchun ideal tanlov');

    // price_per_month — tarifning to'liq narxi, sale_price — chegirmali narx
    final months = plan.months <= 0 ? 1 : plan.months;
    final original = double.tryParse(plan.pricePerMonth) ?? 0;
    final hasDiscount = plan.discountPercent > 0 && original > plan.salePrice;
    final perMonth = plan.salePrice / months;
    final originalPerMonth = original / months;

    final categoryTitle = plan.category != null
        ? (locale == 'ru' ? plan.category!.titleRu : plan.category!.titleUz)
        : null;
    final badge = categoryTitle ??
        (pro ? (locale == 'ru' ? 'Самый популярный' : 'Eng ommabop') : null);

    final titleColor = pro ? Colors.white : _kInk;
    final subColor = pro ? const Color(0xFFA1A6AE) : _kMuted;
    final perLabel = locale == 'ru' ? '/ мес' : '/ oy';

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 18, 18, 18),
      decoration: BoxDecoration(
        color: pro ? _kDarkCard : _kLightCard,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(pro ? 0.18 : 0.04),
            blurRadius: pro ? 22 : 14,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Ikonka
              Container(
                width: 62,
                height: 62,
                decoration: BoxDecoration(
                  color: pro ? const Color(0xFF2A2D34) : const Color(0xFFECEDF0),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(
                  pro
                      ? Icons.workspace_premium_outlined
                      : Icons.view_in_ar_outlined,
                  color: pro ? Colors.white : _kInk,
                  size: 32,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 26,
                              fontWeight: FontWeight.w800,
                              color: titleColor,
                              letterSpacing: -0.5,
                              height: 1.15,
                            ),
                          ),
                        ),
                        if (badge != null) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: _kOrange,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              badge,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      tagline,
                      style: TextStyle(
                          fontSize: 14, color: subColor, height: 1.3),
                    ),
                    const SizedBox(height: 12),
                    // Eski narx + chegirma
                    if (hasDiscount)
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              '${_money(originalPerMonth)} ${_som(locale)}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 15,
                                color: subColor,
                                decoration: TextDecoration.lineThrough,
                                decorationColor: subColor,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 9, vertical: 3),
                            decoration: BoxDecoration(
                              color: _kOrange,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              '-${plan.discountPercent}%',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ),
                    // Narx / oy
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(
                            '${_money(perMonth)} ${_som(locale)}',
                            style: TextStyle(
                              fontSize: 33,
                              fontWeight: FontWeight.w800,
                              color: titleColor,
                              letterSpacing: -0.8,
                              height: 1.2,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            perLabel,
                            style: TextStyle(
                              fontSize: 17,
                              color: subColor,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (months > 1)
                      Text(
                        locale == 'ru'
                            ? 'Итого за $months мес: ${_money(plan.salePrice)} ${_som(locale)}'
                            : 'Jami $months oyga: ${_money(plan.salePrice)} ${_som(locale)}',
                        style: TextStyle(
                          fontSize: 13,
                          color: subColor,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            height: 1,
            color: pro
                ? Colors.white.withOpacity(0.12)
                : const Color(0xFFE6E7EA),
          ),
          const SizedBox(height: 12),
          // Imkoniyatlar
          ...plan.benefits.map((b) => _benefitRow(b, pro, locale)),
          const SizedBox(height: 10),
          _buyButton(plan, pro, locale),
        ],
      ),
    );
  }

  Widget _benefitRow(Benefit b, bool pro, String? locale) {
    final on = b.isSelected;
    Color circle;
    Color iconColor;
    Color textColor;
    if (pro) {
      circle = on ? _kOrange : Colors.white.withOpacity(0.08);
      iconColor = on ? Colors.white : Colors.white.withOpacity(0.4);
      textColor = on ? Colors.white : Colors.white.withOpacity(0.4);
    } else {
      circle = const Color(0xFFE9EAEE);
      iconColor = on ? _kInk : _kGreyText;
      textColor = on ? _kInk : _kGreyText;
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.5),
      child: Row(
        children: [
          Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(shape: BoxShape.circle, color: circle),
            child: Icon(
              on ? Icons.check_rounded : Icons.close_rounded,
              color: iconColor,
              size: 16,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              locale == 'ru' ? b.titleRu : b.titleUz,
              style: TextStyle(
                fontSize: 15.5,
                fontWeight: FontWeight.w500,
                color: textColor,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buyButton(SubscriptionPlan plan, bool pro, String? locale) {
    if (plan.isPurchased) {
      return Container(
        height: 54,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: pro ? Colors.white.withOpacity(0.08) : const Color(0xFFECEDF0),
          borderRadius: BorderRadius.circular(30),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.check_circle_rounded,
                color: pro ? Colors.white70 : _kMuted, size: 20),
            const SizedBox(width: 8),
            Text(
              locale == 'ru' ? 'Тариф активен' : 'Tarif faol',
              style: TextStyle(
                color: pro ? Colors.white70 : _kMuted,
                fontSize: 16.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      );
    }
    void onTap() => _showPaymentBottomSheet(context, plan, locale);
    return pro
        ? _filledButton(label: _buyLabel(locale), onTap: onTap)
        : _outlineButton(label: _buyLabel(locale), onTap: onTap);
  }

  String _buyLabel(String? locale) =>
      locale == 'ru' ? 'Купить тариф' : 'Tarifni sotib olish';

  /// Oq to'ldirilgan tugma (qorong'i fon ustida)
  Widget _filledButton(
      {required String label,
      required VoidCallback onTap,
      bool showArrow = true}) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(30),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(30),
        child: SizedBox(
          height: 54,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 28),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(label,
                    style: const TextStyle(
                        color: _kInk,
                        fontSize: 16.5,
                        fontWeight: FontWeight.w700)),
                if (showArrow) ...[
                  const SizedBox(width: 10),
                  const Icon(Icons.arrow_forward_rounded,
                      color: _kInk, size: 22),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Qora ramkali tugma (och fon ustida)
  Widget _outlineButton({required String label, required VoidCallback onTap}) {
    return Material(
      color: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(30),
        side: const BorderSide(color: _kInk, width: 1.5),
      ),
      child: InkWell(
        onTap: onTap,
        customBorder: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(30),
        ),
        child: SizedBox(
          height: 54,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(label,
                  style: const TextStyle(
                      color: _kInk,
                      fontSize: 16.5,
                      fontWeight: FontWeight.w700)),
              const SizedBox(width: 10),
              const Icon(Icons.arrow_forward_rounded, color: _kInk, size: 22),
            ],
          ),
        ),
      ),
    );
  }

  void _showPaymentBottomSheet(
      BuildContext context, SubscriptionPlan plan, String? locale) {
    showDialog(
      context: context,
      barrierColor: Colors.black.withOpacity(0.5),
      builder: (context) => CouponDialog(plan: plan, locale: locale),
    );
  }
}

class SubscriptionPlan {
  final int id;
  final String? nameUz;
  final String? nameRu;
  final PlanCategory? category;
  final int months;
  final String monthsDisplay;
  final String monthsDisplayRu;
  final int discountPercent;
  final String pricePerMonth;
  final double salePrice;
  final List<Benefit> benefits;
  final bool isActive;
  final bool isPurchased;
  final String createdAt;
  final String updatedAt;

  SubscriptionPlan({
    required this.id,
    this.nameUz,
    this.nameRu,
    this.category,
    required this.months,
    required this.monthsDisplay,
    required this.monthsDisplayRu,
    required this.discountPercent,
    required this.pricePerMonth,
    required this.salePrice,
    required this.benefits,
    required this.isActive,
    required this.isPurchased,
    required this.createdAt,
    required this.updatedAt,
  });

  factory SubscriptionPlan.fromJson(Map<String, dynamic> json) {
    return SubscriptionPlan(
      id: json['id'],
      nameUz: json['name_uz'],
      nameRu: json['name_ru'],
      category: json['category'] != null
          ? PlanCategory.fromJson(json['category'])
          : null,
      months: json['months'],
      monthsDisplay: json['months_display'] ?? '${json['months']} oylik',
      monthsDisplayRu: json['months_display_ru'] ?? _generateRussianDisplay(json['months']),
      discountPercent: json['discount_percent'] ?? 0,
      pricePerMonth: json['price_per_month'],
      salePrice: (json['sale_price'] is int)
          ? (json['sale_price'] as int).toDouble()
          : json['sale_price'],
      benefits: (json['benefits'] as List)
          .map((benefit) => Benefit.fromJson(benefit))
          .toList(),
      isActive: json['is_active'] ?? true,
      isPurchased: json['is_purchased'] ?? false,
      createdAt: json['created_at'] ?? '',
      updatedAt: json['updated_at'] ?? '',
    );
  }

  static String _generateRussianDisplay(int months) {
    String word;
    if (months == 1) {
      word = 'месяц';
    } else if (months >= 2 && months <= 4) {
      word = 'месяца';
    } else {
      word = 'месяцев';
    }
    return '$months $word';
  }

  String getFormattedSalePrice() {
    return salePrice.toInt().toString().replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
          (Match m) => '${m[1]},',
    );
  }

  String getFormattedOriginalPrice() {
    final originalPrice = double.parse(pricePerMonth);
    return originalPrice.toInt().toString().replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
          (Match m) => '${m[1]},',
    );
  }

  String getFormattedPricePerMonth() {
    final originalPrice = double.parse(pricePerMonth);
    return '${originalPrice.toInt().toString().replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
          (Match m) => '${m[1]},',
    )} so\'m';
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name_uz': nameUz,
      'name_ru': nameRu,
      'category': category?.toJson(),
      'months': months,
      'months_display': monthsDisplay,
      'months_display_ru': monthsDisplayRu,
      'discount_percent': discountPercent,
      'price_per_month': pricePerMonth,
      'sale_price': salePrice,
      'benefits': benefits.map((b) => b.toJson()).toList(),
      'is_active': isActive,
      'is_purchased': isPurchased,
      'created_at': createdAt,
      'updated_at': updatedAt,
    };
  }
}

class PlanCategory {
  final int id;
  final String titleUz;
  final String titleRu;

  PlanCategory({
    required this.id,
    required this.titleUz,
    required this.titleRu,
  });

  factory PlanCategory.fromJson(Map<String, dynamic> json) {
    return PlanCategory(
      id: json['id'],
      titleUz: json['title_uz'],
      titleRu: json['title_ru'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title_uz': titleUz,
      'title_ru': titleRu,
    };
  }
}

class Benefit {
  final int id;
  final String titleUz;
  final String titleRu;
  final String description;
  final bool isSelected;

  Benefit({
    required this.id,
    required this.titleUz,
    required this.titleRu,
    required this.description,
    required this.isSelected,
  });

  factory Benefit.fromJson(Map<String, dynamic> json) {
    return Benefit(
      id: json['id'],
      titleUz: json['title_uz'],
      titleRu: json['title_ru'],
      description: json['description'] ?? '',
      isSelected: json['is_selected'] ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title_uz': titleUz,
      'title_ru': titleRu,
      'description': description,
      'is_selected': isSelected,
    };
  }
}

// Kupon Dialog Widget
class CouponDialog extends StatefulWidget {
  final SubscriptionPlan plan;
  final String? locale;

  const CouponDialog({
    Key? key,
    required this.plan,
    this.locale,
  }) : super(key: key);

  @override
  State<CouponDialog> createState() => _CouponDialogState();
}

class _CouponDialogState extends State<CouponDialog> {
  final TextEditingController _couponController = TextEditingController();
  bool isCheckingCoupon = false;
  String? couponMessage;
  bool? isCouponActive;
  Map<String, dynamic>? couponData;
  String? appliedCouponCode;

  @override
  void dispose() {
    _couponController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 40),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 20,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    PaymentTranslations.t('coupons', widget.locale),
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                      color: Colors.black,
                      letterSpacing: -0.5,
                    ),
                  ),
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.grey[100],
                      shape: BoxShape.circle,
                    ),
                    child: IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon:
                      Icon(Icons.close, color: Colors.grey[700], size: 22),
                      padding: const EdgeInsets.all(6),
                      constraints: const BoxConstraints(),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                PaymentTranslations.t('enterPromoCode', widget.locale),
                style: TextStyle(
                  fontSize: 15,
                  color: Colors.grey[500],
                  fontWeight: FontWeight.w400,
                ),
              ),
              const SizedBox(height: 28),

              // Plan Info Card
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8F9FA),
                  borderRadius: BorderRadius.circular(16),
                  border:
                  Border.all(color: const Color(0xFFE9ECEF), width: 1.5),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.locale == 'ru'
                                  ? widget.plan.monthsDisplayRu
                                  : widget.plan.monthsDisplay,
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w700,
                                color: Colors.black,
                                letterSpacing: -0.3,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              widget.locale == 'ru'
                                  ? 'Подписка на ${widget.plan.months} ${_getMonthWord(widget.plan.months)}'
                                  : '${widget.plan.months} oylik obuna',
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.grey[600],
                                fontWeight: FontWeight.w400,
                              ),
                            ),
                          ],
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              '${widget.plan.getFormattedSalePrice()} ${PaymentTranslations.t('som', widget.locale)}',
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                                color: Colors.black,
                                letterSpacing: -0.5,
                              ),
                            ),
                            if (widget.plan.discountPercent > 0)
                              Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Text(
                                  widget.plan.getFormattedPricePerMonth(),
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: Colors.grey[400],
                                    decoration: TextDecoration.lineThrough,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),

                    // Benefits in dialog
                    if (widget.plan.benefits.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          children: widget.plan.benefits.map((benefit) {
                            return Padding(
                              padding: const EdgeInsets.symmetric(vertical: 4),
                              child: Row(
                                children: [
                                  Icon(
                                    benefit.isSelected
                                        ? Icons.check_circle
                                        : Icons.cancel,
                                    color: benefit.isSelected
                                        ? const Color(0xFF00D9B5)
                                        : Colors.grey[400],
                                    size: 18,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      widget.locale == 'ru'
                                          ? benefit.titleRu
                                          : benefit.titleUz,
                                      style: TextStyle(
                                        fontSize: 13,
                                        color: benefit.isSelected
                                            ? Colors.black
                                            : Colors.grey[500],
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                    ],
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // Coupon Input
              Container(
                decoration: BoxDecoration(
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF6B8AFF).withOpacity(0.1),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: TextField(
                  controller: _couponController,
                  textCapitalization: TextCapitalization.characters,
                  inputFormatters: [
                    UpperCaseTextFormatter(),
                  ],
                  onChanged: (value) {
                    if (couponMessage != null) {
                      setState(() {
                        couponMessage = null;
                        isCouponActive = null;
                        couponData = null;
                        appliedCouponCode = null;
                      });
                    }
                  },
                  decoration: InputDecoration(
                    hintText: PaymentTranslations.t('promoCode', widget.locale),
                    hintStyle: TextStyle(
                      color: Colors.grey[350],
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                    ),
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(color: Colors.grey[200]!, width: 1.5),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(color: Colors.grey[200]!, width: 1.5),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(
                        color: Color(0xFF6B8AFF),
                        width: 2,
                      ),
                    ),
                    errorBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(
                        color: Colors.red,
                        width: 2,
                      ),
                    ),
                    focusedErrorBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(
                        color: Colors.red,
                        width: 2,
                      ),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 18,
                    ),
                  ),
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 1,
                  ),
                ),
              ),

              // Coupon Message
              if (couponMessage != null) ...[
                const SizedBox(height: 12),
                Container(
                  padding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: isCouponActive == true
                        ? const Color(0xFF00D9B5).withOpacity(0.1)
                        : Colors.red.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isCouponActive == true
                          ? const Color(0xFF00D9B5)
                          : Colors.red,
                      width: 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        isCouponActive == true
                            ? Icons.check_circle
                            : Icons.error_outline,
                        color: isCouponActive == true
                            ? const Color(0xFF00D9B5)
                            : Colors.red,
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          couponMessage!,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: isCouponActive == true
                                ? const Color(0xFF00D9B5)
                                : Colors.red,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              // Kupon qo'llanganda ko'rsatish
              if (couponData != null && isCouponActive == true) ...[
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        const Color(0xFF00D9B5).withOpacity(0.1),
                        const Color(0xFF00D9B5).withOpacity(0.05),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: const Color(0xFF00D9B5),
                      width: 2,
                    ),
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.local_offer,
                            color: Color(0xFF00D9B5),
                            size: 24,
                          ),
                          const SizedBox(width: 12),
                          Text(
                            PaymentTranslations.t(
                                'couponApplied', widget.locale),
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF00D9B5),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      _buildInfoRow(
                        PaymentTranslations.t('originalPrice', widget.locale),
                        '${_formatPrice(couponData!['original_price'])} ${PaymentTranslations.t('som', widget.locale)}',
                        isStrikethrough: true,
                      ),
                      const SizedBox(height: 8),
                      _buildInfoRow(
                        PaymentTranslations.t('promoCode', widget.locale),
                        couponData!['code'],
                        color: const Color(0xFF6B8AFF),
                      ),
                      const SizedBox(height: 8),
                      _buildInfoRow(
                        PaymentTranslations.t('discountPercent', widget.locale),
                        '${couponData!['discount_percent']}%',
                        color: const Color(0xFF00D9B5),
                      ),
                      const SizedBox(height: 8),
                      _buildInfoRow(
                        PaymentTranslations.t('discountAmount', widget.locale),
                        '-${_formatPrice(couponData!['saved_amount'])} ${PaymentTranslations.t('som', widget.locale)}',
                        color: const Color(0xFF00D9B5),
                      ),
                      const SizedBox(height: 16),
                      Container(
                        width: double.infinity,
                        height: 1,
                        color: const Color(0xFF00D9B5).withOpacity(0.3),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            PaymentTranslations.t('finalPrice', widget.locale),
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: Colors.black,
                            ),
                          ),
                          Text(
                            '${_formatPrice(couponData!['sale_price'])} ${PaymentTranslations.t('som', widget.locale)}',
                            style: const TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF00D9B5),
                              letterSpacing: -0.5,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 20),

              // Check Button
              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton(
                  onPressed: isCheckingCoupon
                      ? null
                      : () {
                    _checkCoupon();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF6B8AFF),
                    disabledBackgroundColor: Colors.grey[300],
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    elevation: 0,
                    shadowColor: const Color(0xFF6B8AFF).withOpacity(0.3),
                  ),
                  child: isCheckingCoupon
                      ? const SizedBox(
                    height: 24,
                    width: 24,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2.5,
                    ),
                  )
                      : Text(
                    PaymentTranslations.t('checkCoupon', widget.locale),
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                      letterSpacing: 0.2,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 12),

              // Back Button
              SizedBox(
                width: double.infinity,
                height: 54,
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(color: Colors.grey[300]!, width: 1.5),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    backgroundColor: Colors.white,
                  ),
                  child: Text(
                    PaymentTranslations.t('back', widget.locale),
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: Colors.grey[700],
                      letterSpacing: 0.2,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 12),

              // Payment Button
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: isCheckingCoupon
                      ? null
                      : () {
                    _initiatePayment();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF00D9B5),
                    disabledBackgroundColor: Colors.grey[300],
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 0,
                  ),
                  child: isCheckingCoupon
                      ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2,
                    ),
                  )
                      : Text(
                    PaymentTranslations.t(
                        'proceedToPayment', widget.locale),
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _getMonthWord(int months) {
    if (months == 1) return 'месяц';
    if (months >= 2 && months <= 4) return 'месяца';
    return 'месяцев';
  }

  Widget _buildInfoRow(String label, String value,
      {bool isStrikethrough = false, Color? color}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 15,
            color: Colors.grey[600],
            fontWeight: FontWeight.w400,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: color ?? Colors.black,
            decoration: isStrikethrough ? TextDecoration.lineThrough : null,
            decorationColor: Colors.grey[400],
            decorationThickness: 2,
          ),
        ),
      ],
    );
  }

  String _formatPrice(dynamic price) {
    if (price == null) return '0';
    double priceValue =
    price is String ? double.parse(price) : price.toDouble();
    return priceValue.toStringAsFixed(0).replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
          (Match m) => '${m[1]},',
    );
  }

  void _initiatePayment() async {
    setState(() {
      isCheckingCoupon = true;
    });

    var token = sl<LocalSource>().getAccessToken();

    try {
      Map<String, dynamic> requestBody = {
        'subscription_id': widget.plan.id,
      };

      if (appliedCouponCode != null && appliedCouponCode!.isNotEmpty) {
        requestBody['coupon_code'] = appliedCouponCode;
      }

      final response = await http.post(
        Uri.parse('https://api.iqmath.uz/api/v1/payments/initiate-payment/'),
        headers: {
          'Authorization': '$token',
          'Content-Type': 'application/json',
        },
        body: json.encode(requestBody),
      );
      alice.onHttpResponse(response);

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = json.decode(response.body);
        final paymentResponse = PaymentDataResponse.fromJson(data);

        final deeplink = paymentResponse.paymentData.data.deeplink;

        setState(() {
          isCheckingCoupon = false;
        });

        Navigator.pop(context);

        final uri = Uri.parse(deeplink);
        if (await canLaunchUrl(uri)) {
          await launchUrl(uri, mode: LaunchMode.externalApplication);
        } else {
          _showMessage(
              PaymentTranslations.t('paymentOpenError', widget.locale));
        }
      } else {
        setState(() {
          isCheckingCoupon = false;
        });
        _showMessage(PaymentTranslations.t('paymentInitError', widget.locale));
      }
    } catch (e) {
      setState(() {
        isCheckingCoupon = false;
      });
      debugPrint(e.toString());
      _showMessage(PaymentTranslations.t('internetError', widget.locale));
    }
  }

  void _checkCoupon() async {
    String couponCode = _couponController.text.trim();
    if (couponCode.isEmpty) {
      setState(() {
        couponMessage = PaymentTranslations.t('enterCouponCode', widget.locale);
        isCouponActive = false;
      });
      return;
    }

    setState(() {
      isCheckingCoupon = true;
      couponMessage = null;
      isCouponActive = null;
      couponData = null;
      appliedCouponCode = null;
    });

    var token = sl<LocalSource>().getAccessToken();

    try {
      final response = await http.post(
        Uri.parse('https://api.iqmath.uz/api/v1/payments/check-coupon/'),
        headers: {
          'Authorization': '$token',
          'Content-Type': 'application/json',
        },
        body: json.encode({
          'code': couponCode,
          'subscription_id': widget.plan.id,
        }),
      );
      alice.onHttpResponse(response);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);

        setState(() {
          isCheckingCoupon = false;
          isCouponActive = data['active'] ?? false;
          couponMessage = isCouponActive == true
              ? PaymentTranslations.t('couponSuccess', widget.locale)
              : (data['message'] ??
              PaymentTranslations.t('couponInvalid', widget.locale));

          if (isCouponActive == true) {
            couponData = data;
            appliedCouponCode = couponCode;
          }
        });
      } else {
        final data = json.decode(response.body);
        setState(() {
          isCheckingCoupon = false;
          isCouponActive = false;
          couponMessage = data['message'] ??
              PaymentTranslations.t('couponCheckError', widget.locale);
        });
      }
    } catch (e) {
      setState(() {
        isCheckingCoupon = false;
        couponMessage = PaymentTranslations.t('internetError', widget.locale);
        isCouponActive = false;
      });
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: const Color(0xFF6B8AFF),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}