import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:stacked/stacked.dart';
import '../../../core/constants/app_color.dart';

import '../chat/community_chat_view.dart';
import '../profile/profile_view.dart';
import '../settings/settings_view.dart';
import '../group/create_group_view.dart';
import '../group/group_chat_view.dart';
import 'call_history_view.dart';
import 'home_viewmodel.dart';

class HomeView extends StackedView<HomeViewModel> {
  const HomeView({super.key});

  @override
  Widget builder(BuildContext context, HomeViewModel viewModel, Widget? child) {
    if (!viewModel.hasCheckedProfile) {
      viewModel.hasCheckedProfile = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        viewModel.init(context);
      });
    }

    return Scaffold(
      backgroundColor: AppColors.darkBackground,
      body: SafeArea(
        child: IndexedStack(
          index: viewModel.currentTab,
          children: [
            _buildChatsTab(context, viewModel),
            _buildGroupsTab(context, viewModel),
            _buildCallsTab(context, viewModel),
            _buildSettingsTab(context, viewModel),
          ],
        ),
      ),
      bottomNavigationBar: _buildBottomNav(viewModel),
      floatingActionButton: _buildFAB(context, viewModel),
    );
  }

  // ─── Bottom Navigation ──────────────────────────────────────────────
  Widget _buildBottomNav(HomeViewModel viewModel) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.darkSurface,
        border: Border(top: BorderSide(color: AppColors.divider, width: 0.5)),
      ),
      child: BottomNavigationBar(
        currentIndex: viewModel.currentTab,
        onTap: viewModel.setTab,
        backgroundColor: AppColors.darkSurface,
        selectedItemColor: AppColors.primary,
        unselectedItemColor: AppColors.textSecondary,
        type: BottomNavigationBarType.fixed,
        selectedLabelStyle: GoogleFonts.poppins(fontSize: 11, fontWeight: FontWeight.w600),
        unselectedLabelStyle: GoogleFonts.poppins(fontSize: 11),
        items: [
          BottomNavigationBarItem(
            icon: const Icon(Icons.chat_bubble_rounded),
            activeIcon: const Icon(Icons.chat_bubble_rounded),
            label: 'Chats',
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.group_outlined),
            activeIcon: const Icon(Icons.group),
            label: 'Groups',
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.call_outlined),
            activeIcon: const Icon(Icons.call),
            label: 'Calls',
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.settings_outlined),
            activeIcon: const Icon(Icons.settings),
            label: 'Settings',
          ),
        ],
      ),
    );
  }

  // ─── FAB ──────────────────────────────────────────────────────────
  Widget? _buildFAB(BuildContext context, HomeViewModel viewModel) {
    if (viewModel.currentTab == 0) {
      return FloatingActionButton(
        backgroundColor: AppColors.primary,
        onPressed: () => _showNewChatSheet(context, viewModel),
        child: const Icon(Icons.chat, color: Colors.white),
      );
    } else if (viewModel.currentTab == 1) {
      return FloatingActionButton(
        backgroundColor: AppColors.primary,
        onPressed: () async {
          final result = await Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const CreateGroupView()),
          );
          if (result == true) {
            viewModel.notifyListeners();
          }
        },
        child: const Icon(Icons.group_add, color: Colors.white),
      );
    }
    return null;
  }

  // ═══════════════════════════════════════════════════════════════════
  //  TAB 1: CHATS
  // ═══════════════════════════════════════════════════════════════════
  Widget _buildChatsTab(BuildContext context, HomeViewModel viewModel) {
    return Column(
      children: [
        // App Bar
        _buildChatAppBar(context, viewModel),
        // Connection Status
        _buildConnectionBanner(viewModel),
        // Chat List
        Expanded(
          child: viewModel.chatList.isEmpty && viewModel.discoveredPeers.isEmpty
              ? _buildEmptyChats()
              : _buildChatListView(context, viewModel),
        ),
      ],
    );
  }

  Widget _buildChatAppBar(BuildContext context, HomeViewModel viewModel) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      color: AppColors.darkSurface,
      child: Row(
        children: [
          Text(
            "NearLink",
            style: GoogleFonts.poppins(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: AppColors.primary,
            ),
          ),
          const Spacer(),
          _buildConnectionDot(viewModel),
          const SizedBox(width: 8),
          IconButton(
            onPressed: viewModel.toggleSearch,
            icon: Icon(
              viewModel.isSearching ? Icons.close : Icons.search,
              color: AppColors.textSecondary,
            ),
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert, color: AppColors.textSecondary),
            color: AppColors.darkElevated,
            onSelected: (value) {
              if (value == 'host') viewModel.startHosting();
              if (value == 'community') {
                Navigator.push(context, MaterialPageRoute(builder: (_) => const CommunityChatView()));
              }
            },
            itemBuilder: (context) => [
              PopupMenuItem(
                value: 'host',
                child: Row(
                  children: [
                    Icon(
                      viewModel.isHosting ? Icons.wifi_tethering : Icons.wifi_tethering_off,
                      color: viewModel.isHosting ? AppColors.primary : AppColors.textSecondary,
                      size: 20,
                    ),
                    const SizedBox(width: 12),
                    Text(
                      viewModel.isHosting ? 'Hosting Active' : 'Start Hosting',
                      style: const TextStyle(color: Colors.white),
                    ),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'community',
                child: Row(
                  children: [
                    Icon(Icons.forum, color: AppColors.primary, size: 20),
                    SizedBox(width: 12),
                    Text('Community Room', style: TextStyle(color: Colors.white)),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildConnectionDot(HomeViewModel viewModel) {
    return Container(
      width: 8,
      height: 8,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: viewModel.isConnected || viewModel.isHosting
            ? AppColors.online
            : AppColors.error,
      ),
    );
  }

  Widget _buildConnectionBanner(HomeViewModel viewModel) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      height: viewModel.isConnected || viewModel.isHosting ? 0 : 36,
      color: AppColors.darkElevated,
      child: Center(
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.lan_outlined, color: AppColors.textSecondary, size: 14),
            const SizedBox(width: 8),
            Text(
              'IP: ${viewModel.localIp}',
              style: GoogleFonts.poppins(color: AppColors.textSecondary, fontSize: 12),
            ),
            const SizedBox(width: 8),
            GestureDetector(
              onTap: viewModel.copyLocalIp,
              child: const Icon(Icons.copy, size: 12, color: AppColors.primary),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyChats() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.chat_bubble_outline, size: 80, color: AppColors.textSecondary.withValues(alpha: 0.3))
              .animate(onPlay: (c) => c.repeat())
              .scale(begin: const Offset(1, 1), end: const Offset(1.05, 1.05), duration: 2.seconds)
              .then()
              .scale(begin: const Offset(1.05, 1.05), end: const Offset(1, 1), duration: 2.seconds),
          const SizedBox(height: 20),
          Text(
            "No conversations yet",
            style: GoogleFonts.poppins(color: AppColors.textSecondary, fontSize: 16),
          ),
          const SizedBox(height: 8),
          Text(
            "Tap + to start chatting with\nsomeone on your Wi-Fi",
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(color: AppColors.textSecondary.withValues(alpha: 0.6), fontSize: 13),
          ),
        ],
      ),
    );
  }

  Widget _buildChatListView(BuildContext context, HomeViewModel viewModel) {
    return ListView.builder(
      padding: const EdgeInsets.only(top: 4),
      itemCount: viewModel.chatList.length,
      itemBuilder: (context, index) {
        final chat = viewModel.chatList[index];
        return _buildChatTile(context, viewModel, chat, index);
      },
    );
  }

  Widget _buildChatTile(BuildContext context, HomeViewModel viewModel, ChatListItem chat, int index) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => viewModel.openChat(context, chat.peerIp, chat.peerName),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          child: Row(
            children: [
              // Avatar
              Stack(
                children: [
                  CircleAvatar(
                    radius: 26,
                    backgroundColor: AppColors.primary.withValues(alpha: 0.15),
                    child: Text(
                      chat.peerName.isNotEmpty ? chat.peerName[0].toUpperCase() : '?',
                      style: GoogleFonts.poppins(
                        color: AppColors.primary,
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                      ),
                    ),
                  ),
                  if (chat.isOnline)
                    Positioned(
                      right: 0,
                      bottom: 0,
                      child: Container(
                        width: 14,
                        height: 14,
                        decoration: BoxDecoration(
                          color: AppColors.online,
                          shape: BoxShape.circle,
                          border: Border.all(color: AppColors.darkBackground, width: 2),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(width: 14),
              // Content
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            chat.peerName,
                            style: GoogleFonts.poppins(
                              color: Colors.white,
                              fontWeight: chat.unreadCount > 0 ? FontWeight.w600 : FontWeight.w500,
                              fontSize: 15,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Text(
                          viewModel.formatTime(chat.lastMessageTime),
                          style: GoogleFonts.poppins(
                            color: chat.unreadCount > 0 ? AppColors.primary : AppColors.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            chat.lastMessage ?? 'Tap to chat',
                            style: GoogleFonts.poppins(
                              color: AppColors.textSecondary,
                              fontSize: 13,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (chat.unreadCount > 0)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppColors.unreadBadge,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              chat.unreadCount > 99 ? '99+' : chat.unreadCount.toString(),
                              style: GoogleFonts.poppins(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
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
        ),
      ),
    ).animate().fade(duration: 200.ms, delay: (50 * index).ms);
  }

  // ═══════════════════════════════════════════════════════════════════
  //  TAB 2: GROUPS
  // ═══════════════════════════════════════════════════════════════════
  Widget _buildGroupsTab(BuildContext context, HomeViewModel viewModel) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          color: AppColors.darkSurface,
          child: Row(
            children: [
              Text(
                "Groups",
                style: GoogleFonts.poppins(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const Spacer(),
              _buildConnectionDot(viewModel),
            ],
          ),
        ),
        // Community Room Card
        _buildCommunityCard(context),
        // Groups List
        Expanded(
          child: viewModel.groups.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.group_outlined, size: 60, color: AppColors.textSecondary.withValues(alpha: 0.3)),
                      const SizedBox(height: 16),
                      Text(
                        "No groups yet",
                        style: GoogleFonts.poppins(color: AppColors.textSecondary),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        "Create a group to chat with\nmultiple people",
                        textAlign: TextAlign.center,
                        style: GoogleFonts.poppins(color: AppColors.textSecondary.withValues(alpha: 0.6), fontSize: 13),
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.only(top: 8),
                  itemCount: viewModel.groups.length,
                  itemBuilder: (context, index) {
                    final group = viewModel.groups[index];
                    return _buildGroupTile(context, group, index);
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildCommunityCard(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const CommunityChatView()),
        ),
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF005C4B), Color(0xFF00A884)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withValues(alpha: 0.2),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.forum, color: Colors.white, size: 24),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Community Room",
                      style: GoogleFonts.poppins(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      "Everyone on this Wi-Fi",
                      style: GoogleFonts.poppins(
                        color: Colors.white.withValues(alpha: 0.7),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.arrow_forward_ios, color: Colors.white54, size: 16),
            ],
          ),
        ),
      ),
    ).animate().scale(delay: 100.ms, duration: 300.ms);
  }

  Widget _buildGroupTile(BuildContext context, dynamic group, int index) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => GroupChatView(
                groupId: group.id,
                groupName: group.name,
              ),
            ),
          );
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          child: Row(
            children: [
              CircleAvatar(
                radius: 26,
                backgroundColor: AppColors.secondary.withValues(alpha: 0.3),
                child: const Icon(Icons.group, color: AppColors.primary, size: 24),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      group.name,
                      style: GoogleFonts.poppins(
                        color: Colors.white,
                        fontWeight: FontWeight.w500,
                        fontSize: 15,
                      ),
                    ),
                    Text(
                      "${group.memberIps.length} members",
                      style: GoogleFonts.poppins(color: AppColors.textSecondary, fontSize: 13),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: AppColors.textSecondary),
            ],
          ),
        ),
      ),
    ).animate().fade(delay: (50 * index).ms);
  }

  // ═══════════════════════════════════════════════════════════════════
  //  TAB 3: CALLS
  // ═══════════════════════════════════════════════════════════════════
  Widget _buildCallsTab(BuildContext context, HomeViewModel viewModel) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          color: AppColors.darkSurface,
          child: Row(
            children: [
              Text(
                "Calls",
                style: GoogleFonts.poppins(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const Spacer(),
              _buildConnectionDot(viewModel),
            ],
          ),
        ),
        const Expanded(child: CallHistoryView(embedded: true)),
      ],
    );
  }

  // ═══════════════════════════════════════════════════════════════════
  //  TAB 4: SETTINGS
  // ═══════════════════════════════════════════════════════════════════
  Widget _buildSettingsTab(BuildContext context, HomeViewModel viewModel) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          color: AppColors.darkSurface,
          child: Text(
            "Settings",
            style: GoogleFonts.poppins(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Profile Card
              _buildSettingsProfileCard(context, viewModel),
              const SizedBox(height: 24),
              // Settings Groups
              _buildSettingsGroup([
                _settingsTile(Icons.lock_outline, 'Privacy', 'Last seen, read receipts', () {
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsView()));
                }),
                _settingsTile(Icons.notifications_outlined, 'Notifications', 'Message, group notifications', () {
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsView()));
                }),
                _settingsTile(Icons.storage_outlined, 'Storage', 'Network and storage usage', () {}),
              ]),
              const SizedBox(height: 16),
              _buildSettingsGroup([
                _settingsTile(Icons.palette_outlined, 'Theme', 'Dark mode', () {
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsView()));
                }),
                _settingsTile(Icons.text_fields, 'Chat Settings', 'Font size, wallpaper', () {
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsView()));
                }),
                _settingsTile(Icons.language, 'App Language', 'English', () {}),
              ]),
              const SizedBox(height: 16),
              _buildSettingsGroup([
                _settingsTile(Icons.help_outline, 'Help', 'FAQ, contact us', () {}),
                _settingsTile(Icons.info_outline, 'About', 'NearLink v1.0.0', () {}),
              ]),
              const SizedBox(height: 24),
              // Network Info
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.darkSurface,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.wifi, color: AppColors.primary, size: 20),
                        const SizedBox(width: 12),
                        Text(
                          'Network Info',
                          style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Local IP', style: GoogleFonts.poppins(color: AppColors.textSecondary, fontSize: 13)),
                        Row(
                          children: [
                            Text(viewModel.localIp, style: GoogleFonts.poppins(color: Colors.white, fontSize: 13)),
                            const SizedBox(width: 8),
                            GestureDetector(
                              onTap: viewModel.copyLocalIp,
                              child: const Icon(Icons.copy, size: 14, color: AppColors.primary),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Status', style: GoogleFonts.poppins(color: AppColors.textSecondary, fontSize: 13)),
                        Row(
                          children: [
                            Container(
                              width: 8, height: 8,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: viewModel.isConnected || viewModel.isHosting ? AppColors.online : AppColors.error,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              viewModel.connectionStatus,
                              style: GoogleFonts.poppins(color: Colors.white, fontSize: 13),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Discovered Peers', style: GoogleFonts.poppins(color: AppColors.textSecondary, fontSize: 13)),
                        Text('${viewModel.discoveredPeers.length}', style: GoogleFonts.poppins(color: Colors.white, fontSize: 13)),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSettingsProfileCard(BuildContext context, HomeViewModel viewModel) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          Navigator.push(context, MaterialPageRoute(builder: (_) => const ProfileView()));
        },
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppColors.darkSurface,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 32,
                backgroundColor: AppColors.primary.withValues(alpha: 0.15),
                child: const Icon(Icons.person, color: AppColors.primary, size: 32),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      viewModel.localIp,
                      style: GoogleFonts.poppins(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      'Hey there! I am using NearLink',
                      style: GoogleFonts.poppins(color: AppColors.textSecondary, fontSize: 13),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: AppColors.textSecondary, size: 22),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSettingsGroup(List<Widget> children) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.darkSurface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: children
            .asMap()
            .entries
            .map((entry) {
              return Column(
                children: [
                  entry.value,
                  if (entry.key < children.length - 1)
                    const Divider(color: AppColors.divider, height: 1, indent: 56),
                ],
              );
            })
            .toList(),
      ),
    );
  }

  Widget _settingsTile(IconData icon, String title, String subtitle, VoidCallback onTap) {
    return Material(
      color: Colors.transparent,
      child: ListTile(
        leading: Icon(icon, color: AppColors.textSecondary),
        title: Text(title, style: GoogleFonts.poppins(color: Colors.white, fontSize: 15)),
        subtitle: Text(subtitle, style: GoogleFonts.poppins(color: AppColors.textSecondary, fontSize: 12)),
        trailing: const Icon(Icons.chevron_right, color: AppColors.textSecondary, size: 20),
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
      ),
    );
  }

  // ─── New Chat Sheet ──────────────────────────────────────────────
  void _showNewChatSheet(BuildContext context, HomeViewModel viewModel) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.darkSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.6,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            Container(
              width: 40, height: 4,
              decoration: BoxDecoration(
                color: AppColors.textSecondary,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Text(
                "Start a New Chat",
                style: GoogleFonts.poppins(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            if (viewModel.discoveredPeers.isEmpty)
              Padding(
                padding: const EdgeInsets.all(40),
                child: Column(
                  children: [
                    const Icon(Icons.radar, size: 48, color: AppColors.textSecondary),
                    const SizedBox(height: 16),
                    Text(
                      "Searching for people...\nMake sure you're on the same Wi-Fi",
                      textAlign: TextAlign.center,
                      style: GoogleFonts.poppins(color: AppColors.textSecondary, fontSize: 13),
                    ),
                  ],
                ),
              )
            else
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: viewModel.discoveredPeers.length,
                  itemBuilder: (context, index) {
                    final peer = viewModel.discoveredPeers[index];
                    return ListTile(
                      leading: CircleAvatar(
                        backgroundColor: AppColors.primary.withValues(alpha: 0.15),
                        child: Text(
                          (peer['name'] ?? '?')[0].toUpperCase(),
                          style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold),
                        ),
                      ),
                      title: Text(
                        peer['name'] ?? 'Unknown',
                        style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w500),
                      ),
                      subtitle: Text(
                        peer['ip'] ?? '',
                        style: GoogleFonts.poppins(color: AppColors.textSecondary, fontSize: 12),
                      ),
                      trailing: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          'Chat',
                          style: GoogleFonts.poppins(color: AppColors.primary, fontSize: 12, fontWeight: FontWeight.w600),
                        ),
                      ),
                      onTap: () {
                        Navigator.pop(context);
                        viewModel.connectToPeer(context, peer['ip']!, peer['name']);
                      },
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }

  @override
  HomeViewModel viewModelBuilder(BuildContext context) => HomeViewModel();
}
