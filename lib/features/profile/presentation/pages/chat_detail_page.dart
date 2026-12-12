import 'dart:async';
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
import 'package:url_launcher/url_launcher.dart';

import 'chat_page.dart' show ChatAvatar, ChatService, chatText;

const Color _kAccent = AppPalette.accent;
const Color _kMidnight = AppPalette.midnight;
const Color _kMuted = AppPalette.muted;

/// Yangi xabarlarni tekshirish oralig'i.
const Duration _kPollInterval = Duration(seconds: 5);

// ---------------------------------------------------------------------------
// Suhbat oynasi
// ---------------------------------------------------------------------------
class ChatDetailPage extends StatefulWidget {
  /// `null` bo'lsa — yangi savol: birinchi xabar qo'llab-quvvatlash
  /// endpointi orqali yuboriladi va suhbat yaratiladi.
  final int? chatId;
  final String userName;

  /// Suhbatdoshning user ID'si (ro'yxatdan keladi). Berilmasa, ro'yxatdan
  /// topiladi — xabar kimniki ekanini aniqlash uchun kerak.
  final int? otherUserId;

  /// Eski chaqiruvlar bilan moslik uchun qoldirilgan (ishlatilmaydi:
  /// LocalSource'dagi ID user ID emas, student ID bo'lishi mumkin).
  final int? currentUserId;

  const ChatDetailPage({
    super.key,
    required this.chatId,
    required this.userName,
    this.otherUserId,
    this.currentUserId,
  });

  @override
  State<ChatDetailPage> createState() => _ChatDetailPageState();
}

class _ChatDetailPageState extends State<ChatDetailPage> {
  final ChatDetailService _service = ChatDetailService();
  final TextEditingController _input = TextEditingController();
  final ScrollController _scroll = ScrollController();

  int? _chatId;
  int? _otherUserId;
  int? _myUserId;

  List<MessageModel> _messages = [];
  bool _loading = false;
  bool _loadFailed = false;
  bool _sending = false;
  bool _closeRequested = false;
  Timer? _poll;

  @override
  void initState() {
    super.initState();
    _chatId = widget.chatId;
    _otherUserId = widget.otherUserId;
    _input.addListener(() => setState(() {}));
    if (_chatId != null) {
      _loading = true;
      _load();
      _resolveOtherUser();
      _startPolling();
    }
  }

  @override
  void dispose() {
    _poll?.cancel();
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _startPolling() {
    _poll?.cancel();
    _poll = Timer.periodic(_kPollInterval, (_) => _load(silent: true));
  }

  /// Suhbatdosh ID'si berilmagan bo'lsa (masalan, FAQ'dan ochilganda),
  /// suhbatlar ro'yxatidan topamiz.
  Future<void> _resolveOtherUser() async {
    if (_otherUserId != null || _chatId == null) return;
    try {
      final chats = await ChatService().getChatList();
      final match = chats.where((c) => c.id == _chatId);
      if (match.isNotEmpty && mounted) {
        setState(() => _otherUserId = match.first.otherUserId);
      }
    } catch (_) {}
  }

  Future<void> _load({bool silent = false}) async {
    final id = _chatId;
    if (id == null) return;
    try {
      final response = await _service.getChatMessages(id);
      if (!mounted) return;
      final changed = response.messages.length != _messages.length ||
          (response.messages.isNotEmpty &&
              _messages.isNotEmpty &&
              response.messages.last.id != _messages.last.id);
      if (changed || !silent || _loading || _loadFailed) {
        setState(() {
          _messages = response.messages;
          _closeRequested = response.teacherCloseRequest;
          _loading = false;
          _loadFailed = false;
        });
      }
    } catch (_) {
      if (!mounted || silent) return;
      setState(() {
        _loading = false;
        _loadFailed = _messages.isEmpty;
      });
    }
  }

  bool _isMine(MessageModel m) {
    if (_myUserId != null) return m.senderId == _myUserId;
    if (_otherUserId != null) return m.senderId != _otherUserId;
    return false;
  }

  Future<void> _send(String locale) async {
    final text = _input.text.trim();
    if (text.isEmpty || _sending) return;
    setState(() => _sending = true);

    try {
      MessageModel? sent;
      if (_chatId == null) {
        final result = await _service.sendSupportMessage(text);
        _chatId = result.conversationId;
        sent = result.message;
        _startPolling();
      } else {
        sent = await _service.sendMessage(_chatId!, text);
      }
      if (!mounted) return;
      _input.clear();
      setState(() {
        if (sent != null) {
          _myUserId ??= sent.senderId;
          if (!_messages.any((m) => m.id == sent!.id)) {
            _messages = [..._messages, sent];
          }
        }
      });
      _scrollToBottom();
      _load(silent: true);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: _kMidnight,
          content: Text(chatText(locale, 'sendError')),
        ),
      );
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  void _scrollToBottom() {
    if (!_scroll.hasClients) return;
    _scroll.animateTo(
      0,
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final locale = context.select<AppBloc, String>(
      (bloc) => bloc.state.appLocale ?? 'uz',
    );

    return Scaffold(
      backgroundColor: AppPalette.sheet,
      body: Column(
        children: [
          _header(locale),
          Expanded(child: _body(locale)),
          if (_closeRequested) _closeBanner(locale),
          _inputBar(locale),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Qora sarlavha
  // ---------------------------------------------------------------------------
  Widget _header(String locale) {
    final top = MediaQuery.of(context).padding.top;
    return Container(
      decoration: const BoxDecoration(
        color: _kMidnight,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(24)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Positioned(
            right: -50,
            top: -60,
            child: IgnorePointer(
              child: Container(
                width: 180,
                height: 180,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      _kAccent.withOpacity(0.32),
                      _kAccent.withOpacity(0),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(14, top + 8, 16, 16),
            child: Row(
              children: [
                Material(
                  color: Colors.white.withOpacity(0.08),
                  shape: const CircleBorder(),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () => Navigator.of(context).maybePop(),
                    child: const SizedBox(
                      width: 42,
                      height: 42,
                      child: Icon(
                        Icons.arrow_back_ios_new_rounded,
                        size: 18,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    ChatAvatar(
                      name: widget.userName,
                      size: 44,
                      highlighted: true,
                    ),
                    Positioned(
                      right: -1,
                      bottom: -1,
                      child: Container(
                        width: 13,
                        height: 13,
                        decoration: BoxDecoration(
                          color: const Color(0xFF22C55E),
                          shape: BoxShape.circle,
                          border: Border.all(color: _kMidnight, width: 2.5),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.userName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                          letterSpacing: -0.3,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        chatText(locale, 'online'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.5,
                          color: Colors.white.withOpacity(0.6),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Xabarlar
  // ---------------------------------------------------------------------------
  Widget _body(String locale) {
    if (_loading) {
      return const Center(
        child: CircularProgressIndicator(
          valueColor: AlwaysStoppedAnimation(_kAccent),
        ),
      );
    }
    if (_loadFailed) {
      return _centerInfo(
        icon: Icons.wifi_off_rounded,
        title: chatText(locale, 'loadFailed'),
        subtitle: chatText(locale, 'loadFailedSub'),
        action: TextButton(
          onPressed: () {
            setState(() => _loading = true);
            _load();
          },
          child: Text(
            chatText(locale, 'retry'),
            style: const TextStyle(
              color: _kAccent,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      );
    }
    if (_messages.isEmpty) {
      return _centerInfo(
        icon: Icons.waving_hand_rounded,
        title: chatText(locale, 'startTitle'),
        subtitle: chatText(locale, 'startSub'),
      );
    }

    // Kun bo'yicha ajratib, eng yangisi pastda bo'lishi uchun teskari ro'yxat.
    final items = <Object>[];
    DateTime? lastDay;
    for (final m in _messages) {
      final local = m.createdAt.toLocal();
      final day = DateTime(local.year, local.month, local.day);
      if (lastDay != day) {
        items.add(day);
        lastDay = day;
      }
      items.add(m);
    }
    final reversed = items.reversed.toList();

    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: ListView.builder(
        controller: _scroll,
        reverse: true,
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        itemCount: reversed.length,
        itemBuilder: (context, index) {
          final item = reversed[index];
          if (item is DateTime) return _dayChip(item, locale);
          final m = item as MessageModel;
          // Teskari ro'yxatda "keyingi" element — ekranda yuqoridagisi.
          final above = index + 1 < reversed.length ? reversed[index + 1] : null;
          final sameSenderAbove = above is MessageModel &&
              above.senderId == m.senderId &&
              above.messageType != 'system';
          return Padding(
            padding: EdgeInsets.only(top: sameSenderAbove ? 3 : 10),
            child: MessageBubble(
              message: m,
              isMyMessage: _isMine(m),
              locale: locale,
            ),
          );
        },
      ),
    );
  }

  Widget _dayChip(DateTime day, String locale) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final String label;
    if (day == today) {
      label = chatText(locale, 'today');
    } else if (day == today.subtract(const Duration(days: 1))) {
      label = chatText(locale, 'yesterday');
    } else {
      label = DateFormat('dd.MM.yyyy').format(day);
    }
    return Padding(
      padding: const EdgeInsets.only(top: 14, bottom: 4),
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(
            color: AppPalette.iconBg,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: _kMuted,
            ),
          ),
        ),
      ),
    );
  }

  Widget _centerInfo({
    required IconData icon,
    required String title,
    required String subtitle,
    Widget? action,
  }) {
    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      behavior: HitTestBehavior.opaque,
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 36, vertical: 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 76,
                height: 76,
                decoration: BoxDecoration(
                  color: _kAccent.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Icon(icon, size: 36, color: _kAccent),
              ),
              const SizedBox(height: 16),
              Text(
                title,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppPalette.text,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13.5,
                  height: 1.4,
                  color: _kMuted,
                ),
              ),
              if (action != null) ...[const SizedBox(height: 8), action],
            ],
          ),
        ),
      ),
    );
  }

  Widget _closeBanner(String locale) {
    final text = locale == 'ru'
        ? 'Учитель предложил завершить диалог. Если остались вопросы — просто напишите.'
        : "Ustoz suhbatni yakunlashni taklif qildi. Savolingiz qolgan bo'lsa, yozavering.";
    return Container(
      margin: const EdgeInsets.fromLTRB(14, 0, 14, 8),
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: _kAccent.withOpacity(0.10),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _kAccent.withOpacity(0.25)),
      ),
      child: Row(
        children: [
          const Icon(Icons.info_outline_rounded, size: 18, color: _kAccent),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 12.5,
                height: 1.35,
                color: AppPalette.text,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Xabar yozish paneli
  // ---------------------------------------------------------------------------
  Widget _inputBar(String locale) {
    final canSend = _input.text.trim().isNotEmpty && !_sending;
    final bottom = MediaQuery.of(context).padding.bottom;
    return Container(
      padding: EdgeInsets.fromLTRB(12, 10, 12, 10 + bottom),
      decoration: BoxDecoration(
        color: AppPalette.surface,
        border: Border(top: BorderSide(color: AppPalette.hairline)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Container(
              constraints: const BoxConstraints(minHeight: 48),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: AppPalette.iconBg,
                borderRadius: BorderRadius.circular(24),
              ),
              alignment: Alignment.centerLeft,
              child: TextField(
                controller: _input,
                minLines: 1,
                maxLines: 5,
                textCapitalization: TextCapitalization.sentences,
                cursorColor: _kAccent,
                style: TextStyle(fontSize: 15, color: AppPalette.text),
                decoration: InputDecoration(
                  isCollapsed: true,
                  filled: false,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(vertical: 14),
                  border: InputBorder.none,
                  hintText: chatText(locale, 'hint'),
                  hintStyle: const TextStyle(fontSize: 15, color: _kMuted),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: canSend || _sending ? _kAccent : AppPalette.track,
              boxShadow: canSend
                  ? [
                      BoxShadow(
                        color: _kAccent.withOpacity(0.4),
                        blurRadius: 14,
                        offset: const Offset(0, 4),
                      ),
                    ]
                  : null,
            ),
            child: Material(
              type: MaterialType.transparency,
              shape: const CircleBorder(),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: canSend ? () => _send(locale) : null,
                child: Center(
                  child: _sending
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.2,
                            color: Colors.white,
                          ),
                        )
                      : Icon(
                          Icons.arrow_upward_rounded,
                          size: 22,
                          color: canSend ? Colors.white : _kMuted,
                        ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Xabar pufakchasi
// ---------------------------------------------------------------------------
class MessageBubble extends StatelessWidget {
  final MessageModel message;
  final bool isMyMessage;
  final String locale;

  const MessageBubble({
    super.key,
    required this.message,
    required this.isMyMessage,
    this.locale = 'uz',
  });

  Future<void> _open(String url) async {
    final uri = Uri.tryParse(url);
    if (uri != null && await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (message.messageType == 'system') {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 4),
        child: Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: AppPalette.iconBg,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              message.text,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12.5, color: _kMuted),
            ),
          ),
        ),
      );
    }

    final mine = isMyMessage;
    final fg = mine ? Colors.white : AppPalette.text;
    final subFg = mine ? Colors.white.withOpacity(0.75) : _kMuted;
    final innerBg =
        mine ? Colors.white.withOpacity(0.16) : AppPalette.iconBg;
    final maxWidth = MediaQuery.of(context).size.width * 0.78;
    final result = message.independentData?['result'];

    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: IntrinsicWidth(
          child: Container(
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
          decoration: BoxDecoration(
            color: mine ? _kAccent : AppPalette.surface,
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(18),
              topRight: const Radius.circular(18),
              bottomLeft: Radius.circular(mine ? 18 : 6),
              bottomRight: Radius.circular(mine ? 6 : 18),
            ),
            border: mine ? null : Border.all(color: AppPalette.hairline),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if ((message.replyToText ?? '').isNotEmpty) ...[
                Container(
                  padding: const EdgeInsets.fromLTRB(8, 6, 8, 6),
                  decoration: BoxDecoration(
                    color: innerBg,
                    borderRadius: BorderRadius.circular(10),
                    border: Border(
                      left: BorderSide(
                        color: mine ? Colors.white : _kAccent,
                        width: 3,
                      ),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if ((message.replyToSender ?? '').isNotEmpty)
                        Text(
                          message.replyToSender!,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: mine ? Colors.white : _kAccent,
                          ),
                        ),
                      Text(
                        message.replyToText!,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 12.5, color: subFg),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
              ],
              if (message.text.isNotEmpty)
                Text(
                  message.text,
                  style: TextStyle(fontSize: 15, height: 1.35, color: fg),
                ),
              if ((message.file ?? '').isNotEmpty) ...[
                const SizedBox(height: 6),
                _chip(
                  icon: Icons.attach_file_rounded,
                  label: chatText(locale, 'file'),
                  background: innerBg,
                  foreground: fg,
                  onTap: () => _open(message.file!),
                ),
              ],
              if ((message.url ?? '').isNotEmpty) ...[
                const SizedBox(height: 6),
                _chip(
                  icon: Icons.open_in_new_rounded,
                  label: chatText(locale, 'openLink'),
                  background: innerBg,
                  foreground: mine ? Colors.white : _kAccent,
                  onTap: () => _open(message.url!),
                ),
              ],
              if (result is Map) ...[
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: innerBg,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.insights_rounded,
                            size: 16,
                            color: mine ? Colors.white : _kAccent,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            chatText(locale, 'testResult'),
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: fg,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${chatText(locale, 'score')}: ${result['score'] ?? 0}%',
                        style: TextStyle(fontSize: 12.5, color: fg),
                      ),
                      Text(
                        '${chatText(locale, 'correct')}: '
                        '${result['correct_answers'] ?? 0}/${result['total_answers'] ?? 0}',
                        style: TextStyle(fontSize: 12.5, color: fg),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 4),
              Align(
                alignment: Alignment.bottomRight,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      DateFormat('HH:mm').format(message.createdAt.toLocal()),
                      style: TextStyle(fontSize: 11, color: subFg),
                    ),
                    if (mine) ...[
                      const SizedBox(width: 4),
                      Icon(
                        message.isRead
                            ? Icons.done_all_rounded
                            : Icons.done_rounded,
                        size: 14,
                        color: subFg,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
        ),
      ),
    );
  }

  Widget _chip({
    required IconData icon,
    required String label,
    required Color background,
    required Color foreground,
    required VoidCallback onTap,
  }) {
    return Material(
      color: background,
      borderRadius: BorderRadius.circular(10),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 15, color: foreground),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: foreground,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Modellar
// ---------------------------------------------------------------------------
class MessageModel {
  final int id;
  final int? conversation;
  final int? senderId;
  final String senderName;
  final String messageType; // text, system
  final String text;
  final String? url;
  final String? file;
  final int? replyTo;
  final String? replyToText;
  final String? replyToSender;
  final bool isEdited;
  final bool isDeleted;
  final DateTime createdAt;
  final bool isRead;
  final String? independent;
  final Map<String, dynamic>? independentData;

  MessageModel({
    required this.id,
    required this.conversation,
    required this.senderId,
    required this.senderName,
    required this.messageType,
    required this.text,
    this.url,
    this.file,
    this.replyTo,
    this.replyToText,
    this.replyToSender,
    required this.isEdited,
    required this.isDeleted,
    required this.createdAt,
    required this.isRead,
    this.independent,
    this.independentData,
  });

  factory MessageModel.fromJson(Map<String, dynamic> json) {
    int? toInt(dynamic v) => v is num ? v.toInt() : int.tryParse('$v');
    return MessageModel(
      id: toInt(json['id']) ?? 0,
      conversation: toInt(json['conversation']),
      senderId: toInt(json['sender_id']),
      senderName: json['sender_name']?.toString() ?? '',
      messageType: json['message_type']?.toString() ?? 'text',
      text: json['text']?.toString() ?? '',
      url: json['url']?.toString(),
      file: json['file']?.toString(),
      replyTo: toInt(json['reply_to']),
      replyToText: json['reply_to_text']?.toString(),
      replyToSender: json['reply_to_sender']?.toString(),
      isEdited: json['is_edited'] == true,
      isDeleted: json['is_deleted'] == true,
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? '') ??
          DateTime.now(),
      isRead: json['is_read'] == true,
      independent: json['independent']?.toString(),
      independentData: json['independent_data'] is Map<String, dynamic>
          ? json['independent_data'] as Map<String, dynamic>
          : null,
    );
  }
}

class ChatResponse {
  final int conversationId;
  final List<MessageModel> messages;
  final bool teacherCloseRequest;

  ChatResponse({
    required this.conversationId,
    required this.messages,
    this.teacherCloseRequest = false,
  });

  factory ChatResponse.fromJson(Map<String, dynamic> json) {
    return ChatResponse(
      conversationId: (json['conversation_id'] as num?)?.toInt() ?? 0,
      messages: (json['messages'] as List? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(MessageModel.fromJson)
          .toList(),
      teacherCloseRequest: json['teacher_close_request'] == true,
    );
  }
}

class SupportSendResult {
  final int conversationId;
  final MessageModel? message;

  const SupportSendResult(this.conversationId, this.message);
}

// ---------------------------------------------------------------------------
// Servis
// ---------------------------------------------------------------------------
class ChatDetailService {
  static const String baseUrl = '${Constants.baseUrl}/func_chat';

  Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        'Authorization': sl<LocalSource>().getAccessToken() ?? '',
      };

  Future<ChatResponse> getChatMessages(int chatId) async {
    final response = await http.get(
      Uri.parse('$baseUrl/chat/$chatId/messages/'),
      headers: _headers,
    );
    alice.onHttpResponse(response);
    if (response.statusCode != 200) {
      throw Exception('Failed to load messages (${response.statusCode})');
    }
    return ChatResponse.fromJson(
      json.decode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>,
    );
  }

  /// Mavjud suhbatga xabar yuborish. Yuborilgan xabarni qaytaradi.
  Future<MessageModel?> sendMessage(int chatId, String text) async {
    final response = await http.post(
      Uri.parse('$baseUrl/chat/$chatId/send/'),
      headers: _headers,
      body: json.encode({'text': text, 'message_type': 'text'}),
    );
    alice.onHttpResponse(response);
    if (response.statusCode != 200 && response.statusCode != 201) {
      throw Exception('Send failed (${response.statusCode})');
    }
    final body = json.decode(utf8.decode(response.bodyBytes));
    return body is Map<String, dynamic> ? MessageModel.fromJson(body) : null;
  }

  /// Yangi savol: ustoz/qo'llab-quvvatlash bilan suhbatni ochadi
  /// (mavjud bo'lsa, o'shanga yozadi).
  Future<SupportSendResult> sendSupportMessage(String text) async {
    final response = await http.post(
      Uri.parse('$baseUrl/chat/student-support/send/'),
      headers: _headers,
      body: json.encode({'text': text}),
    );
    alice.onHttpResponse(response);
    final body = json.decode(utf8.decode(response.bodyBytes));
    if ((response.statusCode != 200 && response.statusCode != 201) ||
        body is! Map<String, dynamic>) {
      throw Exception('Support send failed (${response.statusCode})');
    }
    final conversationId = (body['conversation']?['id'] as num?)?.toInt();
    if (conversationId == null) throw Exception('No conversation id');
    final message = body['message'] is Map<String, dynamic>
        ? MessageModel.fromJson(body['message'] as Map<String, dynamic>)
        : null;
    return SupportSendResult(conversationId, message);
  }
}
