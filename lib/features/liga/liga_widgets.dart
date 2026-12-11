import 'package:flutter/material.dart';

/// Liga ranglari — saytdagi (#1F7AEC, #191C1D, #64748B ...) bilan bir xil
class LigaColors {
  // Ilovaning qora + to'q sariq palitrasi (AppPalette bilan bir xil)
  static const primary = Color(0xFFFF5A1F);
  static const primarySoft = Color(0xFFFFEEE6);
  static const ink = Color(0xFF0B0D14);
  static const muted = Color(0xFF8A8F98);
  static const text = Color(0xFF4A4F58);
  static const border = Color(0xFFEDEDF0);
  static const rowBorder = Color(0xFFEDEDF0);
  static const soft = Color(0xFFF5F5F7);
  static const chip = Color(0xFFF1F1F4);
  static const bg = Color(0xFFF5F5F7);
  static const green = Color(0xFF15803D);
  static const greenSoft = Color(0xFFE7F8EF);
  static const red = Color(0xFFDC2626);
  static const redSoft = Color(0xFFFEECEC);
  static const amber = Color(0xFFF59E0B);
  static const teal = Color(0xFF13A97F);
}

/// Oq, yumaloq, yengil ko'k soyali karta (saytdagi CARD)
class LigaCard extends StatelessWidget {
  const LigaCard({super.key, required this.child, this.padding = const EdgeInsets.all(16)});

  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: LigaColors.border),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 18, offset: const Offset(0, 6)),
        ],
      ),
      child: child,
    );
  }
}

/// Karta sarlavhasi: ko'k kvadrat ikonka + sarlavha + izoh (+ o'ngda tugma)
class LigaCardHead extends StatelessWidget {
  const LigaCardHead({super.key, required this.icon, required this.title, this.text, this.trailing});

  final IconData icon;
  final String title;
  final String? text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        LigaIconBox(icon: icon),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: LigaColors.ink)),
              if (text != null)
                Text(text!, style: const TextStyle(fontSize: 13, color: LigaColors.muted, height: 1.3)),
            ],
          ),
        ),
        if (trailing != null) trailing!,
      ],
    );
  }
}

class LigaIconBox extends StatelessWidget {
  const LigaIconBox({super.key, required this.icon, this.size = 44, this.color = LigaColors.primary, this.bg = LigaColors.ink});

  final IconData icon;
  final double size;
  final Color color;
  final Color bg;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(size * 0.32)),
      child: Icon(icon, color: color, size: size * 0.5),
    );
  }
}

/// O'rin medali: 1 — oltin, 2 — kumush, 3 — bronza, qolganlari kulrang
class LigaMedal extends StatelessWidget {
  const LigaMedal({super.key, required this.place, this.size = 34});

  final int place;
  final double size;

  static const _gradients = [
    [Color(0xFFFDE68A), Color(0xFFF59E0B)],
    [Color(0xFFE2E8F0), Color(0xFF94A3B8)],
    [Color(0xFFFDBA74), Color(0xFFC2410C)],
  ];

  @override
  Widget build(BuildContext context) {
    final medal = place >= 1 && place <= 3;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: medal ? null : LigaColors.chip,
        gradient: medal
            ? LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: _gradients[place - 1])
            : null,
      ),
      child: Text(
        '$place',
        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: medal ? Colors.white : LigaColors.muted),
      ),
    );
  }
}

/// Sahifa boshi: qora karta — orqaga tugmasi, sarlavha, izoh va o'ngda
/// to'q sariq kubok bezagi (ilovaning yangi qora + to'q sariq uslubi)
class LigaHero extends StatelessWidget {
  const LigaHero({super.key, required this.title, required this.subtitle, this.onBack});

  final String title;
  final String subtitle;
  final VoidCallback? onBack;

  static Widget _tile(Widget child, {required double size, required double angle, bool accent = false}) {
    return Transform.rotate(
      angle: angle,
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: accent ? LigaColors.primary : Colors.white.withOpacity(0.04),
          borderRadius: BorderRadius.circular(size * 0.28),
          border: accent ? null : Border.all(color: Colors.white.withOpacity(0.14), width: 1.2),
          boxShadow: accent
              ? [BoxShadow(color: LigaColors.primary.withOpacity(0.45), blurRadius: 22, offset: const Offset(0, 8))]
              : null,
        ),
        child: child,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 140,
      decoration: BoxDecoration(
        color: LigaColors.ink,
        borderRadius: BorderRadius.circular(26),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          // To'q sariq nur
          Positioned(
            right: -50,
            top: -50,
            child: Container(
              width: 220,
              height: 220,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(colors: [
                  LigaColors.primary.withOpacity(0.32),
                  LigaColors.primary.withOpacity(0.0),
                ]),
              ),
            ),
          ),
          // Kubok va belgilar
          Positioned(
            right: 0,
            top: 0,
            bottom: 0,
            width: 130,
            child: IgnorePointer(
              child: Stack(
                children: [
                  Positioned(
                    right: 26,
                    top: 34,
                    child: _tile(const Icon(Icons.emoji_events_rounded, color: Colors.white, size: 38),
                        size: 66, angle: 0.12, accent: true),
                  ),
                  Positioned(
                    right: 92,
                    top: 14,
                    child: _tile(Icon(Icons.star_rounded, color: Colors.white.withOpacity(0.5), size: 18),
                        size: 34, angle: -0.2),
                  ),
                  Positioned(
                    right: 6,
                    bottom: 8,
                    child: _tile(Icon(Icons.workspace_premium_rounded, color: Colors.white.withOpacity(0.5), size: 18),
                        size: 36, angle: 0.22),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 128, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (onBack != null)
                  Material(
                    color: Colors.white.withOpacity(0.08),
                    shape: CircleBorder(side: BorderSide(color: Colors.white.withOpacity(0.08))),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: onBack,
                      child: const SizedBox(
                        width: 40,
                        height: 40,
                        child: Icon(Icons.arrow_back_rounded, size: 21, color: Colors.white),
                      ),
                    ),
                  )
                else
                  const LigaIconBox(icon: Icons.emoji_events_outlined, size: 40, bg: Color(0x14FFFFFF)),
                const Spacer(),
                Text(title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 23, fontWeight: FontWeight.w900, color: Colors.white, height: 1.15, letterSpacing: -0.3)),
                if (subtitle.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.white.withOpacity(0.55))),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Asosiy ko'k tugma
class LigaButton extends StatelessWidget {
  const LigaButton({
    super.key,
    required this.label,
    required this.onTap,
    this.icon = Icons.arrow_forward_rounded,
    this.color = LigaColors.primary,
    this.textColor = Colors.white,
    this.busy = false,
    this.expand = false,
  });

  final String label;
  final VoidCallback? onTap;
  final IconData? icon;
  final Color color;
  final Color textColor;
  final bool busy;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final child = ElevatedButton(
      onPressed: busy ? null : onTap,
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        foregroundColor: textColor,
        disabledBackgroundColor: color.withOpacity(0.6),
        elevation: 0,
        minimumSize: const Size(0, 46),
        padding: const EdgeInsets.symmetric(horizontal: 18),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      child: busy
          ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white))
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(label, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800)),
                if (icon != null) ...[const SizedBox(width: 6), Icon(icon, size: 18)],
              ],
            ),
    );
    return expand ? SizedBox(width: double.infinity, child: child) : child;
  }
}

/// Saytdagi LigaDialog: ikonka, sarlavha, matn va tugmalar. true — tasdiqlandi.
Future<bool> showLigaDialog(
  BuildContext context, {
  required IconData icon,
  required String title,
  String? text,
  Widget? body,
  required String confirmLabel,
  String? cancelLabel,
  bool danger = false,
}) async {
  final color = danger ? LigaColors.red : LigaColors.primary;
  final result = await showDialog<bool>(
    context: context,
    builder: (context) => Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 20),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            LigaIconBox(icon: icon, size: 52, color: color, bg: danger ? LigaColors.redSoft : LigaColors.primarySoft),
            const SizedBox(height: 14),
            Text(title, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: LigaColors.ink)),
            if (text != null) ...[
              const SizedBox(height: 8),
              Text(text, style: const TextStyle(fontSize: 14, color: LigaColors.text, height: 1.45)),
            ],
            if (body != null) ...[const SizedBox(height: 12), body],
            const SizedBox(height: 18),
            Row(
              children: [
                if (cancelLabel != null) ...[
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(false),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 46),
                        side: const BorderSide(color: LigaColors.border),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      child: Text(cancelLabel,
                          style: const TextStyle(fontWeight: FontWeight.w700, color: LigaColors.ink)),
                    ),
                  ),
                  const SizedBox(width: 10),
                ],
                Expanded(
                  child: LigaButton(
                    label: confirmLabel,
                    icon: null,
                    color: color,
                    expand: true,
                    onTap: () => Navigator.of(context).pop(true),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
  return result == true;
}

