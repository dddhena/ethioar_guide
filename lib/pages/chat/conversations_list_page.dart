import 'package:flutter/material.dart';
import '../../l10n/l10n_context.dart';
import '../../theme/ethio_theme.dart';
import '../../models/chat.dart';
import '../../services/auth_service.dart';
import '../../services/chat_service.dart';
import '../../widgets/app_scaffold.dart';
import 'chat_page.dart';

class ConversationsListPage extends StatefulWidget {
  final bool showAppBar;
  const ConversationsListPage({super.key, this.showAppBar = true});

  @override
  State<ConversationsListPage> createState() => _ConversationsListPageState();
}

class _ConversationsListPageState extends State<ConversationsListPage> {
  final AuthService _auth = AuthService();
  final ChatService _chatService = ChatService();

  String _filterRole = 'all'; // 'all', 'provider', 'tour_guide', 'admin'
  String _searchQuery = '';

  Future<void> _startAdminSupportChat() async {
    final user = _auth.currentUser;
    if (user == null) return;

    final conv = await _chatService.getOrCreateConversation(
      currentUserId: user.uid,
      currentUserName: user.displayName ?? context.l10n.roleTourist,
      currentUserRole: 'tourist',
      otherUserId: 'admin-support-desk',
      otherUserName: 'EthioAR Admin Support Desk',
      otherUserRole: 'admin',
      channelType: 'admin_support',
    );

    if (mounted) {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => ChatPage(
            chatId: conv.id,
            otherUserId: 'admin-support-desk',
            otherUserName: 'EthioAR Admin Support Desk',
            otherUserRole: 'admin',
            channelType: 'admin_support',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = _auth.currentUser;

    if (user == null) {
      return _buildScaffold(
        title: context.l10n.chatTitleSupport,
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.chat_outlined, size: 64, color: Colors.grey.shade400),
              const SizedBox(height: 16),
              Text(context.l10n.chatLoginRequired, style: const TextStyle(fontSize: 16)),
            ],
          ),
        ),
      );
    }

    return _buildScaffold(
      title: context.l10n.chatTitle,
      actions: [
        IconButton(
          icon: const Icon(Icons.support_agent),
          tooltip: context.l10n.chatContactAdmin,
          onPressed: _startAdminSupportChat,
        ),
      ],
      body: Column(
        children: [
          // Filter chips
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
            child: Row(
              children: [
                _filterChip('all', context.l10n.chatFilterAll),
                _filterChip('provider', context.l10n.chatFilterProviders),
                _filterChip('tour_guide', context.l10n.chatFilterGuides),
                _filterChip('admin', context.l10n.chatFilterAdmin),
              ],
            ),
          ),

          // Search bar
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            child: TextField(
              decoration: InputDecoration(
                hintText: context.l10n.chatSearchHint,
                prefixIcon: const Icon(Icons.search, size: 20),
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
              ),
              onChanged: (val) => setState(() => _searchQuery = val.trim().toLowerCase()),
            ),
          ),
          const SizedBox(height: 4),

          // Conversations List Stream
          Expanded(
            child: StreamBuilder<List<ChatConversation>>(
              stream: _chatService.getUserConversationsStream(user.uid),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting && !snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                final allList = snapshot.data ?? [];

                final filtered = allList.where((c) {
                  final otherRole = c.getOtherUserRole(user.uid);
                  final otherName = c.getOtherUserName(user.uid).toLowerCase();
                  final lastMsg = c.lastMessage.toLowerCase();

                  final matchesRole = _filterRole == 'all' || otherRole.toLowerCase() == _filterRole;
                  final matchesSearch = _searchQuery.isEmpty || otherName.contains(_searchQuery) || lastMsg.contains(_searchQuery);

                  return matchesRole && matchesSearch;
                }).toList();

                if (filtered.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24.0),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              color: EthioColors.forest.withValues(alpha: 0.08),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.forum_outlined, size: 64, color: EthioColors.forest),
                          ),
                          const SizedBox(height: 18),
                          Text(context.l10n.chatEmptyTitle, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                          const SizedBox(height: 8),
                          Text(
                            context.l10n.chatEmptyBody,
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Colors.grey.shade600, fontSize: 14),
                          ),
                          const SizedBox(height: 20),
                          ElevatedButton.icon(
                            icon: const Icon(Icons.support_agent),
                            label: Text(context.l10n.chatWithAdmin),
                            onPressed: _startAdminSupportChat,
                          ),
                        ],
                      ),
                    ),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  itemCount: filtered.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final c = filtered[index];
                    final otherId = c.getOtherUserId(user.uid);
                    final otherName = c.getOtherUserName(user.uid);
                    final otherRole = c.getOtherUserRole(user.uid);
                    final unread = c.getUnreadCount(user.uid);

                    Color roleColor;
                    String roleIcon;

                    switch (otherRole.toLowerCase()) {
                      case 'provider':
                        roleColor = EthioColors.providerBlue;
                        roleIcon = '🏢';
                        break;
                      case 'tour_guide':
                        roleColor = EthioColors.guideGreen;
                        roleIcon = '🗺️';
                        break;
                      case 'admin':
                        roleColor = EthioColors.adminGold;
                        roleIcon = '👑';
                        break;
                      default:
                        roleColor = EthioColors.forest;
                        roleIcon = '🧭';
                    }

                    return ListTile(
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => ChatPage(
                              chatId: c.id,
                              otherUserId: otherId,
                              otherUserName: otherName,
                              otherUserRole: otherRole,
                              channelType: c.channelType,
                            ),
                          ),
                        );
                      },
                      leading: Stack(
                        children: [
                          CircleAvatar(
                            radius: 24,
                            backgroundColor: roleColor.withValues(alpha: 0.15),
                            child: Text(
                              roleIcon,
                              style: const TextStyle(fontSize: 20),
                            ),
                          ),
                          if (unread > 0)
                            Positioned(
                              top: 0,
                              right: 0,
                              child: Container(
                                padding: const EdgeInsets.all(4),
                                decoration: BoxDecoration(
                                  color: Colors.red.shade600,
                                  shape: BoxShape.circle,
                                ),
                                constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
                                child: Text(
                                  unread > 9 ? '9+' : '$unread',
                                  style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold),
                                  textAlign: TextAlign.center,
                                ),
                              ),
                            ),
                        ],
                      ),
                      title: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              otherName,
                              style: TextStyle(
                                fontWeight: unread > 0 ? FontWeight.bold : FontWeight.w600,
                                fontSize: 15,
                              ),
                            ),
                          ),
                          Text(
                            c.timeAgo,
                            style: TextStyle(fontSize: 11, color: Colors.grey.shade500),
                          ),
                        ],
                      ),
                      subtitle: Text(
                        c.lastMessage,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: unread > 0 ? FontWeight.w600 : FontWeight.normal,
                          color: unread > 0 ? Colors.black87 : Colors.grey.shade600,
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildScaffold({
    required String title,
    required Widget body,
    List<Widget>? actions,
  }) {
    if (widget.showAppBar) {
      return AppScaffold(
        title: title,
        actions: actions,
        body: body,
      );
    } else {
      return Scaffold(
        body: body,
      );
    }
  }

  Widget _filterChip(String roleKey, String label) {
    final isSelected = _filterRole == roleKey;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: FilterChip(
        label: Text(label, style: TextStyle(fontSize: 12, fontWeight: isSelected ? FontWeight.bold : FontWeight.normal)),
        selected: isSelected,
        onSelected: (_) => setState(() => _filterRole = roleKey),
      ),
    );
  }
}
