import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:http/http.dart' as http;
import 'package:my_flutter_template/constants/constants.dart';
import 'package:my_flutter_template/core/app_bloc/app_bloc.dart';
import 'package:my_flutter_template/core/local_source/local_source.dart';
import 'package:my_flutter_template/core/theme/app_palette.dart';
import 'package:my_flutter_template/injector_container.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

/// Versiya tekshiruvi va "Yangi versiya" oynasini yoqish/o'chirish.
///
/// Ishlash tartibi:
///  1. Yangi versiya Play Market / App Store'ga chiqadi.
///  2. Mentor "Boshqaruv" → "Mobil ilova versiyasi" bo'limida shu platforma
///     uchun versiya raqamini (pubspec.yaml'dagi `version`ning `+` dan oldingi
///     qismi, masalan `1.2.0`) yozadi va kerak bo'lsa "Majburiy"ni yoqadi.
///  3. Eski versiyadagi foydalanuvchi ilovani ochganda oyna chiqadi:
///     - majburiy bo'lmasa — "Keyinroq" bilan yopsa bo'ladi (24 soatdan keyin
///       yana eslatiladi);
///     - majburiy bo'lsa — yangilamaguncha yopilmaydi.
const bool kVersionCheckEnabled = true;

/// "Keyinroq" bosilgandan keyin qayta eslatish oralig'i.
const Duration _kRemindAfter = Duration(hours: 24);
const String _kDismissKey = 'update_dismissed';

const String _kAndroidPackage = 'com.iqmath.mobile';
const String _kIosAppId = '6753702778';

class VersionCheckService {
  VersionCheckService();

  Future<VersionCheckResult> checkVersion() async {
    final packageInfo = await PackageInfo.fromPlatform();
    final currentVersion = packageInfo.version;

    final response = await http
        .get(
          Uri.parse('${Constants.baseUrl}/management/mobile/version/'),
          headers: {'Content-Type': 'application/json'},
        )
        .timeout(const Duration(seconds: 10));

    if (response.statusCode != 200) {
      throw Exception('Version info failed: ${response.statusCode}');
    }
    final data = jsonDecode(utf8.decode(response.bodyBytes));
    if (data is! Map) throw Exception('Bad version response');

    final prefix = Platform.isIOS ? 'ios' : 'android';
    final latestVersion = data['${prefix}_latest_version']?.toString().trim() ?? '';
    final force = data['${prefix}_force_update'] == true;

    return VersionCheckResult(
      currentVersion: currentVersion,
      latestVersion: latestVersion,
      needsUpdate: latestVersion.isNotEmpty &&
          compareVersions(currentVersion, latestVersion) < 0,
      forceUpdate: force,
    );
  }

  /// `1.0.9` va `1.0.10` ni to'g'ri solishtiradi: -1 / 0 / 1.
  static int compareVersions(String current, String latest) {
    List<int> parts(String v) => v
        .split('+')
        .first
        .split('.')
        .map((e) => int.tryParse(e.trim()) ?? 0)
        .toList();
    final a = parts(current);
    final b = parts(latest);
    final length = a.length > b.length ? a.length : b.length;
    for (var i = 0; i < length; i++) {
      final x = i < a.length ? a[i] : 0;
      final y = i < b.length ? b[i] : 0;
      if (x != y) return x < y ? -1 : 1;
    }
    return 0;
  }

  /// Majburiy bo'lmagan oynani ko'rsatish kerakmi ("Keyinroq" hisobga olinadi).
  static bool shouldShowSoft(String latestVersion) {
    final saved = sl<LocalSource>().box.get(_kDismissKey)?.toString();
    if (saved == null) return true;
    final parts = saved.split('|');
    if (parts.length != 2 || parts[0] != latestVersion) return true;
    final at = int.tryParse(parts[1]);
    if (at == null) return true;
    final dismissedAt = DateTime.fromMillisecondsSinceEpoch(at);
    return DateTime.now().difference(dismissedAt) >= _kRemindAfter;
  }

  static void rememberDismiss(String latestVersion) {
    sl<LocalSource>().box.put(
          _kDismissKey,
          '$latestVersion|${DateTime.now().millisecondsSinceEpoch}',
        );
  }
}

class VersionCheckResult {
  final String currentVersion;
  final String latestVersion;
  final bool needsUpdate;
  final bool forceUpdate;

  VersionCheckResult({
    required this.currentVersion,
    required this.latestVersion,
    required this.needsUpdate,
    this.forceUpdate = false,
  });
}

// ---------------------------------------------------------------------------
// "Yangi versiya" oynasi
// ---------------------------------------------------------------------------
class UpdateDialog extends StatelessWidget {
  final String currentVersion;
  final String latestVersion;
  final bool force;

  const UpdateDialog({
    super.key,
    required this.currentVersion,
    required this.latestVersion,
    this.force = false,
  });

  static const Color _accent = AppPalette.accent;
  static const Color _midnight = AppPalette.midnight;
  static const Color _muted = AppPalette.muted;

  static String _t(String locale, String key) {
    const uz = {
      'badge': 'YANGILANISH',
      'titleSoft': 'Yangi versiya chiqdi!',
      'titleForce': 'Ilovani yangilang',
      'bodySoft': "Ilovaning yangi versiyasida yangi imkoniyatlar va "
          "tuzatishlar bor. Yangilab, to'liq foydalaning.",
      'bodyForce': "Ilovadan foydalanishni davom ettirish uchun yangi "
          "versiyani o'rnating. Bu bir daqiqa vaqt oladi.",
      'current': 'Hozirgi',
      'latest': 'Yangi',
      'update': 'Yangilash',
      'later': 'Keyinroq',
      'storeError': "Do'konni ochib bo'lmadi",
    };
    const ru = {
      'badge': 'ОБНОВЛЕНИЕ',
      'titleSoft': 'Вышла новая версия!',
      'titleForce': 'Обновите приложение',
      'bodySoft': 'В новой версии приложения есть новые возможности '
          'и исправления. Обновитесь, чтобы пользоваться всем.',
      'bodyForce': 'Чтобы продолжить пользоваться приложением, установите '
          'новую версию. Это займёт минуту.',
      'current': 'Текущая',
      'latest': 'Новая',
      'update': 'Обновить',
      'later': 'Позже',
      'storeError': 'Не удалось открыть магазин',
    };
    return (locale == 'ru' ? ru : uz)[key] ?? key;
  }

  /// Natijaga qarab oynani ko'rsatadi (majburiy bo'lmasa "Keyinroq" hisobga olinadi).
  static Future<void> showFor(BuildContext context, VersionCheckResult result) async {
    if (!result.needsUpdate) return;
    if (!result.forceUpdate &&
        !VersionCheckService.shouldShowSoft(result.latestVersion)) {
      return;
    }
    await showDialog<void>(
      context: context,
      barrierDismissible: !result.forceUpdate,
      barrierColor: Colors.black.withOpacity(0.6),
      builder: (_) => UpdateDialog(
        currentVersion: result.currentVersion,
        latestVersion: result.latestVersion,
        force: result.forceUpdate,
      ),
    );
    if (!result.forceUpdate) {
      VersionCheckService.rememberDismiss(result.latestVersion);
    }
  }

  @override
  Widget build(BuildContext context) {
    final locale = context.read<AppBloc>().state.appLocale ?? 'uz';
    return PopScope(
      canPop: !force,
      child: Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        insetPadding: const EdgeInsets.symmetric(horizontal: 24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 380),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _hero(context, locale),
                _body(context, locale),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _hero(BuildContext context, String locale) {
    return Container(
      width: double.infinity,
      color: _midnight,
      child: Stack(
        children: [
          Positioned(
            right: -70,
            top: -80,
            child: Container(
              width: 240,
              height: 240,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [_accent.withOpacity(0.42), _accent.withOpacity(0)],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 20, 14, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: _accent.withOpacity(0.16),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: _accent.withOpacity(0.4)),
                      ),
                      child: Text(
                        _t(locale, 'badge'),
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: _accent,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ),
                    const Spacer(),
                    if (!force)
                      Material(
                        color: Colors.white.withOpacity(0.08),
                        shape: const CircleBorder(),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: () => Navigator.of(context).pop(),
                          child: const SizedBox(
                            width: 36,
                            height: 36,
                            child: Icon(
                              Icons.close_rounded,
                              size: 18,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      )
                    else
                      const SizedBox(height: 36),
                  ],
                ),
                const SizedBox(height: 18),
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFFFF8A4C), _accent],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: _accent.withOpacity(0.5),
                        blurRadius: 22,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.rocket_launch_rounded,
                    size: 32,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  _t(locale, force ? 'titleForce' : 'titleSoft'),
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    letterSpacing: -0.5,
                    height: 1.15,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _body(BuildContext context, String locale) {
    return Container(
      width: double.infinity,
      color: AppPalette.surface,
      padding: const EdgeInsets.fromLTRB(22, 20, 22, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _t(locale, force ? 'bodyForce' : 'bodySoft'),
            style: const TextStyle(fontSize: 14, height: 1.45, color: _muted),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _versionTile(
                  label: _t(locale, 'current'),
                  version: currentVersion,
                  highlighted: false,
                ),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 8),
                child: Icon(
                  Icons.arrow_forward_rounded,
                  size: 20,
                  color: _muted,
                ),
              ),
              Expanded(
                child: _versionTile(
                  label: _t(locale, 'latest'),
                  version: latestVersion,
                  highlighted: true,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: Material(
              color: _accent,
              shape: const StadiumBorder(),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () => _openStore(context, locale),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(22, 8, 8, 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          _t(locale, 'update'),
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      Container(
                        width: 40,
                        height: 40,
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.arrow_forward_rounded,
                          size: 20,
                          color: _accent,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (!force) ...[
            const SizedBox(height: 6),
            Center(
              child: TextButton(
                onPressed: () => Navigator.of(context).pop(),
                style: TextButton.styleFrom(foregroundColor: _muted),
                child: Text(
                  _t(locale, 'later'),
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _versionTile({
    required String label,
    required String version,
    required bool highlighted,
  }) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
      decoration: BoxDecoration(
        color: highlighted ? _accent.withOpacity(0.10) : AppPalette.iconBg,
        borderRadius: BorderRadius.circular(16),
        border: highlighted
            ? Border.all(color: _accent.withOpacity(0.35))
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: highlighted ? _accent : _muted,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            version,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: highlighted ? _accent : AppPalette.text,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openStore(BuildContext context, String locale) async {
    final candidates = Platform.isIOS
        ? [
            Uri.parse('itms-apps://itunes.apple.com/app/id$_kIosAppId'),
            Uri.parse('https://apps.apple.com/app/id$_kIosAppId'),
          ]
        : [
            Uri.parse('market://details?id=$_kAndroidPackage'),
            Uri.parse(
              'https://play.google.com/store/apps/details?id=$_kAndroidPackage',
            ),
          ];
    for (final uri in candidates) {
      try {
        if (await launchUrl(uri, mode: LaunchMode.externalApplication)) {
          return;
        }
      } catch (_) {}
    }
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: _midnight,
          content: Text(_t(locale, 'storeError')),
        ),
      );
    }
  }
}
