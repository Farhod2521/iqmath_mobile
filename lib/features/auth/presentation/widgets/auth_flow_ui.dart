import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Parolni tiklash / SMS kod / yangi parol sahifalari uchun umumiy dizayn
/// (login sahifasi bilan bir xil: qora yuqori qism + oq forma + to'q sariq tugma).
/// Forma har doim oq — qorong'i rejimda ham.

const Color kAuthAccent = Color(0xFFFF5A1F);
const Color kAuthInk = Color(0xFF0B0D14);
const Color kAuthMuted = Color(0xFF8A8F98);
const Color kAuthFill = Color(0xFFF1F1F4);
const Color kAuthTrack = Color(0xFFE8E8EC);
const Color kAuthError = Color(0xFFDC3545);
const Color kAuthGreen = Color(0xFF16A34A);

class AuthFlowScaffold extends StatelessWidget {
  const AuthFlowScaffold({
    super.key,
    required this.title,
    required this.icon,
    required this.children,
    this.subtitle,
    this.subtitleWidget,
    this.step,
    this.totalSteps = 3,
    this.onBack,
  });

  final String title;
  final String? subtitle;

  /// [subtitle] o'rniga (masalan, telefon raqami ajratilgan matn)
  final Widget? subtitleWidget;
  final IconData icon;

  /// 1..[totalSteps]; null bo'lsa — qadam ko'rsatkichi chiqmaydi
  final int? step;
  final int totalSteps;
  final VoidCallback? onBack;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQueryData.fromView(View.of(context)).padding.top;
    final bottomInset = MediaQuery.of(context).padding.bottom;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(statusBarColor: Colors.transparent),
      child: Scaffold(
        backgroundColor: Colors.white,
        body: SingleChildScrollView(
          physics: const ClampingScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _hero(context, topInset),
              Transform.translate(
                offset: const Offset(0, -28),
                child: Container(
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
                  ),
                  padding: EdgeInsets.fromLTRB(22, 28, 22, 8 + bottomInset),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: children,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _hero(BuildContext context, double topInset) {
    return Container(
      color: kAuthInk,
      child: Stack(
        children: [
          Positioned(
            right: -90,
            top: -70,
            child: IgnorePointer(
              child: Container(
                width: 300,
                height: 300,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [kAuthAccent.withOpacity(0.40), kAuthAccent.withOpacity(0)],
                  ),
                ),
              ),
            ),
          ),
          // Fonda katta xira ikonka
          Positioned(
            right: -18,
            bottom: 26,
            child: IgnorePointer(
              child: Icon(icon, size: 150, color: Colors.white.withOpacity(0.04)),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(20, topInset + 10, 20, 28 + 34),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    _backButton(context),
                    const Spacer(),
                    if (step != null) _steps(),
                  ],
                ),
                const SizedBox(height: 26),
                Container(
                  width: 62,
                  height: 62,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFFFF7A45), kAuthAccent],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: kAuthAccent.withOpacity(0.45),
                        blurRadius: 22,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Icon(icon, color: Colors.white, size: 30),
                ),
                const SizedBox(height: 20),
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 30,
                    fontWeight: FontWeight.w900,
                    height: 1.1,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 10),
                if (subtitleWidget != null)
                  subtitleWidget!
                else if (subtitle != null)
                  Text(
                    subtitle!,
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.62),
                      fontSize: 15,
                      height: 1.45,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _backButton(BuildContext context) {
    return GestureDetector(
      onTap: onBack ?? () => Navigator.of(context).maybePop(),
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.08),
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white.withOpacity(0.06)),
        ),
        child: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 18),
      ),
    );
  }

  Widget _steps() {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.08),
        borderRadius: BorderRadius.circular(100),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 1; i <= totalSteps; i++) ...[
            if (i > 1) const SizedBox(width: 5),
            AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              width: i == step ? 22 : 8,
              height: 8,
              decoration: BoxDecoration(
                color: i <= step! ? kAuthAccent : Colors.white.withOpacity(0.22),
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ],
          const SizedBox(width: 10),
          Text(
            '$step/$totalSteps',
            style: const TextStyle(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.w800),
          ),
        ],
      ),
    );
  }
}

/// Maydon nomi (forma ichida)
class AuthFieldLabel extends StatelessWidget {
  const AuthFieldLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 2, bottom: 10),
      child: Text(
        text,
        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: kAuthInk),
      ),
    );
  }
}

/// Chapda qora plitka + to'q sariq ikonka bo'lgan kiritish maydoni
class AuthFlowInput extends StatelessWidget {
  const AuthFlowInput({
    super.key,
    required this.controller,
    required this.icon,
    this.focusNode,
    this.hint,
    this.prefixText,
    this.error,
    this.keyboardType,
    this.inputFormatters,
    this.obscureText = false,
    this.suffix,
    this.enabled = true,
    this.onChanged,
  });

  final TextEditingController controller;
  final FocusNode? focusNode;
  final IconData icon;
  final String? hint;
  final String? prefixText;
  final String? error;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final bool obscureText;
  final Widget? suffix;
  final bool enabled;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    final hasError = error != null;
    OutlineInputBorder border(Color color, double width) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: width == 0 ? BorderSide.none : BorderSide(color: color, width: width),
        );
    const textStyle = TextStyle(fontSize: 16.5, fontWeight: FontWeight.w600, color: kAuthInk);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: controller,
          focusNode: focusNode,
          keyboardType: keyboardType,
          inputFormatters: inputFormatters,
          obscureText: obscureText,
          enabled: enabled,
          onChanged: onChanged,
          cursorColor: kAuthAccent,
          style: textStyle,
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500, color: Color(0xFFA3A7AF)),
            prefixText: prefixText,
            prefixStyle: textStyle,
            filled: true,
            fillColor: hasError ? const Color(0xFFFFF1F1) : kAuthFill,
            prefixIcon: Padding(
              padding: const EdgeInsets.fromLTRB(7, 7, 12, 7),
              child: Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: kAuthInk,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: kAuthAccent, size: 21),
              ),
            ),
            prefixIconConstraints: const BoxConstraints(minWidth: 65, minHeight: 60),
            suffixIcon: suffix,
            contentPadding: const EdgeInsets.symmetric(horizontal: 6, vertical: 20),
            border: border(Colors.transparent, 0),
            disabledBorder: border(Colors.transparent, 0),
            enabledBorder: hasError ? border(kAuthError, 1.2) : border(Colors.transparent, 0),
            focusedBorder: border(hasError ? kAuthError : kAuthAccent, 1.6),
          ),
        ),
        if (hasError) ...[
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(Icons.error_outline_rounded, size: 15, color: kAuthError),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  error!,
                  style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: kAuthError),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

/// To'q sariq "pill" tugma, o'ngda oq doira ichida strelka
class AuthPrimaryButton extends StatelessWidget {
  const AuthPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.enabled = true,
    this.loading = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool enabled;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final active = enabled && !loading && onPressed != null;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      height: 62,
      decoration: BoxDecoration(
        color: enabled || loading ? kAuthAccent : kAuthTrack,
        borderRadius: BorderRadius.circular(100),
        boxShadow: enabled || loading
            ? [BoxShadow(color: kAuthAccent.withOpacity(0.35), blurRadius: 22, offset: const Offset(0, 10))]
            : null,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: active ? onPressed : null,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(26, 0, 8, 0),
            child: Row(
              children: [
                Expanded(
                  child: loading
                      ? const Align(
                          alignment: Alignment.centerLeft,
                          child: SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.4),
                          ),
                        )
                      : Text(
                          label,
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: enabled ? Colors.white : const Color(0xFFA3A7AF),
                          ),
                        ),
                ),
                Container(
                  width: 46,
                  height: 46,
                  decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                  child: Icon(
                    Icons.arrow_forward_rounded,
                    size: 22,
                    color: enabled || loading ? kAuthAccent : const Color(0xFFA3A7AF),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// "Tizimga kirishga qaytish" kabi pastki havola
class AuthBackLink extends StatelessWidget {
  const AuthBackLink({super.key, required this.label, required this.onTap});

  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: TextButton.icon(
        onPressed: onTap,
        style: TextButton.styleFrom(
          foregroundColor: kAuthInk,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          shape: const StadiumBorder(),
        ),
        icon: const Icon(Icons.arrow_back_rounded, size: 18, color: kAuthAccent),
        label: Text(
          label,
          style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: kAuthInk),
        ),
      ),
    );
  }
}

/// Kulrang ma'lumot qutisi (ikonka + matn)
class AuthInfoNote extends StatelessWidget {
  const AuthInfoNote({super.key, required this.icon, required this.text, this.color = kAuthMuted});

  final IconData icon;
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 11, 14, 11),
      decoration: BoxDecoration(
        color: const Color(0xFFF7F7F9),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFEDEDF0)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: color, height: 1.3),
            ),
          ),
        ],
      ),
    );
  }
}
