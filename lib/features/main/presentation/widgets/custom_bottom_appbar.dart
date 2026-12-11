import 'package:flutter/services.dart';
import 'package:my_flutter_template/core/app_bloc/app_bloc.dart';
import 'package:my_flutter_template/core/theme/app_palette.dart';
import 'package:my_flutter_template/core/widgets/swords_icon.dart';
import 'package:my_flutter_template/features/main/presentation/bloc/main_bloc.dart';
import 'package:my_flutter_template/features/main/presentation/pages/main_page.dart';
import 'package:my_flutter_template/router/app_routes.dart';
import 'package:my_flutter_template/router/name_routes.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'dart:io' show Platform;
import '../../../../generated/l10n.dart';
import '../../../../injector_container.dart';

/// Pastki menyuning balandligi (tizim chetidan tashqari).
/// Bosh sahifa ham shu qiymat bo'yicha joy qoldiradi.
const double kMainNavBarHeight = 64;

const Color _kNavMuted = AppPalette.muted;
const Color _kNavAccent = AppPalette.accent;

class CustomBottomAppBar extends StatefulWidget {
  final List<Destination> destinations;
  final List<GlobalKey<NavigatorState>> destinationKeys;

  const CustomBottomAppBar({
    required this.destinations,
    required this.destinationKeys,
    super.key,
  });

  @override
  State<CustomBottomAppBar> createState() => _CustomBottomAppBarState();
}

class _CustomBottomAppBarState extends State<CustomBottomAppBar> {
  DateTime? now;

  @override
  Widget build(BuildContext context) {
    final localization = AppLocalization.of(context);
    const double bottomAppBarHeight = kMainNavBarHeight;

    // MediaQuery orqali viewInsets va padding ni olamiz
    final viewInsets = MediaQuery.of(context).viewInsets.bottom;
    final bottomPadding = MediaQuery.of(context).padding.bottom;

    // iOS uchun padding yo'q, Android uchun faqat navigatsiya tugmalari bo'lsa padding bor
    final bool isIOS = Platform.isIOS;
    final additionalPadding = isIOS ? 0.0 : bottomPadding;

    // Qisqa yozuvlar — pastki menyuda to'liq sig'ishi uchun
    final isRu = context.read<AppBloc>().state.appLocale == 'ru';
    final homeTitle = isRu ? 'Главная' : 'Asosiy';
    final coursesTitle = isRu ? 'Курсы' : widget.destinations[1].title;
    final testTitle = isRu ? 'Тест' : 'Test';

    // Yorug'/qorong'i rejim almashganda menyu qayta chiziladi
    context.select<AppBloc, ThemeMode?>((bloc) => bloc.state.themeMode);

    return BlocBuilder<MainBloc, MainState>(
      builder: (context, state) {
        return Container(
          height: bottomAppBarHeight + additionalPadding,
          padding: EdgeInsets.only(bottom: additionalPadding),
          decoration: BoxDecoration(
            color: AppPalette.surface,
            border: Border(top: BorderSide(color: AppPalette.hairline)),
          ),
          child: Container(
            height: bottomAppBarHeight,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: LayoutBuilder(builder: (context, constraints) {
              return Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  BottomAppItem(
                    icon: const Icon(Icons.home_outlined),
                    selectedIcon: const Icon(Icons.home_rounded),
                    title: homeTitle,
                    isSelected: state.currentPage.isHome,
                    itemIndex: 0,
                    onLongPress: () {
                      if (kDebugMode) {
                        alice.showInspector();
                      }
                    },
                    onTap: () {
                      if (state.currentPage.isHome) {
                        widget.destinationKeys.first.currentState
                            ?.popUntil((route) => route.isFirst);
                      }
                      context.read<MainBloc>().add(
                        const MainPageChangeEvent(
                          MainPages.home,
                        ),
                      );
                    },
                  ),
                  BottomAppItem(
                    icon: const Icon(Icons.menu_book_outlined),
                    selectedIcon: const Icon(Icons.menu_book_rounded),
                    title: coursesTitle,
                    isSelected: state.currentPage.isSubject,
                    itemIndex: 1,
                    onTap: () {
                      if (state.currentPage.isSubject) {
                        widget.destinationKeys[1].currentState
                            ?.popUntil((route) => route.isFirst);
                      }
                      context.read<MainBloc>().add(
                        const MainPageChangeEvent(
                          MainPages.subjects,
                        ),
                      );
                    },
                  ),
                  BottomAppItem(
                    icon: const Icon(Icons.assignment_outlined),
                    selectedIcon: const Icon(Icons.assignment_rounded),
                    title: testTitle,
                    isSelected: state.currentPage.isDiagnostics,
                    itemIndex: 2,
                    onTap: () {
                      if (state.currentPage.isDiagnostics) {
                        widget.destinationKeys[2].currentState
                            ?.popUntil((route) => route.isFirst);
                      }
                      context.read<MainBloc>().add(
                        const MainPageChangeEvent(
                          MainPages.diagnostics,
                        ),
                      );
                    },
                  ),
                  // Matematik Liga — saytdagi /dashboard/student/liga (alohida sahifa sifatida ochiladi)
                  BottomAppItem(
                    icon: const Icon(Icons.emoji_events_outlined),
                    title: context.read<AppBloc>().state.appLocale == 'ru' ? 'Лига' : 'Liga',
                    isSelected: false,
                    itemIndex: 3,
                    onTap: () {
                      Navigator.pushNamed(
                        mainRootNavigatorKey.currentContext!,
                        Routes.liga,
                      );
                    },
                  ),
                  BottomAppItem(
                    icon: const SwordsIcon(size: 24, color: _kNavMuted),
                    title: 'Battle',
                    isSelected: false,
                    itemIndex: 3,
                    onTap: () {
                      Navigator.pushNamed(
                        mainRootNavigatorKey.currentContext!,
                        Routes.battle,
                      );
                    },
                  ),
                  // Profil endi bottom-navbar tabi emas — logotibga bosilganda
                  // chap tomondan slayd bo'lib ochiladigan drawer sifatida
                  // ochiladi (qarang: HomePage._openProfile).
                ],
              );
            }),
          ),
        );
      },
    );
  }
}

class BottomAppItem extends StatelessWidget {
  final String title;
  final bool isSelected;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  /// Ingichka chiziqli ikonka; tanlanganda [selectedIcon] (berilsa) ko'rsatiladi.
  final Widget icon;
  final Widget? selectedIcon;
  final int itemIndex;

  const BottomAppItem({
    super.key,
    required this.title,
    required this.isSelected,
    required this.onTap,
    required this.itemIndex,
    required this.icon,
    this.selectedIcon,
    this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    final color = isSelected ? AppPalette.text : _kNavMuted;

    return Expanded(
      child: Semantics(
        selected: isSelected,
        label: title,
        button: true,
        child: InkWell(
          onTap: () {
            HapticFeedback.lightImpact();
            onTap();
          },
          onLongPress: () {
            HapticFeedback.vibrate();
            onLongPress?.call();
          },
          splashColor: Colors.transparent,
          highlightColor: Colors.transparent,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconTheme(
                data: IconThemeData(size: 24, color: color),
                child: isSelected ? (selectedIcon ?? icon) : icon,
              ),
              const SizedBox(height: 3),
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  color: color,
                ),
              ),
              const SizedBox(height: 4),
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 4,
                height: 4,
                decoration: BoxDecoration(
                  color: isSelected ? _kNavAccent : Colors.transparent,
                  shape: BoxShape.circle,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// class GlassBottomBarBackground extends StatelessWidget {
//   final Widget child;
//
//   const GlassBottomBarBackground({super.key, required this.child});
//
//   @override
//   Widget build(BuildContext context) {
//     return ClipRRect(
//       child: BackdropFilter(
//         filter: ImageFilter.blur(sigmaX: 40, sigmaY: 40),
//         child: Container(
//           decoration: BoxDecoration(
//             gradient: const LinearGradient(
//               begin: Alignment.topCenter,
//               end: Alignment.bottomCenter,
//               colors: [
//                 Color.fromRGBO(255, 255, 255, 0.2),
//                 Color.fromRGBO(255, 255, 255, 0.0),
//               ],
//             ),
//             border: const Border(
//               top: BorderSide(
//                 width: 1,
//                 color: Colors.transparent,
//               ),
//             ),
//           ),
//           child: Stack(
//             children: [
//               Positioned(
//                 top: 0,
//                 left: 0,
//                 right: 0,
//                 height: 1,
//                 child: Container(
//                   decoration: const BoxDecoration(
//                     gradient: LinearGradient(
//                       colors: [
//                         Color.fromRGBO(255, 255, 255, 0.5),
//                         Color.fromRGBO(255, 255, 255, 0.0),
//                       ],
//                     ),
//                   ),
//                 ),
//               ),
//               child,
//             ],
//           ),
//         ),
//       ),
//     );
//   }
// }