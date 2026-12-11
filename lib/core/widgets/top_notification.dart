import 'package:flutter/material.dart';

class TopNotification {
  static OverlayEntry? _currentOverlay;

  static void show(
      BuildContext context, {
        required String message,
        String? title,
        Color backgroundColor = const Color(0xFF22C55E),
        Color textColor = Colors.white,
        IconData icon = Icons.check_rounded,
        Duration duration = const Duration(seconds: 3),
        VoidCallback? onTap,
      }) {
    // Remove existing overlay if any
    _currentOverlay?.remove();

    _currentOverlay = OverlayEntry(
      builder: (context) => TopNotificationWidget(
        message: message,
        title: title,
        backgroundColor: backgroundColor,
        textColor: textColor,
        icon: icon,
        duration: duration,
        onTap: onTap,
        onDismiss: () {
          _currentOverlay?.remove();
          _currentOverlay = null;
        },
      ),
    );

    Overlay.of(context).insert(_currentOverlay!);
  }

  static void showSuccess(
      BuildContext context, {
        required String message,
        String? title,
        Duration duration = const Duration(seconds: 3),
        VoidCallback? onTap,
      }) {
    show(
      context,
      message: message,
      title: title,
      backgroundColor: const Color(0xFF22C55E),
      icon: Icons.check_rounded,
      duration: duration,
      onTap: onTap,
    );
  }

  static void showError(
      BuildContext context, {
        required String message,
        String? title,
        Duration duration = const Duration(seconds: 4),
        VoidCallback? onTap,
      }) {
    show(
      context,
      message: message,
      title: title,
      backgroundColor: const Color(0xFFEF4444),
      icon: Icons.priority_high_rounded,
      duration: duration,
      onTap: onTap,
    );
  }

  static void showWarning(
      BuildContext context, {
        required String message,
        String? title,
        Duration duration = const Duration(seconds: 3),
        VoidCallback? onTap,
      }) {
    show(
      context,
      message: message,
      title: title,
      backgroundColor: const Color(0xFFFF5A1F),
      icon: Icons.warning_amber_rounded,
      duration: duration,
      onTap: onTap,
    );
  }

  static void showInfo(
      BuildContext context, {
        required String message,
        String? title,
        Duration duration = const Duration(seconds: 3),
        VoidCallback? onTap,
      }) {
    show(
      context,
      message: message,
      title: title,
      backgroundColor: const Color(0xFF3B82F6),
      icon: Icons.info_outline_rounded,
      duration: duration,
      onTap: onTap,
    );
  }
}

class TopNotificationWidget extends StatefulWidget {
  final String message;
  final String? title;

  /// Urg'u rangi (ikonka plitkasi, chiziq va progress uchun).
  final Color backgroundColor;
  final Color textColor;
  final IconData icon;
  final Duration duration;
  final VoidCallback? onTap;
  final VoidCallback onDismiss;

  const TopNotificationWidget({
    Key? key,
    required this.message,
    this.title,
    required this.backgroundColor,
    required this.textColor,
    required this.icon,
    required this.duration,
    this.onTap,
    required this.onDismiss,
  }) : super(key: key);

  @override
  State<TopNotificationWidget> createState() => _TopNotificationWidgetState();
}

class _TopNotificationWidgetState extends State<TopNotificationWidget>
    with TickerProviderStateMixin {
  static const Color _kCard = Color(0xFF0B0D14);

  late AnimationController _controller;
  late AnimationController _progress;
  late Animation<Offset> _slideAnimation;
  late Animation<double> _fadeAnimation;
  bool _dismissing = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 380),
      reverseDuration: const Duration(milliseconds: 220),
      vsync: this,
    );
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, -1.2),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    ));
    _fadeAnimation = CurvedAnimation(parent: _controller, curve: Curves.easeOut);

    _progress = AnimationController(duration: widget.duration, vsync: this)
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed) _dismiss();
      });

    _controller.forward();
    _progress.forward();
  }

  void _dismiss() {
    if (_dismissing || !mounted) return;
    _dismissing = true;
    _progress.stop();
    _controller.reverse().then((_) {
      if (mounted) widget.onDismiss();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _progress.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final accent = widget.backgroundColor;
    final hasTitle = widget.title != null && widget.title!.trim().isNotEmpty;

    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: SlideTransition(
        position: _slideAnimation,
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: Material(
            color: Colors.transparent,
            child: Padding(
              padding: EdgeInsets.only(
                top: MediaQuery.of(context).padding.top + 8,
                left: 14,
                right: 14,
              ),
              child: GestureDetector(
                onTap: () {
                  widget.onTap?.call();
                  if (widget.onTap != null) _dismiss();
                },
                onVerticalDragUpdate: (details) {
                  if (details.delta.dy < -4) _dismiss();
                },
                child: Container(
                  decoration: BoxDecoration(
                    color: _kCard,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: Colors.white.withOpacity(0.08)),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.28),
                        blurRadius: 24,
                        offset: const Offset(0, 10),
                      ),
                      BoxShadow(
                        color: accent.withOpacity(0.18),
                        blurRadius: 26,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(22),
                    child: Stack(
                      children: [
                        // Chap yuqoridan urg'u rangidagi yumshoq nur
                        Positioned(
                          left: -40,
                          top: -50,
                          child: IgnorePointer(
                            child: Container(
                              width: 150,
                              height: 150,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: RadialGradient(
                                  colors: [
                                    accent.withOpacity(0.28),
                                    accent.withOpacity(0),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(12, 12, 10, 15),
                          child: Row(
                            children: [
                              // Ikonka plitkasi
                              Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  color: accent.withOpacity(0.16),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: accent.withOpacity(0.35),
                                  ),
                                ),
                                alignment: Alignment.center,
                                child: Container(
                                  width: 26,
                                  height: 26,
                                  decoration: BoxDecoration(
                                    color: accent,
                                    shape: BoxShape.circle,
                                    boxShadow: [
                                      BoxShadow(
                                        color: accent.withOpacity(0.55),
                                        blurRadius: 10,
                                      ),
                                    ],
                                  ),
                                  child: Icon(
                                    widget.icon,
                                    color: Colors.white,
                                    size: 17,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),

                              // Matn
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    if (hasTitle) ...[
                                      Text(
                                        widget.title!,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: widget.textColor,
                                          fontSize: 15,
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: -0.2,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                    ],
                                    Text(
                                      widget.message,
                                      maxLines: 3,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: hasTitle
                                            ? widget.textColor.withOpacity(0.68)
                                            : widget.textColor,
                                        fontSize: hasTitle ? 13.5 : 15,
                                        height: 1.3,
                                        fontWeight: hasTitle
                                            ? FontWeight.w500
                                            : FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),

                              // Yopish tugmasi
                              GestureDetector(
                                onTap: _dismiss,
                                behavior: HitTestBehavior.opaque,
                                child: Container(
                                  width: 32,
                                  height: 32,
                                  decoration: BoxDecoration(
                                    color: Colors.white.withOpacity(0.08),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    Icons.close_rounded,
                                    color: widget.textColor.withOpacity(0.75),
                                    size: 17,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),

                        // Pastki progress chiziq (vaqt tugashini ko'rsatadi)
                        Positioned(
                          left: 0,
                          right: 0,
                          bottom: 0,
                          child: Container(
                            height: 3,
                            color: Colors.white.withOpacity(0.06),
                            alignment: Alignment.centerLeft,
                            child: AnimatedBuilder(
                              animation: _progress,
                              builder: (context, _) => FractionallySizedBox(
                                widthFactor: 1 - _progress.value,
                                child: Container(
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: [
                                        accent.withOpacity(0.6),
                                        accent,
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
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
      ),
    );
  }
}

// Usage example:
class NotificationHelper {
  static void showPasswordResetSuccess(BuildContext context) {
    TopNotification.showSuccess(
      context,
      title: 'Muvaffaqiyat',
      message: 'Parolingiz muvaffaqiyatli o\'zgartirildi',
      duration: const Duration(seconds: 4),
    );
  }

  static void showError(BuildContext context, String message, {String? title}) {
    TopNotification.showError(
      context,
      title: title ?? 'Xatolik',
      message: message,
    );
  }

  static void showRegistrationSuccess(BuildContext context) {
    TopNotification.showSuccess(
      context,
      title: 'Tabriklaymiz!',
      message: 'Ro\'yxatdan o\'tish muvaffaqiyatli yakunlandi',
      duration: const Duration(seconds: 3),
    );
  }

  static void showCodeSent(BuildContext context) {
    TopNotification.showInfo(
      context,
      title: 'SMS yuborildi',
      message: 'Tasdiqlash kodi telefon raqamingizga yuborildi',
    );
  }
}