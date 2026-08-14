import 'package:flutter/material.dart';
import 'package:stacked/stacked.dart';
import '../../../core/constants/app_color.dart';
import 'group_info_viewmodel.dart';

class GroupInfoView extends StackedView<GroupInfoViewModel> {
  final String groupId;

  const GroupInfoView({super.key, required this.groupId});

  @override
  Widget builder(BuildContext context, GroupInfoViewModel viewModel, Widget? child) {
    return Scaffold(
      backgroundColor: AppColors.darkBackground,
      appBar: AppBar(
        backgroundColor: AppColors.darkSurface,
        title: const Text('Group Info'),
        actions: [
          if (viewModel.isAdmin)
            IconButton(
              icon: const Icon(Icons.edit),
              onPressed: () => _showEditGroupDialog(context, viewModel),
            ),
        ],
      ),
      body: viewModel.isBusy || viewModel.group == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              children: [
                _buildHeader(context, viewModel),
                const SizedBox(height: 16),
                _buildDescription(context, viewModel),
                const SizedBox(height: 16),
                _buildMembersList(context, viewModel),
                const SizedBox(height: 16),
                _buildActions(context, viewModel),
                const SizedBox(height: 32),
              ],
            ),
    );
  }

  Widget _buildHeader(BuildContext context, GroupInfoViewModel viewModel) {
    final group = viewModel.group!;
    return Container(
      color: AppColors.darkSurface,
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Column(
        children: [
          CircleAvatar(
            radius: 50,
            backgroundColor: AppColors.primary.withValues(alpha: 0.15),
            child: Text(
              group.name.isNotEmpty ? group.name[0].toUpperCase() : '?',
              style: const TextStyle(color: AppColors.primary, fontSize: 36, fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            group.name,
            style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold),
          ),
          Text(
            'Group • ${group.memberIps.length} participants',
            style: const TextStyle(color: AppColors.textSecondary, fontSize: 14),
          ),
        ],
      ),
    );
  }

  Widget _buildDescription(BuildContext context, GroupInfoViewModel viewModel) {
    final group = viewModel.group!;
    if (group.description.isEmpty && !viewModel.isAdmin) return const SizedBox.shrink();

    return Container(
      color: AppColors.darkSurface,
      padding: const EdgeInsets.all(16),
      width: double.infinity,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Add group description',
            style: TextStyle(color: AppColors.primary, fontSize: 14, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(
            group.description.isEmpty ? 'Tap to add description' : group.description,
            style: TextStyle(color: group.description.isEmpty ? AppColors.textSecondary : Colors.white, fontSize: 16),
          ),
        ],
      ),
    );
  }

  Widget _buildMembersList(BuildContext context, GroupInfoViewModel viewModel) {
    final group = viewModel.group!;
    return Container(
      color: AppColors.darkSurface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Text(
              '${group.memberIps.length} participants',
              style: const TextStyle(color: AppColors.textSecondary, fontSize: 14, fontWeight: FontWeight.bold),
            ),
          ),
          if (viewModel.isAdmin)
            ListTile(
              leading: CircleAvatar(
                backgroundColor: AppColors.primary,
                child: const Icon(Icons.person_add, color: Colors.white),
              ),
              title: const Text('Add participants', style: TextStyle(color: Colors.white)),
              onTap: () => _showAddMemberDialog(context, viewModel),
            ),
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: group.memberIps.length,
            itemBuilder: (context, index) {
              final ip = group.memberIps[index];
              final isMe = ip == viewModel.localIp;
              final isMemberAdmin = group.isAdmin(ip);

              return ListTile(
                leading: CircleAvatar(
                  backgroundColor: AppColors.secondary,
                  child: const Icon(Icons.person, color: Colors.white),
                ),
                title: Row(
                  children: [
                    Text(
                      isMe ? 'You' : ip, // We'll show names when profile maps are ready
                      style: const TextStyle(color: Colors.white),
                    ),
                    if (isMemberAdmin) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(color: AppColors.primary),
                        ),
                        child: const Text('Group Admin', style: TextStyle(color: AppColors.primary, fontSize: 10)),
                      ),
                    ]
                  ],
                ),
                subtitle: isMe ? const Text('~ Me', style: TextStyle(color: AppColors.textSecondary)) : null,
                onTap: isMe || !viewModel.isAdmin
                    ? null
                    : () => _showMemberOptions(context, viewModel, ip),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildActions(BuildContext context, GroupInfoViewModel viewModel) {
    return Container(
      color: AppColors.darkSurface,
      child: Column(
        children: [
          ListTile(
            leading: const Icon(Icons.exit_to_app, color: AppColors.error),
            title: const Text('Exit group', style: TextStyle(color: AppColors.error)),
            onTap: () => viewModel.leaveGroup(context),
          ),
          if (viewModel.isCreator) ...[
            const Divider(color: AppColors.divider, height: 1),
            ListTile(
              leading: const Icon(Icons.delete, color: AppColors.error),
              title: const Text('Delete group', style: TextStyle(color: AppColors.error)),
              onTap: () => viewModel.deleteGroup(context),
            ),
          ],
        ],
      ),
    );
  }

  void _showEditGroupDialog(BuildContext context, GroupInfoViewModel viewModel) {
    final nameController = TextEditingController(text: viewModel.group?.name);
    final descController = TextEditingController(text: viewModel.group?.description);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.darkSurface,
        title: const Text('Edit Group Info', style: TextStyle(color: Colors.white)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(labelText: 'Name', labelStyle: TextStyle(color: AppColors.primary)),
            ),
            TextField(
              controller: descController,
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(labelText: 'Description', labelStyle: TextStyle(color: AppColors.primary)),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel', style: TextStyle(color: AppColors.textSecondary))),
          TextButton(
            onPressed: () {
              viewModel.updateGroupInfo(nameController.text, descController.text);
              Navigator.pop(context);
            },
            child: const Text('Save', style: TextStyle(color: AppColors.primary)),
          ),
        ],
      ),
    );
  }

  void _showAddMemberDialog(BuildContext context, GroupInfoViewModel viewModel) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.darkSurface,
        title: const Text('Add Member', style: TextStyle(color: Colors.white)),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: viewModel.availablePeers.length,
            itemBuilder: (context, index) {
              final ip = viewModel.availablePeers.keys.elementAt(index);
              final name = viewModel.availablePeers[ip] ?? ip;
              if (viewModel.group!.memberIps.contains(ip)) return const SizedBox.shrink();

              return ListTile(
                title: Text(name, style: const TextStyle(color: Colors.white)),
                subtitle: Text(ip, style: const TextStyle(color: AppColors.textSecondary)),
                onTap: () {
                  viewModel.addMember(ip);
                  Navigator.pop(context);
                },
              );
            },
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close', style: TextStyle(color: AppColors.primary))),
        ],
      ),
    );
  }

  void _showMemberOptions(BuildContext context, GroupInfoViewModel viewModel, String memberIp) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.darkSurface,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: Text('Remove $memberIp', style: const TextStyle(color: AppColors.error)),
              onTap: () {
                Navigator.pop(context);
                viewModel.removeMember(memberIp);
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  GroupInfoViewModel viewModelBuilder(BuildContext context) => GroupInfoViewModel();

  @override
  void onViewModelReady(GroupInfoViewModel viewModel) => viewModel.init(groupId);
}
