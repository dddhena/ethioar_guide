import 'package:flutter/material.dart';
import '../l10n/l10n_context.dart';
import '../services/auth_service.dart';
import '../services/chat_service.dart';
import '../theme/ethio_theme.dart';
import '../pages/chat/conversations_list_page.dart';

class ChatIconButton extends StatelessWidget {
  final Color? color;
  final bool compact;

  const ChatIconButton({super.key, this.color, this.compact = false});

  @override
  Widget build(BuildContext context) {
    final user = AuthService().currentUser;
    final density = compact ? VisualDensity.compact : null;
    final constraints = compact
        ? const BoxConstraints(minWidth: 36, minHeight: 36)
        : null;
    final padding = compact ? EdgeInsets.zero : null;

    if (user == null) {
      return IconButton(
        visualDensity: density,
        constraints: constraints,
        padding: padding,
        icon: Icon(Icons.chat_bubble_outline_rounded, color: color, size: compact ? 20 : 22),
        tooltip: context.l10n.chatTitleSupport,
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const ConversationsListPage()),
        ),
      );
    }

    return StreamBuilder<int>(
      stream: ChatService().getTotalUnreadMessagesCountStream(user.uid),
      builder: (context, snapshot) {
        final count = snapshot.data ?? 0;

        return Stack(
          alignment: Alignment.center,
          children: [
            IconButton(
              visualDensity: density,
              constraints: constraints,
              padding: padding,
              icon: Icon(
                count > 0 ? Icons.chat_bubble_rounded : Icons.chat_bubble_outline_rounded,
                color: count > 0 ? EthioColors.forestLight : color,
                size: compact ? 20 : 22,
              ),
              tooltip: context.l10n.chatUnreadCount(count),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const ConversationsListPage()),
              ),
            ),
            if (count > 0)
              Positioned(
                top: compact ? 3 : 6,
                right: compact ? 2 : 6,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                  decoration: const BoxDecoration(
                    color: EthioColors.forest,
                    shape: BoxShape.circle,
                  ),
                  constraints: const BoxConstraints(
                    minWidth: 15,
                    minHeight: 15,
                  ),
                  child: Center(
                    child: Text(
                      count > 99 ? '99+' : count.toString(),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 9.5,
                        fontWeight: FontWeight.bold,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
