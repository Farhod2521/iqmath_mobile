import 'dart:math' as math;

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../../constants/constants.dart';
import '../../injector_container.dart';
import '../local_source/local_source.dart';

/// Qor effektining yoqilgan/o'chirilganligi — mentor paneli "Boshqaruv" → "Effekt"
/// bo'limidan boshqariladi (`GET /payments/app-effects/` → `{"snow": bool}`).
///
/// Oxirgi holat telefonda saqlanadi: ilova ochilganda darhol shu holat ko'rsatiladi,
/// keyin serverdan yangilanadi. Ilova orqa fondan qaytganda ham qayta tekshiriladi.
class SnowEffect with WidgetsBindingObserver {
  SnowEffect._();

  static final SnowEffect _instance = SnowEffect._();
  static final ValueNotifier<bool> enabled = ValueNotifier<bool>(false);
  static bool _started = false;
  static DateTime? _lastFetch;

  static void init() {
    if (_started) return;
    _started = true;
    try {
      enabled.value = sl<LocalSource>().getSnowEffect();
    } catch (_) {}
    WidgetsBinding.instance.addObserver(_instance);
    refresh();
  }

  static Future<void> refresh() async {
    final now = DateTime.now();
    if (_lastFetch != null && now.difference(_lastFetch!) < const Duration(seconds: 30)) return;
    _lastFetch = now;
    try {
      // Token yuborilmaydi: endpoint ochiq, eskirgan token 401 qaytarmasligi uchun alohida Dio
      final res = await Dio(BaseOptions(
        connectTimeout: const Duration(seconds: 8),
        receiveTimeout: const Duration(seconds: 8),
      )).get('${Constants.baseUrl}/payments/app-effects/');
      final data = res.data;
      if (data is Map) {
        final value = data['snow'] == true;
        enabled.value = value;
        try {
          sl<LocalSource>().setSnowEffect(value);
        } catch (_) {}
      }
    } catch (_) {
      // Tarmoq xatosi — saqlangan holat qoladi
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) refresh();
  }
}

/// Butun ilova ustida yog'ib turadigan yengil qor effekti.
///
/// * Bosishlarni to'smaydi ([IgnorePointer]).
/// * Faqat [SnowEffect.enabled] true bo'lganda ko'rsatiladi (app.dart).
/// * Tizimda "animatsiyalarni o'chirish" yoqilgan bo'lsa — chizilmaydi.
/// * Har bir parcha atrofida yumshoq kulrang soya bor — oq sahifalarda ham ko'rinadi.
class SnowOverlay extends StatefulWidget {
  const SnowOverlay({super.key, this.flakeCount = 26});

  final int flakeCount;

  @override
  State<SnowOverlay> createState() => _SnowOverlayState();
}

class _SnowOverlayState extends State<SnowOverlay> with SingleTickerProviderStateMixin {
  final _rnd = math.Random();
  final _tick = ValueNotifier<int>(0);
  final List<_Flake> _flakes = [];
  late final Ticker _ticker;
  Duration _last = Duration.zero;
  Size _size = Size.zero;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick)..start();
  }

  void _seed(Size size) {
    _size = size;
    _flakes
      ..clear()
      ..addAll(List.generate(widget.flakeCount, (i) => _Flake.random(_rnd, size, scatter: true)));
  }

  void _onTick(Duration elapsed) {
    final dt = ((elapsed - _last).inMicroseconds / 1e6).clamp(0.0, 0.05);
    _last = elapsed;
    if (_size.isEmpty || _flakes.isEmpty) return;
    final t = elapsed.inMicroseconds / 1e6;
    for (final f in _flakes) {
      f.y += f.speed * dt;
      f.x += math.sin(t * f.swayFreq + f.phase) * f.sway * dt;
      f.angle += f.spin * dt;
      if (f.y - f.size > _size.height) {
        f.reset(_rnd, _size);
      }
      if (f.x < -20) f.x = _size.width + 10;
      if (f.x > _size.width + 20) f.x = -10;
    }
    _tick.value++;
  }

  @override
  void dispose() {
    _ticker.dispose();
    _tick.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.maybeOf(context)?.disableAnimations ?? false) {
      return const SizedBox.shrink();
    }
    return IgnorePointer(
      child: RepaintBoundary(
        child: LayoutBuilder(builder: (context, c) {
          final size = Size(c.maxWidth, c.maxHeight);
          if (_flakes.isEmpty || (size.width - _size.width).abs() > 1) {
            _seed(size);
          } else {
            _size = size;
          }
          return CustomPaint(
            size: size,
            painter: _SnowPainter(_flakes, repaint: _tick),
          );
        }),
      ),
    );
  }
}

class _Flake {
  _Flake();

  late double x, y, size, speed, sway, swayFreq, phase, angle, spin, opacity;
  late bool crystal;

  factory _Flake.random(math.Random r, Size s, {bool scatter = false}) {
    final f = _Flake()..reset(r, s);
    if (scatter) f.y = r.nextDouble() * s.height;
    return f;
  }

  void reset(math.Random r, Size s) {
    // Taxminan har uchinchisi — kristall (❄), qolgani — mayda nuqta
    crystal = r.nextDouble() < 0.34;
    size = crystal ? 4.5 + r.nextDouble() * 3.5 : 1.2 + r.nextDouble() * 1.6;
    x = r.nextDouble() * s.width;
    y = -size - r.nextDouble() * 40;
    speed = crystal ? 26 + r.nextDouble() * 26 : 34 + r.nextDouble() * 40;
    sway = 8 + r.nextDouble() * 18;
    swayFreq = 0.6 + r.nextDouble() * 1.0;
    phase = r.nextDouble() * math.pi * 2;
    angle = r.nextDouble() * math.pi;
    spin = (r.nextDouble() - 0.5) * 0.9;
    opacity = crystal ? 0.75 + r.nextDouble() * 0.25 : 0.55 + r.nextDouble() * 0.4;
  }
}

class _SnowPainter extends CustomPainter {
  _SnowPainter(this.flakes, {required Listenable repaint}) : super(repaint: repaint);

  final List<_Flake> flakes;

  static final Paint _halo = Paint()
    ..color = const Color(0xFF5C6B82).withOpacity(0.22)
    ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.6);
  static final Paint _dot = Paint();
  static final Paint _haloStroke = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..color = const Color(0xFF5C6B82).withOpacity(0.28)
    ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.2);
  static final Paint _stroke = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round;

  @override
  void paint(Canvas canvas, Size size) {
    for (final f in flakes) {
      final c = Offset(f.x, f.y);
      if (!f.crystal) {
        canvas.drawCircle(c, f.size + 0.8, _halo);
        _dot.color = Colors.white.withOpacity(f.opacity);
        canvas.drawCircle(c, f.size, _dot);
        continue;
      }
      canvas.save();
      canvas.translate(c.dx, c.dy);
      canvas.rotate(f.angle);
      final w = (f.size * 0.16).clamp(1.0, 1.5);
      _haloStroke.strokeWidth = w + 1.4;
      _crystal(canvas, f.size, _haloStroke);
      _stroke
        ..strokeWidth = w
        ..color = Colors.white.withOpacity(f.opacity);
      _crystal(canvas, f.size, _stroke);
      canvas.restore();
    }
  }

  /// 6 nurli qor kristali, har nurda ikkita kichik shoxcha
  void _crystal(Canvas canvas, double r, Paint p) {
    final b = r * 0.36; // shoxcha uzunligi
    for (var i = 0; i < 6; i++) {
      final a = i * math.pi / 3;
      final dir = Offset(math.cos(a), math.sin(a));
      final tip = dir * r;
      canvas.drawLine(Offset.zero, tip, p);
      final mid = dir * (r * 0.55);
      for (final s in const [-1.0, 1.0]) {
        final ba = a + s * math.pi / 4;
        canvas.drawLine(mid, mid + Offset(math.cos(ba), math.sin(ba)) * b, p);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _SnowPainter oldDelegate) => false;
}
