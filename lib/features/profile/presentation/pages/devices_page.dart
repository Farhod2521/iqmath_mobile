import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../constants/constants.dart';
import '../../../../core/app_bloc/app_bloc.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/device/device_model.dart';
import '../../../../core/device/device_widgets.dart';
import '../../../../core/widgets/top_notification.dart';
import '../../../../injector_container.dart';

const Color _kDanger = Color(0xFFEF4444);
const Color _kGreen = Color(0xFF16A34A);

/// Profil → "Qurilmalar": hisobga kirilgan qurilmalar va ularni chiqarib
/// yuborish (saytdagi DevicesTab bilan bir xil API va mantiq).
class DevicesPage extends StatefulWidget {
  const DevicesPage({super.key});

  @override
  State<DevicesPage> createState() => _DevicesPageState();
}

class _DevicesPageState extends State<DevicesPage> {
  final Dio _dio = sl<Dio>();

  String _status = 'active'; // active | all
  bool _loading = true;
  bool _failed = false;
  int _maxDevices = 2;
  int _activeCount = 0;
  List<DeviceItem> _devices = const [];
  String? _removingId;

  String get _locale => context.read<AppBloc>().state.appLocale ?? 'uz';

  String _t(String key, [Map<String, String>? args]) =>
      DeviceTexts.get(_locale, key, args);

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = _devices.isEmpty;
      _failed = false;
    });
    try {
      final response = await _dio.get(
        '${Constants.baseUrl}${Urls.MY_DEVICES}',
        queryParameters: {'status': _status},
      );
      final data = Map<String, dynamic>.from(response.data as Map);
      final devices = ((data['devices'] as List?) ?? const [])
          .whereType<Map>()
          .map((e) => DeviceItem.fromJson(Map<String, dynamic>.from(e)))
          .toList();
      if (!mounted) return;
      setState(() {
        _devices = devices;
        _maxDevices = (data['max_devices'] as num?)?.toInt() ?? 2;
        _activeCount = (data['active_count'] as num?)?.toInt() ??
            devices.where((d) => d.isActive).length;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _failed = true;
      });
    }
  }

  void _setStatus(String status) {
    if (status == _status) return;
    HapticFeedback.selectionClick();
    setState(() {
      _status = status;
      _devices = const [];
    });
    _load();
  }

  Future<void> _remove(DeviceItem device) async {
    setState(() => _removingId = device.id);
    try {
      await _dio.delete('${Constants.baseUrl}${Urls.MY_DEVICES}${device.id}/');
      if (!mounted) return;
      TopNotification.showSuccess(context, message: _t('removed'));
      await _load();
    } catch (_) {
      if (!mounted) return;
      TopNotification.showError(context, message: _t('removeError'));
    } finally {
      if (mounted) setState(() => _removingId = null);
    }
  }

  Future<void> _confirmRemove(DeviceItem device) async {
    HapticFeedback.mediumImpact();
    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => _ConfirmSheet(
        title: _t('confirmTitle'),
        text: _t('confirmText', {'name': device.name}),
        cancel: _t('cancel'),
        confirm: _t('remove'),
      ),
    );
    if (confirmed == true) await _remove(device);
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AppBloc, AppState>(
      builder: (context, appState) {
        final topInset = MediaQueryData.fromView(View.of(context)).padding.top;
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle.light,
          child: Scaffold(
            backgroundColor: AppPalette.sheet,
            body: RefreshIndicator(
              color: AppPalette.accent,
              edgeOffset: topInset,
              onRefresh: _load,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.only(bottom: 32),
                children: [
                  _hero(topInset),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _filter(),
                        const SizedBox(height: 14),
                        ..._content(),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  // ---------------------------------------------------------------------
  // Qora sarlavha: orqaga, nom va faol qurilmalar holati
  // ---------------------------------------------------------------------
  Widget _hero(double topInset) {
    final full = _activeCount >= _maxDevices;
    final ratio =
        _maxDevices > 0 ? (_activeCount / _maxDevices).clamp(0.0, 1.0) : 0.0;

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
                      shape: CircleBorder(
                          side: BorderSide(
                              color: Colors.white.withValues(alpha: 0.08))),
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: () => Navigator.of(context).maybePop(),
                        child: const SizedBox(
                          width: 42,
                          height: 42,
                          child: Icon(Icons.arrow_back_rounded,
                              color: Colors.white, size: 21),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                child: Text(
                  _t('tab'),
                  style: const TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                    letterSpacing: -0.6,
                    height: 1.1,
                  ),
                ),
              ),
              // Holat kartasi
              Container(
                margin: const EdgeInsets.fromLTRB(16, 18, 16, 22),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.06),
                  borderRadius: BorderRadius.circular(22),
                  border:
                      Border.all(color: Colors.white.withValues(alpha: 0.08)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: AppPalette.accent,
                            borderRadius: BorderRadius.circular(15),
                          ),
                          child: const Icon(Icons.verified_user_rounded,
                              color: Colors.white, size: 24),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _t('title'),
                                style: const TextStyle(
                                  fontSize: 16.5,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                _t('limitInfo', {'count': '$_maxDevices'}),
                                style: TextStyle(
                                  fontSize: 12.5,
                                  height: 1.35,
                                  color: Colors.white.withValues(alpha: 0.55),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Text(
                          _t('activeDevices'),
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: Colors.white.withValues(alpha: 0.7),
                          ),
                        ),
                        const Spacer(),
                        Text.rich(TextSpan(children: [
                          TextSpan(
                            text: '$_activeCount',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                              color: full ? AppPalette.accent : Colors.white,
                            ),
                          ),
                          TextSpan(
                            text: ' / $_maxDevices',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: Colors.white.withValues(alpha: 0.5),
                            ),
                          ),
                        ])),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(5),
                      child: LinearProgressIndicator(
                        value: ratio,
                        minHeight: 8,
                        backgroundColor: Colors.white.withValues(alpha: 0.12),
                        valueColor:
                            const AlwaysStoppedAnimation(AppPalette.accent),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                height: 26,
                decoration: BoxDecoration(
                  color: AppPalette.sheet,
                  borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(28)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _filter() {
    Widget chip(String value, String label) {
      final selected = _status == value;
      return Expanded(
        child: GestureDetector(
          onTap: () => _setStatus(value),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: selected ? AppPalette.text : Colors.transparent,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
                color: selected ? AppPalette.onText : AppPalette.muted,
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppPalette.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppPalette.hairline),
      ),
      child: Row(
        children: [
          chip('active', _t('filterActive')),
          const SizedBox(width: 4),
          chip('all', _t('filterAll')),
        ],
      ),
    );
  }

  List<Widget> _content() {
    if (_loading) {
      return const [
        Padding(
          padding: EdgeInsets.symmetric(vertical: 48),
          child:
              Center(child: CircularProgressIndicator(color: AppPalette.accent)),
        ),
      ];
    }
    if (_failed) {
      return [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 40),
          child: Column(
            children: [
              Container(
                width: 68,
                height: 68,
                decoration: BoxDecoration(
                  color: AppPalette.iconBg,
                  borderRadius: BorderRadius.circular(22),
                ),
                child: const Icon(Icons.cloud_off_rounded,
                    size: 32, color: AppPalette.muted),
              ),
              const SizedBox(height: 12),
              Text(_t('loadError'),
                  style: const TextStyle(fontSize: 14, color: AppPalette.muted)),
              const SizedBox(height: 14),
              Material(
                color: AppPalette.text,
                shape: const StadiumBorder(),
                child: InkWell(
                  customBorder: const StadiumBorder(),
                  onTap: _load,
                  child: Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                    child: Text(
                      _t('retry'),
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: AppPalette.onText,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ];
    }
    if (_devices.isEmpty) {
      return [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 48),
          child: Center(
            child: Text(_t('empty'),
                style: const TextStyle(fontSize: 14, color: AppPalette.muted)),
          ),
        ),
      ];
    }
    return [
      for (final device in _devices) ...[
        _deviceCard(device),
        const SizedBox(height: 10),
      ],
    ];
  }

  Widget _deviceCard(DeviceItem device) {
    final removing = _removingId == device.id;
    final canRemove = device.isActive && !device.isCurrent;

    final Widget status;
    if (device.isCurrent) {
      status = Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
        decoration: BoxDecoration(
          color: _kGreen.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 7,
              height: 7,
              decoration: const BoxDecoration(
                color: _kGreen,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 6),
            Text(
              _t('thisDevice'),
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: _kGreen,
              ),
            ),
          ],
        ),
      );
    } else if (!device.isActive) {
      status = _metaLine(Icons.logout_rounded,
          _t('loggedOutAt', {'date': formatDeviceDate(device.loggedOutAt)}));
    } else {
      status = _metaLine(Icons.schedule_rounded,
          _t('lastActive', {'date': formatDeviceDate(device.lastUsedAt)}));
    }

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppPalette.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: device.isCurrent
              ? AppPalette.accent
              : (AppPalette.isDark ? AppPalette.hairline : Colors.transparent),
          width: 1.5,
        ),
        boxShadow: AppPalette.isDark
            ? null
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 14,
                  offset: const Offset(0, 4),
                ),
              ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DeviceIcon(type: device.type, active: device.isActive),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      device.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                        height: 1.3,
                        color: device.isActive
                            ? AppPalette.text
                            : AppPalette.muted,
                      ),
                    ),
                    const SizedBox(height: 6),
                    status,
                    const SizedBox(height: 4),
                    _metaLine(
                        Icons.login_rounded,
                        _t('activatedAt',
                            {'date': formatDeviceDate(device.createdAt)})),
                  ],
                ),
              ),
            ],
          ),
          if (canRemove) ...[
            const SizedBox(height: 12),
            SizedBox(
              height: 44,
              child: Material(
                color: _kDanger.withValues(alpha: 0.08),
                shape: const StadiumBorder(),
                child: InkWell(
                  customBorder: const StadiumBorder(),
                  onTap: _removingId == null
                      ? () => _confirmRemove(device)
                      : null,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      removing
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: _kDanger,
                              ),
                            )
                          : const Icon(Icons.delete_outline_rounded,
                              size: 18, color: _kDanger),
                      const SizedBox(width: 8),
                      Text(
                        _t('remove'),
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: _kDanger,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _metaLine(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, size: 13, color: AppPalette.muted),
        const SizedBox(width: 5),
        Expanded(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12, color: AppPalette.muted),
          ),
        ),
      ],
    );
  }
}

/// "Qurilmani chiqarib yuborasizmi?" — pastki tasdiqlash paneli.
class _ConfirmSheet extends StatelessWidget {
  final String title;
  final String text;
  final String cancel;
  final String confirm;

  const _ConfirmSheet({
    required this.title,
    required this.text,
    required this.cancel,
    required this.confirm,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(
          20, 12, 20, 20 + MediaQuery.of(context).padding.bottom),
      decoration: BoxDecoration(
        color: AppPalette.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 5,
              decoration: BoxDecoration(
                color: AppPalette.track,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ),
          const SizedBox(height: 18),
          Center(
            child: Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: _kDanger.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Icon(Icons.logout_rounded,
                  color: _kDanger, size: 26),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w900,
              color: AppPalette.text,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            text,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 14, height: 1.45, color: AppPalette.muted),
          ),
          const SizedBox(height: 22),
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 48,
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context, false),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppPalette.text,
                      backgroundColor: AppPalette.iconBg,
                      side: BorderSide.none,
                      shape: const StadiumBorder(),
                    ),
                    child: Text(cancel,
                        style: const TextStyle(fontWeight: FontWeight.w800)),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: SizedBox(
                  height: 48,
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(context, true),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _kDanger,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: const StadiumBorder(),
                    ),
                    child: Text(confirm,
                        style: const TextStyle(fontWeight: FontWeight.w800)),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
