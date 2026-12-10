import 'package:flutter/material.dart';

import '../models/chat.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../utils/format.dart';
import '../widgets/car_image.dart';
import '../widgets/common.dart';
import 'chat_detail_screen.dart';
import '../l10n/tr.dart';

class ChatsScreen extends StatelessWidget {
  const ChatsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: _ChatsAppBar(),
        body: TabBarView(
          children: [
            _ChatList(buying: null),
            _ChatList(buying: true),
            _ChatList(buying: false),
          ],
        ),
      ),
    );
  }
}

class _ChatsAppBar extends StatelessWidget implements PreferredSizeWidget {
  const _ChatsAppBar();

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight + 48);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      title: Text(tr('Chats'), style: tabTitleStyle),
      bottom: SegmentedTabs(
        tabs: [
          Tab(text: tr('ALL')),
          Tab(text: tr('BUYING')),
          Tab(text: tr('SELLING')),
        ],
      ),
    );
  }
}

class _ChatList extends StatelessWidget {
  const _ChatList({required this.buying});

  /// null = all conversations.
  final bool? buying;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final list = state.conversations
        .where((c) => buying == null || c.isBuying == buying)
        .toList();

    if (list.isEmpty) {
      return EmptyState(
        icon: Icons.chat_bubble_outline,
        title: tr('No messages, yet!'),
        message: buying == false
            ? tr(
                'Buyers can call or WhatsApp you when your phone number is shown on your ads.',
              )
            : tr(
                'Find a car you like and start a conversation with the seller.',
              ),
        actionLabel: buying == false ? null : tr('Explore cars'),
        onAction: () => state.setTab(0),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(0, 4, 0, 100),
      itemCount: list.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (_, i) => _ChatTile(conv: list[i]),
    );
  }
}

class _ChatTile extends StatelessWidget {
  const _ChatTile({required this.conv});

  final Conversation conv;

  @override
  Widget build(BuildContext context) {
    final last = conv.last;
    final unread = conv.unread > 0;

    // A card per conversation, like the leads list in ZYN Business.
    return ZCard(
      padding: const EdgeInsets.all(12),
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => ChatDetailScreen(conversation: conv)),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 56,
            height: 56,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: SizedBox(
                    width: 56,
                    height: 56,
                    child: CarImage(car: conv.car),
                  ),
                ),
                Positioned(
                  right: -4,
                  bottom: -4,
                  child: CircleAvatar(
                    radius: 12,
                    backgroundColor: ZColors.card,
                    child: CircleAvatar(
                      radius: 10,
                      backgroundColor: ZColors.brand,
                      child: Text(
                        conv.otherName[0].toUpperCase(),
                        style: const TextStyle(
                          fontSize: 10,
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        conv.otherName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    if (last != null)
                      Text(
                        chatTime(last.time),
                        style: TextStyle(
                          fontSize: 11,
                          color: unread ? ZColors.success : ZColors.muted,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  conv.car.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12, color: ZColors.muted),
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    if (last?.mine ?? false)
                      Text(
                        tr('You: '),
                        style: TextStyle(fontSize: 13, color: ZColors.muted),
                      ),
                    Expanded(
                      child: Text(
                        last?.text ?? tr('Start the conversation'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: unread
                              ? FontWeight.w800
                              : FontWeight.w400,
                        ),
                      ),
                    ),
                    if (unread)
                      Container(
                        margin: const EdgeInsets.only(left: 6),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: ZColors.success,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '${conv.unread}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
