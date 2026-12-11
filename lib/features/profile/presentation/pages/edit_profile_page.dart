import 'dart:io';

import 'package:my_flutter_template/core/app_bloc/app_bloc.dart';
import 'package:my_flutter_template/core/theme/app_palette.dart';
import 'package:my_flutter_template/core/utils/app_utils.dart';
import 'package:my_flutter_template/features/profile/presentation/arguments/edit_profile_page_args.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mask_text_input_formatter/mask_text_input_formatter.dart';

import '../../../../core/widgets/custom_loading_indicator.dart';
import '../../../../generated/l10n.dart';
import '../blocs/edit_profile/edit_profile_bloc.dart';

class EditProfilePage extends StatefulWidget {
  final EditProfilePageArgs args;

  const EditProfilePage({super.key, required this.args});

  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController idController = TextEditingController();
  final TextEditingController phoneController = TextEditingController();
  final TextEditingController addressController = TextEditingController();
  final FocusNode _nameFocusNode = FocusNode();

  var maskFormatter = MaskTextInputFormatter(
      mask: '## ### ## ##', filter: {"#": RegExp(r'^[\d+]+$')});

  @override
  void initState() {
    _nameController.text = widget.args.firstName;
    idController.text = widget.args.id;
    addressController.text = widget.args.address;
    phoneController.text = _prettyPhone(widget.args.phoneNumber);
    super.initState();
  }

  String _t(String key) {
    final ru = Localizations.localeOf(context).languageCode == 'ru';
    const uz = {
      'subtitle': "Profil ma'lumotlaringizni yangilang",
      'photoHint': 'Profil rasmini yuklang',
      'save': 'Saqlash',
      'info': "Shaxsiy ma'lumotlar",
    };
    const ruMap = {
      'subtitle': 'Обновите данные профиля',
      'photoHint': 'Загрузите фото профиля',
      'save': 'Сохранить',
      'info': 'Личные данные',
    };
    return (ru ? ruMap : uz)[key] ?? key;
  }

  /// "998915812109" -> "+998 (91) 581-21-09"
  String _prettyPhone(String raw) {
    var d = raw.replaceAll(RegExp(r'\D'), '');
    if (d.startsWith('998')) d = d.substring(3);
    if (d.length != 9) return raw;
    return '+998 (${d.substring(0, 2)}) ${d.substring(2, 5)}-${d.substring(5, 7)}-${d.substring(7)}';
  }

  // ---------------------------------------------------------------------
  // Rasm tanlash paneli: galereya / kamera
  // ---------------------------------------------------------------------
  void _pickPhoto(AppLocalization localization) {
    final bloc = context.read<EditProfileBloc>();
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        Widget option(IconData icon, String label, bool fromGallery) {
          return Material(
            color: AppPalette.iconBg,
            borderRadius: BorderRadius.circular(20),
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () {
                bloc.add(EditProfileChangeImage(isFromGallery: fromGallery));
                Navigator.pop(sheetContext);
              },
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: AppPalette.midnight,
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: Icon(icon, color: AppPalette.accent, size: 22),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        label,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: AppPalette.text,
                        ),
                      ),
                    ),
                    Icon(Icons.arrow_forward_rounded,
                        size: 20, color: AppPalette.text),
                  ],
                ),
              ),
            ),
          );
        }

        return Container(
          padding: EdgeInsets.fromLTRB(
              18, 10, 18, 18 + MediaQuery.of(sheetContext).viewPadding.bottom),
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
              Text(
                localization.change_photo,
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w900,
                  color: AppPalette.text,
                ),
              ),
              const SizedBox(height: 16),
              option(Icons.photo_library_rounded, localization.from_gallery, true),
              const SizedBox(height: 10),
              option(Icons.photo_camera_rounded, localization.from_camera, false),
              const SizedBox(height: 16),
              SizedBox(
                height: 52,
                child: Material(
                  color: AppPalette.iconBg,
                  shape: const StadiumBorder(),
                  child: InkWell(
                    customBorder: const StadiumBorder(),
                    onTap: () => Navigator.pop(sheetContext),
                    child: Center(
                      child: Text(
                        localization.cancel,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: AppPalette.text,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _avatarImage(EditProfileState state) {
    final placeholder = Container(
      color: const Color(0xFF1B1E25),
      alignment: Alignment.center,
      child: Icon(Icons.person_rounded,
          size: 70, color: Colors.white.withValues(alpha: 0.85)),
    );
    if (state.profileImageUrl != null) {
      return Image.file(File(state.profileImageUrl!), fit: BoxFit.cover);
    }
    if (widget.args.profilePhoto.isEmpty) return placeholder;
    return Image.network(
      widget.args.profilePhoto,
      fit: BoxFit.cover,
      loadingBuilder: (context, child, progress) => progress == null
          ? child
          : const Center(child: CustomLoadingIndicator()),
      errorBuilder: (_, __, ___) => placeholder,
    );
  }

  // ---------------------------------------------------------------------
  // Qora sarlavha: orqaga, nom, avatar
  // ---------------------------------------------------------------------
  Widget _hero(AppLocalization localization, double topInset) {
    return Container(
      color: AppPalette.midnight,
      child: Stack(
        children: [
          Positioned(
            top: -60,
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
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      localization.edit,
                      style: const TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                        letterSpacing: -0.6,
                        height: 1.1,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _t('subtitle'),
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: Colors.white.withValues(alpha: 0.55),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              _photoBlock(localization),
              const SizedBox(height: 24),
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

  Widget _photoBlock(AppLocalization localization) {
    return GestureDetector(
      onTap: () => _pickPhoto(localization),
      child: Column(
        children: [
          SizedBox(
            width: 140,
            height: 132,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Container(
                  width: 124,
                  height: 124,
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const SweepGradient(
                      colors: [
                        AppPalette.accent,
                        Color(0xFFFFB38F),
                        AppPalette.accent,
                      ],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppPalette.accent.withValues(alpha: 0.35),
                        blurRadius: 26,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Container(
                    padding: const EdgeInsets.all(3),
                    decoration: const BoxDecoration(
                      color: AppPalette.midnight,
                      shape: BoxShape.circle,
                    ),
                    child: ClipOval(
                      child: BlocBuilder<EditProfileBloc, EditProfileState>(
                        builder: (context, state) => _avatarImage(state),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  right: 10,
                  bottom: 4,
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      border: Border.all(color: AppPalette.midnight, width: 3),
                    ),
                    child: const Icon(Icons.photo_camera_rounded,
                        color: AppPalette.ink, size: 19),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Text(
            localization.change_photo,
            style: const TextStyle(
                fontSize: 17, fontWeight: FontWeight.w800, color: Colors.white),
          ),
          const SizedBox(height: 2),
          Text(
            _t('photoHint'),
            style: TextStyle(
                fontSize: 13.5, color: Colors.white.withValues(alpha: 0.5)),
          ),
        ],
      ),
    );
  }

  Widget _field({
    required IconData icon,
    required String label,
    required TextEditingController controller,
    bool readOnly = false,
    FocusNode? focusNode,
    TextCapitalization capitalization = TextCapitalization.none,
    String? hint,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 46,
          height: 46,
          margin: const EdgeInsets.only(top: 26),
          decoration: BoxDecoration(
            color: AppPalette.midnight,
            borderRadius: BorderRadius.circular(14),
            border: Border.fromBorderSide(AppPalette.darkTileSide),
          ),
          child: Icon(icon, color: AppPalette.accent, size: 22),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppPalette.muted,
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: controller,
                readOnly: readOnly,
                focusNode: focusNode,
                textCapitalization: capitalization,
                textInputAction: TextInputAction.next,
                cursorColor: AppPalette.accent,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: readOnly
                      ? AppPalette.text.withValues(alpha: 0.6)
                      : AppPalette.text,
                ),
                decoration: InputDecoration(
                  hintText: hint,
                  hintStyle:
                      const TextStyle(color: AppPalette.muted, fontWeight: FontWeight.w600),
                  filled: true,
                  fillColor: AppPalette.iconBg,
                  isDense: true,
                  suffixIcon: readOnly
                      ? const Icon(Icons.lock_outline_rounded,
                          size: 18, color: AppPalette.muted)
                      : null,
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide.none,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide.none,
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(
                      color: readOnly ? Colors.transparent : AppPalette.accent,
                      width: 1.5,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _saveButton(AppLocalization localization) {
    return BlocConsumer<EditProfileBloc, EditProfileState>(
      listener: (context, state) => switch (state.status) {
        EditProfileStatus.idle || EditProfileStatus.loading => null,
        EditProfileStatus.success => {
            Navigator.pop(context, state.errorMessage?.message ?? ''),
          },
        EditProfileStatus.error => AppUtils.showSnackBar(
            context: context,
            message: state.errorMessage?.message ?? '',
            title: state.errorMessage?.title ?? '',
          ),
      },
      builder: (context, state) {
        final loading = state.status.isLoading;
        return SizedBox(
          height: 58,
          child: Material(
            color: AppPalette.accent,
            shape: const StadiumBorder(),
            child: InkWell(
              customBorder: const StadiumBorder(),
              onTap: loading
                  ? null
                  : () {
                      HapticFeedback.lightImpact();
                      context.read<EditProfileBloc>().add(
                            EditProfileChangeInfoEvent(
                              firstName: _nameController.text,
                              address: addressController.text,
                              email: '',
                            ),
                          );
                    },
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (loading)
                    const SizedBox(
                      width: 24,
                      height: 24,
                      child: CustomLoadingIndicator(color: Colors.white),
                    )
                  else
                    Container(
                      width: 26,
                      height: 26,
                      decoration: const BoxDecoration(
                          color: Colors.white, shape: BoxShape.circle),
                      child: const Icon(Icons.check_rounded,
                          size: 18, color: AppPalette.accent),
                    ),
                  const SizedBox(width: 12),
                  Text(
                    _t('save'),
                    style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                        color: Colors.white),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final localization = AppLocalization.of(context);
    // Qorong'i/yorug' rejim almashganda sahifa qayta chizilsin
    context.select<AppBloc, ThemeMode?>((b) => b.state.themeMode);
    final topInset = MediaQueryData.fromView(View.of(context)).padding.top;
    final bottomInset = MediaQuery.of(context).viewPadding.bottom;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppPalette.sheet,
        body: Column(
          children: [
            Expanded(
              child: ListView(
                padding: EdgeInsets.zero,
                children: [
                  _hero(localization, topInset),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(16, 18, 16, 20),
                      decoration: BoxDecoration(
                        color: AppPalette.surface,
                        borderRadius: BorderRadius.circular(26),
                        border: AppPalette.isDark
                            ? Border.all(color: AppPalette.hairline)
                            : null,
                        boxShadow: AppPalette.isDark
                            ? null
                            : [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.04),
                                  blurRadius: 18,
                                  offset: const Offset(0, 6),
                                ),
                              ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _t('info'),
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w900,
                              color: AppPalette.text,
                            ),
                          ),
                          const SizedBox(height: 10),
                          _field(
                            icon: Icons.badge_rounded,
                            label: 'ID',
                            controller: idController,
                            readOnly: true,
                          ),
                          const SizedBox(height: 14),
                          _field(
                            icon: Icons.person_rounded,
                            label: localization.full_name,
                            controller: _nameController,
                            focusNode: _nameFocusNode,
                            capitalization: TextCapitalization.words,
                            hint: localization.enter_your_name,
                          ),
                          const SizedBox(height: 14),
                          _field(
                            icon: Icons.call_rounded,
                            label: localization.phone_number,
                            controller: phoneController,
                            readOnly: true,
                          ),
                          const SizedBox(height: 14),
                          _field(
                            icon: Icons.location_on_rounded,
                            label: localization.address,
                            controller: addressController,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            ),
            Container(
              padding: EdgeInsets.fromLTRB(20, 10, 20, 12 + bottomInset),
              color: AppPalette.sheet,
              child: _saveButton(localization),
            ),
          ],
        ),
      ),
    );
  }
}
