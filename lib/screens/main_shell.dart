import 'package:flutter/material.dart';

import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'account_screen.dart';
import 'chats_screen.dart';
import 'home_screen.dart';
import 'my_ads_screen.dart';
import 'sell_screen.dart';
import '../l10n/tr.dart';

class MainShell extends StatelessWidget {
  const MainShell({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final tab = state.currentTab;

    return PopScope(
      canPop: tab == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) state.setTab(0);
      },
      child: Scaffold(
        body: IndexedStack(
          index: tab,
          children: const [
            HomeScreen(),
            ChatsScreen(),
            SizedBox.shrink(), // SELL opens as its own screen
            MyAdsScreen(),
            AccountScreen(),
          ],
        ),
        floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
        floatingActionButton: const _SellButton(),
        bottomNavigationBar: _BottomBar(
          current: tab,
          unread: state.unreadCount,
          onTap: state.setTab,
        ),
      ),
    );
  }
}

class _SellButton extends StatelessWidget {
  const _SellButton();

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const SellScreen()),
      ),
      child: Container(
        width: 62,
        height: 62,
        padding: const EdgeInsets.all(5),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          // Indian flag ring, as in the ZYN Business app: top half saffron,
          // bottom half green. Same colours in light and dark theme.
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              IndiaMark.saffron,
              IndiaMark.saffron,
              IndiaMark.green,
              IndiaMark.green,
            ],
            stops: [0, 0.5, 0.5, 1],
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.2),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        // Always a white centre with a navy + (the Ashoka Chakra colour).
        child: const DecoratedBox(
          decoration: BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
          ),
          child: Icon(Icons.add, size: 32, color: IndiaMark.navy),
        ),
      ),
    );
  }
}

class _BottomBar extends StatelessWidget {
  const _BottomBar({
    required this.current,
    required this.unread,
    required this.onTap,
  });

  final int current;
  final int unread;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: ZColors.card,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 8,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 62,
          child: Row(
            children: [
              _item(0, Icons.home_outlined, Icons.home, 'HOME'),
              _item(
                1,
                Icons.chat_bubble_outline,
                Icons.chat_bubble,
                'CHATS',
                badge: unread,
              ),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text(
                      tr('SELL'),
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: ZColors.primary,
                      ),
                    ),
                    SizedBox(height: 10),
                  ],
                ),
              ),
              _item(3, Icons.sell_outlined, Icons.sell, 'MY ADS'),
              _item(4, Icons.person_outline, Icons.person, 'ACCOUNT'),
            ],
          ),
        ),
      ),
    );
  }

  Widget _item(
    int index,
    IconData icon,
    IconData active,
    String label, {
    int badge = 0,
  }) {
    final selected = current == index;
    return Expanded(
      child: InkWell(
        onTap: () => onTap(index),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeOutCubic,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 3),
              decoration: BoxDecoration(
                color: selected
                    ? tintOr(active, ZColors.teal).withValues(alpha: 0.14)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Badge(
                isLabelVisible: badge > 0,
                label: Text('$badge'),
                child: Icon(
                  selected ? active : icon,
                  // The selected tab shows its own colour.
                  color: selected
                      ? tintOr(active, ZColors.primary)
                      : ZColors.primary,
                  size: 24,
                ),
              ),
            ),
            const SizedBox(height: 4),
            // Tamil labels are longer — shrink to fit on one line.
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  tr(label),
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 11,
                    color: ZColors.primary,
                    fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
