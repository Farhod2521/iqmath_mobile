import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_palette.dart';
import '../../core/widgets/dash_ui.dart';
import 'confetti_overlay.dart';
import 'rewards_api.dart';
import 'rewards_texts.dart';

const _accent = AppPalette.accent;
const _muted = AppPalette.muted;

/// Kundalik kirish mukofoti: ilova ochilganda bugungi +1 gol avtomatik olinadi ("olish" tugmasi yo'q).
/// Gol qo'shilgan bo'lsa — oyna ochiladi va konfetti sochiladi. Bugun allaqachon olingan bo'lsa — hech narsa.
/// Ilova sessiyasida bir marta tekshiriladi; backend takroriy so'rovda gol qo'shmaydi.
class DailyReward {
  DailyReward._();

  static bool _checked = false;

  static Future<void> claimAndShow(BuildContext context, String locale) async {
    if (_checked || !TariffService.isStudent) return;
    _checked = true;
    try {
      final data = await RewardsApi.claimDaily();
      final awarded = asInt(data['awarded']);
      if (awarded <= 0 || !context.mounted) return;
      HapticFeedback.mediumImpact();
      await showGeneralDialog(
        context: context,
        barrierDismissible: true,
        barrierLabel: 'daily-reward',
        barrierColor: AppPalette.midnight.withOpacity(0.6),
        transitionDuration: const Duration(milliseconds: 320),
        pageBuilder: (_, __, ___) => _DailyRewardView(data: data, awarded: awarded, locale: locale),
        transitionBuilder: (_, anim, __, child) {
          final curved = CurvedAnimation(parent: anim, curve: Curves.easeOutBack);
          return FadeTransition(
            opacity: anim,
            child: ScaleTransition(scale: Tween(begin: 0.92, end: 1.0).animate(curved), child: child),
          );
        },
      );
    } catch (_) {
      // Tarmoq xatosi — keyingi ochilishda yana urinib ko'riladi
      _checked = false;
    }
  }

  /// Chiqib, boshqa hisob bilan kirganda qayta tekshirilishi uchun
  static void reset() => _checked = false;
}

class _DailyRewardView extends StatelessWidget {
  const _DailyRewardView({required this.data, required this.awarded, required this.locale});

  final Map<String, dynamic> data;
  final int awarded;
  final String locale;

  @override
  Widget build(BuildContext context) {
    final days = asMapList(data['days']);
    final todayDay = asInt(data['today_day']);
    return Stack(
      children: [
        Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Material(
              color: Colors.transparent,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: Container(
                  decoration: BoxDecoration(
                    color: AppPalette.surface,
                    borderRadius: BorderRadius.circular(30),
                    border: AppPalette.isDark ? Border.all(color: Colors.white.withOpacity(0.08)) : null,
                    boxShadow: [
                      BoxShadow(color: Colors.black.withOpacity(0.35), blurRadius: 40, offset: const Offset(0, 18)),
                    ],
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _hero(context),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _DaysRow(days: days, todayDay: todayDay, locale: locale),
                              const SizedBox(height: 16),
                              _stats(),
                              const SizedBox(height: 16),
                              _continueButton(context),
                              const SizedBox(height: 12),
                              Text(
                                rt(locale, 'tomorrow'),
                                textAlign: TextAlign.center,
                                style: const TextStyle(fontSize: 13, color: _muted, fontWeight: FontWeight.w500),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        // Konfetti oyna ustida — bosishni to'smaydi
        const Positioned.fill(child: ConfettiOverlay()),
      ],
    );
  }

  /// Qora yuqori qism: nishon, yopish, rasm va tabrik matni
  Widget _hero(BuildContext context) {
    return Container(
      color: AppPalette.midnight,
      child: Stack(
        children: [
          Positioned(
            right: -70,
            top: -60,
            child: IgnorePointer(
              child: Container(
                width: 260,
                height: 260,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [_accent.withOpacity(0.42), _accent.withOpacity(0)],
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            left: -60,
            bottom: -80,
            child: IgnorePointer(
              child: Container(
                width: 200,
                height: 200,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [_accent.withOpacity(0.16), _accent.withOpacity(0)],
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 14, 22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(child: Align(alignment: Alignment.centerLeft, child: _badge())),
                    const SizedBox(width: 8),
                    _closeButton(context),
                  ],
                ),
                const SizedBox(height: 6),
                Center(
                  child: Image.asset(
                    'assets/images/daily_reward_calendar_orange.webp',
                    height: 128,
                    fit: BoxFit.contain,
                    errorBuilder: (_, __, ___) => const SizedBox(height: 8),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  rt(locale, 'congrats'),
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                    height: 1.1,
                    letterSpacing: -0.4,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  rtf(locale, 'todayGot', awarded),
                  style: const TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                    color: _accent,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 8),
                Padding(
                  padding: const EdgeInsets.only(right: 4),
                  child: Text(
                    rt(locale, 'rewardSub'),
                    style: TextStyle(fontSize: 13.5, color: Colors.white.withOpacity(0.62), height: 1.4),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _badge() {
    return Container(
      padding: const EdgeInsets.fromLTRB(6, 6, 12, 6),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.08),
        borderRadius: BorderRadius.circular(100),
        border: Border.all(color: Colors.white.withOpacity(0.08)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 24,
            height: 24,
            decoration: const BoxDecoration(color: _accent, shape: BoxShape.circle),
            child: const Icon(Icons.event_available_rounded, size: 14, color: Colors.white),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              rt(locale, 'badge'),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  Widget _closeButton(BuildContext context) {
    return GestureDetector(
      onTap: () => Navigator.of(context).pop(),
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(color: Colors.white.withOpacity(0.08), shape: BoxShape.circle),
        child: Icon(Icons.close_rounded, size: 20, color: Colors.white.withOpacity(0.85)),
      ),
    );
  }

  Widget _continueButton(BuildContext context) {
    return Material(
      color: _accent,
      shape: const StadiumBorder(),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: () => Navigator.of(context).pop(),
        child: SizedBox(
          height: 58,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 7, 0),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    rt(locale, 'continue'),
                    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: Colors.white),
                  ),
                ),
                Container(
                  width: 44,
                  height: 44,
                  decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                  child: const Icon(Icons.arrow_forward_rounded, size: 22, color: _accent),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _stats() {
    Widget cell(IconData icon, String label, String value) => Expanded(
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppPalette.iconBg,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppPalette.midnight,
                    borderRadius: BorderRadius.circular(13),
                    border: AppPalette.isDark ? Border.all(color: Colors.white.withOpacity(0.08)) : null,
                  ),
                  child: Icon(icon, color: _accent, size: 21),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 11.5, color: _muted, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 1),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(value,
                            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppPalette.text)),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
    return Row(
      children: [
        cell(Icons.local_fire_department_rounded, rt(locale, 'streak'),
            rtf(locale, 'streakValue', asInt(data['streak']))),
        const SizedBox(width: 10),
        cell(Icons.sports_soccer_rounded, rt(locale, 'week'), rtf(locale, 'weekValue', asInt(data['week_total']))),
      ],
    );
  }
}

/// 7 kun: kichik kartalar va ostida progress chizig'i (telefon eniga sig'adi)
class _DaysRow extends StatelessWidget {
  const _DaysRow({required this.days, required this.todayDay, required this.locale});

  final List<Map<String, dynamic>> days;
  final int todayDay;
  final String locale;

  @override
  Widget build(BuildContext context) {
    if (days.isEmpty) return const SizedBox.shrink();
    final claimedUntil = days.lastIndexWhere((d) => d['state'] == 'claimed');
    return Column(
      children: [
        Row(
          children: [
            for (var i = 0; i < days.length; i++) ...[
              if (i > 0) const SizedBox(width: 5),
              Expanded(child: _dayCard(days[i], i == days.length - 1)),
            ],
          ],
        ),
        const SizedBox(height: 10),
        LayoutBuilder(builder: (context, c) {
          final step = c.maxWidth / days.length;
          return SizedBox(
            height: 20,
            child: Stack(
              alignment: Alignment.centerLeft,
              children: [
                Positioned(
                  left: step / 2,
                  right: step / 2,
                  child: Container(
                    height: 3,
                    decoration: BoxDecoration(color: AppPalette.track, borderRadius: BorderRadius.circular(2)),
                  ),
                ),
                if (claimedUntil > 0)
                  Positioned(
                    left: step / 2,
                    width: step * claimedUntil,
                    child: Container(
                      height: 3,
                      decoration: BoxDecoration(color: _accent, borderRadius: BorderRadius.circular(2)),
                    ),
                  ),
                for (var i = 0; i < days.length; i++)
                  Positioned(
                    left: step * i + step / 2 - 9,
                    child: _dot(days[i]),
                  ),
              ],
            ),
          );
        }),
      ],
    );
  }

  Widget _dot(Map<String, dynamic> day) {
    final claimed = day['state'] == 'claimed';
    return Container(
      width: 18,
      height: 18,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: claimed ? _accent : AppPalette.surface,
        border: claimed ? null : Border.all(color: AppPalette.track, width: 2),
        boxShadow: claimed ? [BoxShadow(color: _accent.withOpacity(0.45), blurRadius: 6)] : null,
      ),
      child: claimed ? const Icon(Icons.check_rounded, size: 12, color: Colors.white) : null,
    );
  }

  Widget _dayCard(Map<String, dynamic> day, bool isLast) {
    final n = asInt(day['day']);
    final claimed = day['state'] == 'claimed';
    final isToday = n == todayDay;

    final Color bg = claimed
        ? AppPalette.midnight
        : isLast
            ? (AppPalette.isDark ? const Color(0xFF2A1C16) : const Color(0xFFFFEEE6))
            : AppPalette.iconBg;
    final Color? border = isToday
        ? _accent
        : (claimed && AppPalette.isDark)
            ? Colors.white.withOpacity(0.08)
            : isLast
                ? _accent.withOpacity(0.3)
                : null;
    final Color dayColor = claimed ? Colors.white : AppPalette.text;
    final Color golColor = claimed || isLast ? _accent : _muted;

    final Widget icon = claimed
        ? Container(
            width: 22,
            height: 22,
            decoration: const BoxDecoration(color: _accent, shape: BoxShape.circle),
            child: const Icon(Icons.check_rounded, size: 15, color: Colors.white),
          )
        : isLast
            ? const Icon(Icons.card_giftcard_rounded, size: 22, color: _accent)
            : Icon(Icons.lock_rounded, size: 18, color: _muted.withOpacity(0.8));

    return AnimatedScale(
      scale: isToday ? 1.06 : 1,
      duration: const Duration(milliseconds: 300),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 9),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(14),
          border: border == null ? null : Border.all(color: border, width: isToday ? 2 : 1),
          boxShadow: isToday ? [BoxShadow(color: _accent.withOpacity(0.3), blurRadius: 12, offset: const Offset(0, 4))] : null,
        ),
        child: Column(
          children: [
            SizedBox(height: 24, child: Center(child: icon)),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(rtf(locale, 'day', n),
                  style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: dayColor)),
            ),
            const SizedBox(height: 2),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                rtf(locale, 'plusGol', asInt(day['gol'])),
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: golColor),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
