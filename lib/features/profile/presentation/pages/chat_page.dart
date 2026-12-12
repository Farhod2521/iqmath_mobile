import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:my_flutter_template/constants/constants.dart';
import 'package:my_flutter_template/core/app_bloc/app_bloc.dart';
import 'package:my_flutter_template/core/local_source/local_source.dart';
import 'package:my_flutter_template/core/theme/app_palette.dart';
import 'package:my_flutter_template/injector_container.dart';

import 'chat_detail_page.dart';

const Color _kAccent = AppPalette.accent;
const Color _kMidnight = AppPalette.midnight;
const Color _kMuted = AppPalette.muted;

/// Chat sahifalari matnlari (uz / ru).
String chatText(String locale, String key) {
  const uz = {
    'title': 'Chat',
    'subtitle': 'Ustozingizga yozing — savollaringizga javob oling',
    'newQuestion': 'Savol yozish',
    'newQuestionSub': 'Ustozingizga savol yuboring va tez javob oling',
    'search': 'Ism yoki xabar...',
    'notFound': 'Hech narsa topilmadi',
    'chats': 'Suhbatlar',
    'emptyTitle': "Hali suhbat yo'q",
    'emptySub': "Mavzu tushunarsiz bo'lsa yoki masala chiqmasa, "
        'ustozga yozing. Javob shu yerga keladi.',
    'loadFailed': 'Yuklanmadi',
    'loadFailedSub': "Internetni tekshirib, qayta urinib ko'ring",
    'retry': 'Qayta urinish',
    'yesterday': 'Kecha',
    'today': 'Bugun',
    'noMessages': "Xabar yo'q",
    'teacher': 'Ustoz',
    'support': "Qo'llab-quvvatlash",
    'online': 'Odatda tez javob beradi',
    'hint': 'Xabar yozing...',
    'sendError': "Xabar yuborilmadi. Qayta urinib ko'ring",
    'startTitle': 'Savolingizni yozing',
    'startSub': 'Ustoz tez orada javob beradi. '
        "Mavzu nomi va masalani aniq yozsangiz, javob tezroq bo'ladi.",
    'testResult': 'Test natijasi',
    'score': 'Ball',
    'correct': "To'g'ri javoblar",
    'openLink': "Natijani ko'rish",
    'file': 'Fayl',
  };
  const ru = {
    'title': 'Чат',
    'subtitle': 'Пишите учителю — получайте ответы на вопросы',
    'newQuestion': 'Задать вопрос',
    'newQuestionSub': 'Отправьте вопрос учителю и получите быстрый ответ',
    'search': 'Имя или сообщение...',
    'notFound': 'Ничего не найдено',
    'chats': 'Диалоги',
    'emptyTitle': 'Пока нет диалогов',
    'emptySub': 'Если тема непонятна или задача не решается, '
        'напишите учителю. Ответ придёт сюда.',
    'loadFailed': 'Не загрузилось',
    'loadFailedSub': 'Проверьте интернет и попробуйте снова',
    'retry': 'Повторить',
    'yesterday': 'Вчера',
    'today': 'Сегодня',
    'noMessages': 'Нет сообщений',
    'teacher': 'Учитель',
    'support': 'Поддержка',
    'online': 'Обычно отвечает быстро',
    'hint': 'Напишите сообщение...',
    'sendError': 'Сообщение не отправлено. Попробуйте снова',
    'startTitle': 'Напишите свой вопрос',
    'startSub': 'Учитель скоро ответит. '
        'Укажите тему и задачу — так ответ придёт быстрее.',
    'testResult': 'Результат теста',
    'score': 'Балл',
    'correct': 'Правильные ответы',
    'openLink': 'Смотреть результат',
    'file': 'Файл',
  };
  return (locale == 'ru' ? ru : uz)[key] ?? key;
}

/// Ism-familiyadan bosh harflar (avatar uchun).
String chatInitials(String name) {
  final words =
      name.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
  if (words.isEmpty) return '?';
  if (words.length == 1) return words.first[0].toUpperCase();
  return (words[0][0] + words[1][0]).toUpperCase();
}

// ---------------------------------------------------------------------------
// Suhbatlar ro'yxati
// ---------------------------------------------------------------------------
class ChatPage extends StatefulWidget {
  const ChatPage({super.key});

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  final ChatService _chatService = ChatService();
  final TextEditingController _search = TextEditingController();
  late Future<List<ChatModel>> _chatListFuture;
  bool _searching = false;

  @override
  void initState() {
    super.initState();
    _chatListFuture = _chatService.getChatList();
    _search.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _reload() async {
    final future = _chatService.getChatList();
    setState(() => _chatListFuture = future);
    try {
      await future;
    } catch (_) {}
  }

  Future<void> _openChat({ChatModel? chat, required String locale}) async {
    FocusScope.of(context).unfocus();
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ChatDetailPage(
          chatId: chat?.id,
          userName: chat?.otherUserName.isNotEmpty == true
              ? chat!.otherUserName
              : chatText(locale, 'teacher'),
          otherUserId: chat?.otherUserId,
          currentUserId: null,
        ),
      ),
    );
    if (mounted) _reload();
  }

  void _toggleSearch() {
    setState(() {
      _searching = !_searching;
      if (!_searching) _search.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final locale = context.select<AppBloc, String>(
      (bloc) => bloc.state.appLocale ?? 'uz',
    );
    final topPadding = MediaQuery.of(context).padding.top;
    final bottomPadding = MediaQuery.of(context).padding.bottom;

    return Scaffold(
      backgroundColor: _kMidnight,
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(bottom: 4, right: 2),
        child: _fab(locale),
      ),
      body: Column(
        children: [
          _hero(locale, topPadding),
          Expanded(
            child: Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: AppPalette.sheet,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(28)),
              ),
              clipBehavior: Clip.antiAlias,
              child: FutureBuilder<List<ChatModel>>(
                future: _chatListFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting &&
                      !snapshot.hasData) {
                    return const Center(
                      child: CircularProgressIndicator(
                        valueColor: AlwaysStoppedAnimation(_kAccent),
                      ),
                    );
                  }
                  if (snapshot.hasError) {
                    return _stateView(
                      icon: Icons.wifi_off_rounded,
                      title: chatText(locale, 'loadFailed'),
                      subtitle: chatText(locale, 'loadFailedSub'),
                      buttonLabel: chatText(locale, 'retry'),
                      onPressed: _reload,
                    );
                  }
                  final chats = snapshot.data ?? const <ChatModel>[];
                  if (chats.isEmpty) {
                    return _stateView(
                      icon: Icons.forum_rounded,
                      title: chatText(locale, 'emptyTitle'),
                      subtitle: chatText(locale, 'emptySub'),
                      buttonLabel: chatText(locale, 'newQuestion'),
                      onPressed: () => _openChat(locale: locale),
                    );
                  }

                  final query = _search.text.trim().toLowerCase();
                  final visible = query.isEmpty
                      ? chats
                      : chats
                          .where((c) =>
                              c.otherUserName.toLowerCase().contains(query) ||
                              c.lastMessage.toLowerCase().contains(query))
                          .toList();

                  return RefreshIndicator(
                    color: _kAccent,
                    onRefresh: _reload,
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: EdgeInsets.fromLTRB(
                        16,
                        20,
                        16,
                        100 + bottomPadding,
                      ),
                      children: [
                        _sectionHeader(locale, chats.length),
                        if (_searching) ...[
                          const SizedBox(height: 12),
                          _searchField(locale),
                        ],
                        const SizedBox(height: 14),
                        if (visible.isEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 32),
                            child: Center(
                              child: Text(
                                chatText(locale, 'notFound'),
                                style: const TextStyle(
                                  fontSize: 14,
                                  color: _kMuted,
                                ),
                              ),
                            ),
                          ),
                        for (var i = 0; i < visible.length; i++) ...[
                          if (i > 0) const SizedBox(height: 10),
                          ChatListItem(
                            chat: visible[i],
                            locale: locale,
                            onTap: () =>
                                _openChat(chat: visible[i], locale: locale),
                          ),
                        ],
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Qora hero: yoy, sarlavha va "Savol yozish" kartasi
  // ---------------------------------------------------------------------------
  Widget _hero(String locale, double topPadding) {
    final canPop = Navigator.of(context).canPop();
    return Stack(
      children: [
        const Positioned.fill(
          child: IgnorePointer(
            child: CustomPaint(painter: _HeroArcPainter()),
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(20, topPadding + 10, 20, 26),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                height: 42,
                child: Row(
                  children: [
                    if (canPop)
                      _circleButton(
                        icon: Icons.arrow_back_ios_new_rounded,
                        onTap: () => Navigator.of(context).maybePop(),
                      ),
                    const Spacer(),
                    _circleButton(
                      icon: Icons.refresh_rounded,
                      onTap: _reload,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(18),
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFFFF8A4C), _kAccent],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: _kAccent.withOpacity(0.45),
                          blurRadius: 18,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.chat_bubble_rounded,
                      color: Colors.white,
                      size: 28,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          chatText(locale, 'title'),
                          style: const TextStyle(
                            fontSize: 30,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                            letterSpacing: -0.6,
                            height: 1.1,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          chatText(locale, 'subtitle'),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            height: 1.3,
                            color: Colors.white.withOpacity(0.6),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              _questionCard(locale),
            ],
          ),
        ),
      ],
    );
  }

  /// "Savol yozish" — to'q sariq ramkali karta, o'ngda chat pufakchalari.
  Widget _questionCard(String locale) {
    final radius = BorderRadius.circular(22);
    return Material(
      color: Colors.transparent,
      borderRadius: radius,
      clipBehavior: Clip.antiAlias,
      child: Ink(
        decoration: BoxDecoration(
          borderRadius: radius,
          border: Border.all(color: _kAccent.withOpacity(0.55), width: 1.2),
          gradient: LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: [
              Colors.white.withOpacity(0.05),
              _kAccent.withOpacity(0.22),
            ],
          ),
        ),
        child: InkWell(
          onTap: () => _openChat(locale: locale),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 14, 16),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(10),
                              gradient: const LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [Color(0xFFFF8A4C), _kAccent],
                              ),
                            ),
                            child: const Icon(
                              Icons.edit_rounded,
                              size: 18,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Flexible(
                            child: Text(
                              chatText(locale, 'newQuestion'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                                letterSpacing: -0.4,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        chatText(locale, 'newQuestionSub'),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          height: 1.35,
                          color: Colors.white.withOpacity(0.65),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                const _ChatBubblesArt(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _fab(String locale) {
    return Container(
      width: 64,
      height: 64,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: _kAccent.withOpacity(0.45),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Material(
        color: _kAccent,
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => _openChat(locale: locale),
          child: const Icon(Icons.edit_rounded, size: 26, color: Colors.white),
        ),
      ),
    );
  }

  Widget _sectionHeader(String locale, int count) {
    return Padding(
      padding: const EdgeInsets.only(left: 2),
      child: Row(
        children: [
          Text(
            chatText(locale, 'chats'),
            style: TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.w800,
              color: AppPalette.text,
              letterSpacing: -0.4,
            ),
          ),
          const SizedBox(width: 10),
          Container(
            constraints: const BoxConstraints(minWidth: 28),
            height: 26,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: _kAccent.withOpacity(0.14),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Text(
              '$count',
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: _kAccent,
              ),
            ),
          ),
          const Spacer(),
          Material(
            color: _searching ? _kAccent.withOpacity(0.14) : AppPalette.iconBg,
            shape: const CircleBorder(),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: _toggleSearch,
              child: SizedBox(
                width: 42,
                height: 42,
                child: Icon(
                  _searching ? Icons.close_rounded : Icons.search_rounded,
                  size: 22,
                  color: _searching ? _kAccent : AppPalette.text,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _searchField(String locale) {
    return Container(
      height: 48,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: AppPalette.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppPalette.hairline),
      ),
      child: Row(
        children: [
          const Icon(Icons.search_rounded, size: 20, color: _kMuted),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: _search,
              autofocus: true,
              cursorColor: _kAccent,
              style: TextStyle(fontSize: 15, color: AppPalette.text),
              decoration: InputDecoration(
                isCollapsed: true,
                filled: false,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                hintText: chatText(locale, 'search'),
                hintStyle: const TextStyle(fontSize: 15, color: _kMuted),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _stateView({
    required IconData icon,
    required String title,
    required String subtitle,
    required String buttonLabel,
    required VoidCallback onPressed,
  }) {
    return LayoutBuilder(
      builder: (context, constraints) => RefreshIndicator(
        color: _kAccent,
        onRefresh: _reload,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 88,
                    height: 88,
                    decoration: BoxDecoration(
                      color: _kAccent.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(28),
                    ),
                    child: Icon(icon, size: 42, color: _kAccent),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: AppPalette.text,
                      letterSpacing: -0.4,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    subtitle,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 14,
                      height: 1.4,
                      color: _kMuted,
                    ),
                  ),
                  const SizedBox(height: 22),
                  _accentButton(label: buttonLabel, onTap: onPressed),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _circleButton({required IconData icon, required VoidCallback onTap}) {
    return Material(
      color: Colors.white.withOpacity(0.08),
      shape: const CircleBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          width: 42,
          height: 42,
          child: Icon(icon, size: 18, color: Colors.white),
        ),
      ),
    );
  }

  Widget _accentButton({
    required String label,
    required VoidCallback onTap,
  }) {
    return Material(
      color: _kAccent,
      shape: const StadiumBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 12, 12),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: 12),
              Container(
                width: 26,
                height: 26,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.arrow_forward_rounded,
                  size: 16,
                  color: _kAccent,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Hero'ning o'ng yuqorisidagi yorug' to'q sariq yoy.
class _HeroArcPainter extends CustomPainter {
  const _HeroArcPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final radius = size.width * 0.62;
    final center = Offset(size.width + radius * 0.18, -radius * 0.42);
    final rect = Rect.fromCircle(center: center, radius: radius);

    // Ichki yorug'lik: markazdan chetga qarab kuchayadi.
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..shader = RadialGradient(
          colors: [
            _kAccent.withOpacity(0.0),
            _kAccent.withOpacity(0.10),
            _kAccent.withOpacity(0.38),
          ],
          stops: const [0.0, 0.72, 1.0],
        ).createShader(rect),
    );
    // Chetidagi yumshoq nur.
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 14
        ..color = _kAccent.withOpacity(0.35)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12),
    );
    // Ingichka yorqin chiziq.
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = const Color(0xFFFF8A4C).withOpacity(0.9),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// "Savol yozish" kartasidagi chat pufakchalari va strelka tugmasi.
class _ChatBubblesArt extends StatelessWidget {
  const _ChatBubblesArt();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 118,
      height: 92,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // Orqadagi o'ng pufakcha
          Positioned(
            left: 60,
            top: 22,
            child: _bubble(
              width: 44,
              height: 38,
              color: const Color(0xFF5A2A12),
            ),
          ),
          // Savol belgili pufakcha
          Positioned(
            left: 0,
            bottom: 8,
            child: _bubble(
              width: 46,
              height: 40,
              color: const Color(0xFF6A3014),
              child: const Text(
                '?',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: _kAccent,
                  height: 1,
                ),
              ),
            ),
          ),
          // Old tomondagi to'q sariq pufakcha (uch nuqta)
          Positioned(
            left: 22,
            top: 0,
            child: Container(
              width: 66,
              height: 46,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFFFF9A5C), _kAccent],
                ),
                boxShadow: [
                  BoxShadow(
                    color: _kAccent.withOpacity(0.55),
                    blurRadius: 18,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < 3; i++)
                    Container(
                      width: 8,
                      height: 8,
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                    ),
                ],
              ),
            ),
          ),
          // Strelka tugmasi
          Positioned(
            right: 0,
            bottom: 0,
            child: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.25),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: const Icon(
                Icons.arrow_forward_rounded,
                size: 22,
                color: _kMidnight,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _bubble({
    required double width,
    required double height,
    required Color color,
    Widget? child,
  }) {
    return Container(
      width: width,
      height: height,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(12),
      ),
      child: child,
    );
  }
}

// ---------------------------------------------------------------------------
// Ro'yxatdagi bitta suhbat kartasi
// ---------------------------------------------------------------------------
class ChatListItem extends StatelessWidget {
  final ChatModel chat;
  final String locale;
  final VoidCallback onTap;

  const ChatListItem({
    super.key,
    required this.chat,
    required this.locale,
    required this.onTap,
  });

  String _formatDate(DateTime? date) {
    if (date == null) return '';
    final local = date.toLocal();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(local.year, local.month, local.day);
    if (day == today) return DateFormat('HH:mm').format(local);
    if (day == today.subtract(const Duration(days: 1))) {
      return chatText(locale, 'yesterday');
    }
    return DateFormat('dd.MM.yy').format(local);
  }

  String get _roleLabel {
    switch (chat.otherUserRole) {
      case 'teacher':
        return chatText(locale, 'teacher');
      case 'admin':
      case 'superadmin':
        return chatText(locale, 'support');
      default:
        return '';
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasUnread = chat.unreadCount > 0;
    final name = chat.otherUserName.isNotEmpty
        ? chat.otherUserName
        : chatText(locale, 'teacher');
    final role = _roleLabel;

    return Material(
      color: AppPalette.surface,
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 14, 8, 14),
          child: Row(
            children: [
              ChatAvatar(
                name: name,
                size: 48,
                highlighted: hasUnread,
                showOnline: true,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Row(
                            children: [
                              Flexible(
                                child: Text(
                                  name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    color: AppPalette.text,
                                  ),
                                ),
                              ),
                              if (role.isNotEmpty) ...[
                                const SizedBox(width: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 1,
                                  ),
                                  decoration: BoxDecoration(
                                    color: _kAccent.withOpacity(0.12),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    role,
                                    style: const TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w700,
                                      color: _kAccent,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          _formatDate(chat.lastMessageAt),
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight:
                                hasUnread ? FontWeight.w700 : FontWeight.w500,
                            color: hasUnread ? _kAccent : _kMuted,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            chat.lastMessage.isNotEmpty
                                ? chat.lastMessage
                                : chatText(locale, 'noMessages'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight:
                                  hasUnread ? FontWeight.w600 : FontWeight.w400,
                              color: hasUnread ? AppPalette.text : _kMuted,
                            ),
                          ),
                        ),
                        if (hasUnread) ...[
                          const SizedBox(width: 8),
                          Container(
                            constraints: const BoxConstraints(minWidth: 22),
                            height: 22,
                            padding: const EdgeInsets.symmetric(horizontal: 6),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: _kAccent,
                              borderRadius: BorderRadius.circular(11),
                            ),
                            child: Text(
                              chat.unreadCount > 99
                                  ? '99+'
                                  : '${chat.unreadCount}',
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 2),
              const Icon(
                Icons.chevron_right_rounded,
                size: 20,
                color: _kMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Bosh harfli dumaloq avatar. [highlighted] — to'q sariq gradient.
class ChatAvatar extends StatelessWidget {
  final String name;
  final double size;
  final bool highlighted;

  /// O'ng pastda yashil nuqta.
  final bool showOnline;

  const ChatAvatar({
    super.key,
    required this.name,
    this.size = 48,
    this.highlighted = false,
    this.showOnline = false,
  });

  @override
  Widget build(BuildContext context) {
    final avatar = _circle();
    if (!showOnline) return avatar;
    final dot = size * 0.26;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        avatar,
        Positioned(
          right: -1,
          bottom: -1,
          child: Container(
            width: dot,
            height: dot,
            decoration: BoxDecoration(
              color: const Color(0xFF22C55E),
              shape: BoxShape.circle,
              border: Border.all(color: AppPalette.surface, width: 2.5),
            ),
          ),
        ),
      ],
    );
  }

  Widget _circle() {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: highlighted ? null : _kMidnight,
        gradient: highlighted
            ? const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFFFF8A4C), _kAccent],
              )
            : null,
        border: AppPalette.isDark && !highlighted
            ? Border.all(color: Colors.white.withOpacity(0.08))
            : null,
      ),
      child: Text(
        chatInitials(name),
        style: TextStyle(
          fontSize: size * 0.36,
          fontWeight: FontWeight.w800,
          color: Colors.white,
          letterSpacing: 0.3,
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Model va servis
// ---------------------------------------------------------------------------
class ChatModel {
  final int id;
  final String chatType;
  final String lastMessage;
  final DateTime? lastMessageAt;
  final String otherUserName;
  final int? otherUserId;
  final String otherUserRole;
  final int unreadCount;

  ChatModel({
    required this.id,
    required this.chatType,
    required this.lastMessage,
    required this.lastMessageAt,
    required this.otherUserName,
    required this.otherUserId,
    required this.otherUserRole,
    required this.unreadCount,
  });

  factory ChatModel.fromJson(Map<String, dynamic> json) {
    return ChatModel(
      id: (json['id'] as num).toInt(),
      chatType: json['chat_type']?.toString() ?? '',
      lastMessage: json['last_message']?.toString() ?? '',
      lastMessageAt: DateTime.tryParse(json['last_message_at']?.toString() ?? ''),
      otherUserName: json['other_user_name']?.toString() ?? '',
      otherUserId: (json['other_user_id'] as num?)?.toInt(),
      otherUserRole: json['other_user_role']?.toString() ?? '',
      unreadCount: (json['unread_count'] as num?)?.toInt() ?? 0,
    );
  }
}

class ChatService {
  static const String baseUrl = '${Constants.baseUrl}/func_chat';

  Future<List<ChatModel>> getChatList() async {
    final response = await http.get(
      Uri.parse('$baseUrl/chat/list/'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': sl<LocalSource>().getAccessToken() ?? '',
      },
    );
    alice.onHttpResponse(response);
    if (response.statusCode != 200) {
      throw Exception('Failed to load chats (${response.statusCode})');
    }
    final list = json.decode(utf8.decode(response.bodyBytes));
    if (list is! List) return const [];
    return list
        .whereType<Map<String, dynamic>>()
        .map(ChatModel.fromJson)
        .toList();
  }
}
