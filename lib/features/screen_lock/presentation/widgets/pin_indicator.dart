import 'package:flutter/material.dart';
import 'package:flutter_shake_animated/flutter_shake_animated.dart';
import 'package:my_flutter_template/core/theme/app_palette.dart';

const Color _kError = Color(0xFFDC3545);

/// 4 ta katak: to'ldirilgani ichida nuqta, navbatdagisi qora (qorong'i
/// rejimda oq) ramkada, to'ldirilganlari to'q sariq ramkada.
class PinIndicator extends StatelessWidget {
  final List<int> pin;
  final bool isCorrectPin;

  const PinIndicator({
    Key? key,
    required this.pin,
    required this.isCorrectPin,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return ShakeWidget(
      shakeConstant: ShakeHorizontalConstant1(),
      duration: const Duration(milliseconds: 300),
      autoPlay: !isCorrectPin,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: List.generate(4, (i) {
          final filled = i < pin.length;
          final active = i == pin.length;
          final borderColor = !isCorrectPin
              ? _kError
              : active
                  ? AppPalette.text
                  : filled
                      ? AppPalette.accent.withValues(alpha: 0.6)
                      : AppPalette.hairline;

          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 7),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOut,
              height: 54,
              width: 46,
              decoration: BoxDecoration(
                color: !isCorrectPin
                    ? _kError.withValues(alpha: 0.08)
                    : active
                        ? AppPalette.surface
                        : AppPalette.iconBg,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: borderColor, width: active ? 2 : 1.5),
                boxShadow: active && isCorrectPin && !AppPalette.isDark
                    ? [
                        BoxShadow(
                          color: AppPalette.ink.withValues(alpha: 0.10),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ]
                    : null,
              ),
              child: Center(
                child: AnimatedScale(
                  scale: filled ? 1 : 0,
                  duration: const Duration(milliseconds: 160),
                  curve: Curves.easeOutBack,
                  child: Container(
                    height: 10,
                    width: 10,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isCorrectPin ? AppPalette.text : _kError,
                    ),
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}
