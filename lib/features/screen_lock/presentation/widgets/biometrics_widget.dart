import 'package:my_flutter_template/core/theme/app_palette.dart';
import 'package:my_flutter_template/generated/l10n.dart';
import 'package:flutter/cupertino.dart';

class BiometricsWidget extends StatelessWidget {
  final Function(bool) onChanged;
  final bool value;

  const BiometricsWidget({super.key, required this.onChanged, required this.value});

  @override
  Widget build(BuildContext context) {
    final localization = AppLocalization.of(context);
    return Container(
      height: 54,
      width: 270,
      padding: const EdgeInsets.only(left: 18, right: 8),
      decoration: BoxDecoration(
        color: AppPalette.iconBg,
        borderRadius: BorderRadius.circular(27),
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.center,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              localization.turn_on_biometric,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: AppPalette.text,
              ),
            ),
            const SizedBox(width: 12),
            CupertinoSwitch(
              value: value,
              activeColor: AppPalette.accent,
              onChanged: onChanged,
            ),
          ],
        ),
      ),
    );
  }
}
