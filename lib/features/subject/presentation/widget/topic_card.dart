import 'dart:convert';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:my_flutter_template/core/app_bloc/app_bloc.dart';
import 'package:my_flutter_template/core/theme/app_palette.dart';
import 'package:my_flutter_template/core/utils/app_utils.dart';
import 'package:my_flutter_template/core/utils/base_utils.dart';
import 'package:my_flutter_template/features/subject/presentation/localization/subject_localization.dart';
import 'package:my_flutter_template/features/subject/presentation/widget/youtube_link_widget.dart';
import 'package:my_flutter_template/router/name_routes.dart';
import 'package:youtube_player_flutter/youtube_player_flutter.dart';

import '../../../../core/local_source/local_source.dart';
import '../../../../injector_container.dart';
import '../../../../router/app_routes.dart';
import '../../data/models/chapter_model.dart';
import 'package:http/http.dart' as http;

import '../../data/models/topic_model.dart';
import '../../../home/presentation/pages/home/widgets/payment_screen.dart' show TarifRejasiScreen;

class ChapterTopicsSheet extends StatefulWidget {
  final ChapterModel chapter;
  final String subjectName;

  const ChapterTopicsSheet({
    super.key,
    required this.chapter,
    required this.subjectName,
    this.scrollController,
  });

  static void show(
      BuildContext context, ChapterModel chapter, String subjectName) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      isDismissible: true,
      enableDrag: true,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.9,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        snap: true,
        snapSizes: const [0.5, 0.9],
        builder: (context, scrollController) => ChapterTopicsSheet(
          chapter: chapter,
          subjectName: subjectName,
          scrollController: scrollController,
        ),
      ),
    );
  }

  final ScrollController? scrollController;

  @override
  State<ChapterTopicsSheet> createState() => _ChapterTopicsSheetState();
}

class _ChapterTopicsSheetState extends State<ChapterTopicsSheet> {
  List<TopicModel> topics = [];
  bool isLoading = true;
  String? errorType; // 'error' or 'internet'

  @override
  void initState() {
    super.initState();
    fetchTopics();
  }

  Future<void> fetchTopics() async {
    var token = sl<LocalSource>().getAccessToken();
    try {
      setState(() {
        isLoading = true;
        errorType = null;
      });

      final response = await http.get(
        Uri.parse(
            'https://api.iqmath.uz/api/v1/func_student/my-topic/${widget.chapter.id}/'),
        headers: {
          'Authorization': '$token',
          'Content-Type': 'application/json',
        },
      );
      alice.onHttpResponse(response);

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(utf8.decode(response.bodyBytes));
        setState(() {
          topics = data.map((item) => TopicModel.fromJson(item)).toList();
          isLoading = false;
        });
      } else {
        setState(() {
          errorType = 'error';
          isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        errorType = 'internet';
        isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AppBloc, AppState>(
      builder: (context, state) {
        final locale = state.appLocale;
        final ru = locale == 'ru';
        final showProgress = widget.chapter.progress != 101;
        final percent = widget.chapter.progress.clamp(0.0, 100.0).toDouble();
        final done = topics.where((t) => t.score >= 100).length;
        final showChips = !isLoading && errorType == null && topics.isNotEmpty;

        return Container(
          decoration: const BoxDecoration(
            color: AppPalette.midnight,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              // Tutqich
              Container(
                margin: const EdgeInsets.only(top: 10, bottom: 6),
                width: 40,
                height: 5,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.22),
                  borderRadius: BorderRadius.circular(3),
                ),
              ),

              // Qora sarlavha: bob nomi, fan, jarayon, qisqa ma'lumotlar
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 10, 18, 22),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                ru ? widget.chapter.nameRu : widget.chapter.nameUz,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 30,
                                  fontWeight: FontWeight.w900,
                                  color: Colors.white,
                                  height: 1.1,
                                  letterSpacing: -0.6,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                widget.subjectName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.white.withValues(alpha: 0.5),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Material(
                          color: Colors.white.withValues(alpha: 0.1),
                          shape: const CircleBorder(),
                          child: InkWell(
                            customBorder: const CircleBorder(),
                            onTap: () => Navigator.pop(context),
                            child: const SizedBox(
                              width: 42,
                              height: 42,
                              child: Icon(Icons.close_rounded,
                                  color: Colors.white, size: 22),
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (showProgress) ...[
                      const SizedBox(height: 22),
                      Row(
                        children: [
                          Text(
                            ChapterTopicsTranslations.t('progress', locale),
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: Colors.white.withValues(alpha: 0.85),
                            ),
                          ),
                          const Spacer(),
                          Text(
                            '${percent.round()}%',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                              color: AppPalette.accent,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(
                          value: percent / 100,
                          minHeight: 8,
                          backgroundColor: Colors.white.withValues(alpha: 0.12),
                          valueColor:
                              const AlwaysStoppedAnimation(AppPalette.accent),
                        ),
                      ),
                    ],
                    if (showChips) ...[
                      const SizedBox(height: 18),
                      Wrap(
                        spacing: 10,
                        runSpacing: 8,
                        children: [
                          _headerChip(
                            const Icon(Icons.layers_outlined,
                                size: 18, color: Colors.white),
                            '${topics.length} ${ru ? 'тем' : 'mavzu'}',
                          ),
                          _headerChip(
                            Container(
                              width: 18,
                              height: 18,
                              decoration: const BoxDecoration(
                                color: Color(0xFF22A55B),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(Icons.check_rounded,
                                  size: 13, color: Colors.white),
                            ),
                            '$done ${ru ? 'завершено' : 'tugallandi'}',
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),

              // Och varaq: mavzular ro'yxati
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color: AppPalette.sheet,
                    borderRadius:
                        const BorderRadius.vertical(top: Radius.circular(28)),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: isLoading
                      ? _buildLoadingView(locale)
                      : errorType != null
                          ? _buildErrorView(locale)
                          : _buildTopicsList(locale),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _headerChip(Widget leading, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          leading,
          const SizedBox(width: 8),
          Text(
            text,
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoadingView(String? locale) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const CircularProgressIndicator(color: AppPalette.accent),
          const SizedBox(height: 16),
          Text(
            ChapterTopicsTranslations.t('topicsLoading', locale),
            style: const TextStyle(fontSize: 15, color: AppPalette.muted),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorView(String? locale) {
    final errorMessage = ChapterTopicsTranslations.t('checkInternet', locale);

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 76,
              height: 76,
              decoration: BoxDecoration(
                color: AppPalette.midnight,
                borderRadius: BorderRadius.circular(24),
                border: Border.fromBorderSide(AppPalette.darkTileSide),
              ),
              child: const Icon(CupertinoIcons.wifi_slash,
                  size: 34, color: AppPalette.accent),
            ),
            const SizedBox(height: 22),
            Text(
              errorMessage,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: AppPalette.text,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              ChapterTopicsTranslations.t('pleaseRetry', locale),
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 15, color: AppPalette.muted),
            ),
            const SizedBox(height: 28),
            Material(
              color: AppPalette.text,
              shape: const StadiumBorder(),
              child: InkWell(
                customBorder: const StadiumBorder(),
                onTap: fetchTopics,
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 30, vertical: 14),
                  child: Text(
                    ChapterTopicsTranslations.t('reload', locale),
                    style: TextStyle(
                      fontSize: 15,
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
    );
  }

  Widget _buildTopicsList(String? locale) {
    if (topics.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 76,
              height: 76,
              decoration: BoxDecoration(
                color: AppPalette.iconBg,
                borderRadius: BorderRadius.circular(24),
              ),
              child: const Icon(Icons.menu_book_rounded,
                  size: 34, color: AppPalette.muted),
            ),
            const SizedBox(height: 22),
            Text(
              ChapterTopicsTranslations.t('topicsNotFound', locale),
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: AppPalette.text,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              ChapterTopicsTranslations.t('noTopicsYet', locale),
              style: const TextStyle(fontSize: 15, color: AppPalette.muted),
            ),
          ],
        ),
      );
    }

    final bottomInset = MediaQuery.of(context).viewPadding.bottom;
    return ListView.separated(
      controller: widget.scrollController,
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.fromLTRB(16, 18, 16, 20 + bottomInset),
      itemCount: topics.length,
      separatorBuilder: (context, index) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        return _TopicCard(topic: topics[index], locale: locale);
      },
    );
  }
}

class _TopicCard extends StatefulWidget {
  final TopicModel topic;
  final String? locale;

  const _TopicCard({
    required this.topic,
    this.locale,
  });

  @override
  State<_TopicCard> createState() => _TopicCardState();
}

class _TopicCardState extends State<_TopicCard> {
  bool _isPressed = false;

  /// Mavzu oynasi ochiq turganda karta to'q sariq ramka bilan ajratiladi
  bool _active = false;

  static const _green = Color(0xFF22A55B);
  static const _red = Color(0xFFE5484D);

  bool get _ru => widget.locale == 'ru';
  bool get _started => widget.topic.score > 0;

  Color get _scoreColor {
    final score = widget.topic.score;
    if (score >= 80) return _green;
    if (score >= 50) return AppPalette.accent;
    return _red;
  }

  String get _scoreText {
    final score = widget.topic.score;
    return score == score.roundToDouble()
        ? '${score.round()}%'
        : '${score.toStringAsFixed(1)}%';
  }

  @override
  Widget build(BuildContext context) {
    final topic = widget.topic;
    final topicName = _ru ? topic.nameRu : topic.nameUz;
    final locked = topic.isLocked;

    return GestureDetector(
      onTapDown: (_) => setState(() => _isPressed = true),
      onTapUp: (_) {
        setState(() => _isPressed = false);
        _showTopicDetails();
      },
      onTapCancel: () => setState(() => _isPressed = false),
      child: AnimatedScale(
        scale: _isPressed ? 0.97 : 1.0,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppPalette.surface,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: _active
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
          child: Row(
            children: [
              // Holat ikonkasi: boshlangan — qora, yangi/yopiq — och kulrang
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: _started && !locked
                      ? AppPalette.midnight
                      : AppPalette.iconBg,
                  borderRadius: BorderRadius.circular(15),
                  border: _started && !locked
                      ? Border.fromBorderSide(AppPalette.darkTileSide)
                      : null,
                ),
                child: Icon(
                  locked ? Icons.lock_rounded : Icons.menu_book_rounded,
                  size: 24,
                  color: _started && !locked
                      ? AppPalette.accent
                      : AppPalette.muted,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      topicName,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        height: 1.25,
                        color: locked ? AppPalette.muted : AppPalette.text,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        if (_started) ...[
                          Icon(Icons.check_circle_rounded,
                              size: 15, color: _scoreColor),
                          const SizedBox(width: 4),
                          Text(
                            _scoreText,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: _scoreColor,
                            ),
                          ),
                          const SizedBox(width: 10),
                        ],
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: (topic.score / 100).clamp(0.0, 1.0),
                              minHeight: 5,
                              backgroundColor: AppPalette.track,
                              valueColor: AlwaysStoppedAnimation(_scoreColor),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: locked ? AppPalette.iconBg : AppPalette.text,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.arrow_forward_rounded,
                  size: 18,
                  color: locked ? AppPalette.muted : AppPalette.onText,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showTopicDetails() async {
    final topicName = _ru ? widget.topic.nameRu : widget.topic.nameUz;
    final videoUrl = _ru ? widget.topic.videoUrlRu : widget.topic.videoUrlUz;

    if (widget.topic.isLocked) {
      // Mavzular faqat obuna sababli yopiladi (demo darslardan tashqari) — tarif oynasi ochiladi
      Navigator.of(context, rootNavigator: true).push(
        MaterialPageRoute(builder: (_) => const TarifRejasiScreen()),
      );
      return;
    }

    HapticFeedback.selectionClick();
    setState(() => _active = true);
    await showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.45),
      builder: (sheetContext) =>
          _topicActionSheet(sheetContext, topicName, videoUrl),
    );
    if (mounted) setState(() => _active = false);
  }

  Widget _topicActionSheet(
      BuildContext sheetContext, String topicName, String videoUrl) {
    final locale = widget.locale;
    final bottomInset = MediaQuery.of(sheetContext).viewPadding.bottom;

    return Container(
      padding: EdgeInsets.fromLTRB(18, 10, 18, 18 + bottomInset),
      decoration: BoxDecoration(
        color: AppPalette.sheet,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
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
          const SizedBox(height: 20),
          // Mavzu sarlavhasi va natija
          Row(
            children: [
              Container(
                width: 62,
                height: 62,
                decoration: BoxDecoration(
                  color: AppPalette.midnight,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.fromBorderSide(AppPalette.darkTileSide),
                ),
                child: const Icon(Icons.menu_book_rounded,
                    size: 30, color: AppPalette.accent),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      topicName,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        height: 1.2,
                        letterSpacing: -0.3,
                        color: AppPalette.text,
                      ),
                    ),
                    if (_started) ...[
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 5),
                        decoration: BoxDecoration(
                          color: AppPalette.accent,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          '${ChapterTopicsTranslations.t('score', locale)}: $_scoreText',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          _actionCard(
            primary: true,
            icon: Icons.edit_rounded,
            title: _started
                ? ChapterTopicsTranslations.t('continue', locale)
                : ChapterTopicsTranslations.t('examples', locale),
            subtitle: _ru ? 'Решать упражнения' : 'Mashqlarni yechish',
            onTap: () {
              Navigator.pushNamed(
                mainRootNavigatorKey.currentContext!,
                Routes.questions,
                arguments: QuestionPageArguments(
                  topic: widget.topic,
                  isDiagnostic: false,
                  taskName: topicName,
                ),
              );
            },
          ),
          if (videoUrl.isNotEmpty) ...[
            const SizedBox(height: 10),
            _actionCard(
              primary: false,
              icon: Icons.play_arrow_rounded,
              title: ChapterTopicsTranslations.t('watchVideo', locale),
              subtitle: _ru ? 'Смотреть урок' : 'Darsni tomosha qilish',
              onTap: () {
                Navigator.of(sheetContext).push(
                  MaterialPageRoute(
                    fullscreenDialog: true,
                    builder: (context) => YoutubeVideoDialog(
                      youtubeUrl: videoUrl,
                    ),
                  ),
                );
              },
            ),
          ],
          const SizedBox(height: 18),
          SizedBox(
            height: 54,
            child: Material(
              color: AppPalette.iconBg,
              shape: const StadiumBorder(),
              child: InkWell(
                customBorder: const StadiumBorder(),
                onTap: () => Navigator.pop(sheetContext),
                child: Center(
                  child: Text(
                    ChapterTopicsTranslations.t('close', locale),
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
  }

  /// Katta harakat kartasi: asosiysi — qora, ikkinchisi — oq
  Widget _actionCard({
    required bool primary,
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    final bg = primary ? AppPalette.midnight : AppPalette.surface;
    final titleColor = primary ? Colors.white : AppPalette.text;
    final subColor =
        primary ? Colors.white.withValues(alpha: 0.55) : AppPalette.muted;

    return Material(
      color: bg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: primary
            ? AppPalette.darkTileSide
            : BorderSide(color: AppPalette.hairline),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {
          HapticFeedback.lightImpact();
          onTap();
        },
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 14, 18, 14),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: primary
                      ? Colors.white.withValues(alpha: 0.08)
                      : AppPalette.midnight,
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Icon(icon, size: 26, color: AppPalette.accent),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 17.5,
                        fontWeight: FontWeight.w900,
                        color: titleColor,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w500,
                        color: subColor,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.arrow_forward_rounded, size: 24, color: titleColor),
            ],
          ),
        ),
      ),
    );
  }
}

class QuestionPageArguments {
  final TopicModel? topic;
  final bool isDiagnostic;
  final String? taskName;
  final String? subjectId;

  QuestionPageArguments({
    required this.topic,
    required this.isDiagnostic,
    required this.taskName,
    this.subjectId,
  });
}