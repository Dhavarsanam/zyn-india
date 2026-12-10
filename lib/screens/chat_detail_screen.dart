import 'package:flutter/material.dart';

import '../models/chat.dart';
import '../services/launcher.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../utils/format.dart';
import '../widgets/car_image.dart';
import '../widgets/common.dart';
import '../l10n/tr.dart';

class ChatDetailScreen extends StatefulWidget {
  const ChatDetailScreen({super.key, required this.conversation});

  final Conversation conversation;

  @override
  State<ChatDetailScreen> createState() => _ChatDetailScreenState();
}

class _ChatDetailScreenState extends State<ChatDetailScreen> {
  final _ctrl = TextEditingController();

  static const _buyerReplies = [
    'Is it available?',
    'What is the final price?',
    'When can I see the car?',
    'Please share more photos',
    'Is the price negotiable?',
  ];

  static const _phoneReplies = [
    'Is it available?',
    'What is the final price?',
    'Any scratches or repairs?',
    'Is the bill available?',
    'Where can we meet?',
  ];

  static const _landReplies = [
    'Is it available?',
    'What is the final price?',
    'Is the patta clear?',
    'Is it DTCP approved?',
    'Can I visit the site?',
  ];

  List<String> get _replies => conv.car.isLand
      ? _landReplies
      : conv.car.isGadget
      ? _phoneReplies
      : _buyerReplies;

  Conversation get conv => widget.conversation;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _send(String text) {
    text = text.trim();
    if (text.isEmpty) return;
    AppScope.read(context).sendMessage(conv, text);
    _ctrl.clear();
  }

  Future<void> _menu(String action) async {
    final state = AppScope.read(context);
    switch (action) {
      case 'whatsapp':
        final ok = await Launcher.whatsApp(
          conv.car.sellerPhone!,
          tr('Hi, I saw your {car} on ZYN. Is it available?', {
            'car': conv.car.title,
          }),
        );
        if (!ok && mounted) showSnack(context, tr('Could not open WhatsApp'));
      case 'block':
        final ok = await confirm(
          context,
          title: tr('Block {name}?', {'name': conv.otherName}),
          message: tr(
            'This chat and their ads will be hidden. You can unblock them from Settings.',
          ),
          action: tr('Block'),
        );
        if (!ok || !mounted) return;
        state.blockSeller(conv.otherId, conv.otherName);
        Navigator.pop(context);
      case 'delete':
        final ok = await confirm(
          context,
          title: tr('Delete chat?'),
          message: tr('All messages in this chat will be deleted.'),
          action: tr('Delete'),
        );
        if (!ok || !mounted) return;
        state.deleteConversation(conv);
        Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final messages = conv.messages.reversed.toList();
    final hasPhone =
        conv.car.sellerPhone != null && state.canSeePhone(conv.car);

    if (conv.unread > 0) {
      WidgetsBinding.instance.addPostFrameCallback((_) => state.markRead(conv));
    }

    return Scaffold(
      backgroundColor: ZColors.page,
      appBar: AppBar(
        titleSpacing: 0,
        title: Row(
          children: [
            UserAvatar(name: conv.otherName, radius: 18),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    conv.otherName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 16),
                  ),
                  Text(
                    tr(conv.car.sellerType),
                    style: TextStyle(
                      fontSize: 11,
                      color: ZColors.muted,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          if (state.canSeePhone(conv.car))
            IconButton(
              tooltip: tr('Call'),
              icon: Icon(
                Icons.call_outlined,
                color: tintOr(Icons.call_outlined, ZColors.primary),
              ),
              onPressed: () => callSeller(context, conv.car),
            ),
          PopupMenuButton<String>(
            onSelected: _menu,
            itemBuilder: (_) => [
              if (hasPhone)
                PopupMenuItem(
                  value: 'whatsapp',
                  child: Text(tr('Message on WhatsApp')),
                ),
              PopupMenuItem(value: 'block', child: Text(tr('Block user'))),
              PopupMenuItem(value: 'delete', child: Text(tr('Delete chat'))),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          Material(
            color: ZColors.card,
            child: InkWell(
              onTap: () {
                final live = state.carById(conv.car.id);
                if (live == null) {
                  showSnack(context, tr('This ad is no longer available'));
                } else {
                  openCar(context, live);
                }
              },
              child: Container(
                padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
                decoration: BoxDecoration(
                  border: Border(
                    top: BorderSide(color: ZColors.border),
                    bottom: BorderSide(color: ZColors.border),
                  ),
                ),
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: SizedBox(
                        width: 48,
                        height: 48,
                        child: CarImage(car: conv.car),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            conv.car.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          Text(
                            priceText(conv.car),
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              color: ZColors.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right),
                  ],
                ),
              ),
            ),
          ),
          Container(
            width: double.infinity,
            color: ZColors.yellow.withValues(alpha: 0.25),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: Text(
              tr(
                '🛡️  Never pay in advance. Meet in a safe public place and check the car & documents.',
              ),
              style: TextStyle(fontSize: 11),
            ),
          ),
          Expanded(
            child: messages.isEmpty
                ? Center(
                    child: Padding(
                      padding: EdgeInsets.all(32),
                      child: Text(
                        tr('Say hi 👋 and ask the seller about the car.'),
                        textAlign: TextAlign.center,
                        style: TextStyle(color: ZColors.muted),
                      ),
                    ),
                  )
                : ListView.builder(
                    reverse: true,
                    padding: const EdgeInsets.all(12),
                    itemCount: messages.length,
                    itemBuilder: (_, i) => _Bubble(message: messages[i]),
                  ),
          ),
          if (conv.isBuying)
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
              child: Row(
                children: [
                  for (final r in _replies)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ActionChip(
                        label: Text(tr(r)),
                        onPressed: () => _send(tr(r)),
                      ),
                    ),
                ],
              ),
            ),
          Container(
            color: ZColors.card,
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _ctrl,
                        minLines: 1,
                        maxLines: 4,
                        textCapitalization: TextCapitalization.sentences,
                        decoration: InputDecoration(
                          hintText: tr('Type a message'),
                          isDense: true,
                          filled: true,
                          fillColor: ZColors.bg,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(24),
                            borderSide: BorderSide.none,
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(24),
                            borderSide: BorderSide.none,
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(24),
                            borderSide: const BorderSide(color: ZColors.teal),
                          ),
                        ),
                        onSubmitted: _send,
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filled(
                      style: IconButton.styleFrom(
                        backgroundColor: ZColors.accent,
                      ),
                      icon: Icon(Icons.send, color: ZColors.onAccent),
                      onPressed: () => _send(_ctrl.text),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.message});

  final ChatMessage message;

  @override
  Widget build(BuildContext context) {
    final mine = message.mine;
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.75,
        ),
        margin: const EdgeInsets.symmetric(vertical: 3),
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
        decoration: BoxDecoration(
          color: mine ? ZColors.tealLight : ZColors.card,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(12),
            topRight: const Radius.circular(12),
            bottomLeft: Radius.circular(mine ? 12 : 2),
            bottomRight: Radius.circular(mine ? 2 : 12),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 2,
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(message.text, style: const TextStyle(fontSize: 14)),
            const SizedBox(height: 2),
            Text(
              formatTime(message.time),
              style: TextStyle(fontSize: 10, color: ZColors.muted),
            ),
          ],
        ),
      ),
    );
  }
}
