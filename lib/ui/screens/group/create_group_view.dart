import 'package:flutter/material.dart';
import 'package:stacked/stacked.dart';
import '../../../core/constants/app_color.dart';
import 'create_group_viewmodel.dart';

class CreateGroupView extends StackedView<CreateGroupViewModel> {
  const CreateGroupView({super.key});

  @override
  Widget builder(
    BuildContext context,
    CreateGroupViewModel viewModel,
    Widget? child,
  ) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('New Group'),
        actions: [
          IconButton(
            icon: const Icon(Icons.check),
            onPressed: viewModel.selectedPeers.isEmpty || viewModel.nameController.text.trim().isEmpty
                ? null
                : () => viewModel.createGroup(context),
          ),
        ],
      ),
      body: viewModel.isBusy
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 30,
                        backgroundColor: AppColors.primary.withValues(alpha: 0.2),
                        child: Icon(
                          Icons.camera_alt,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          children: [
                            TextField(
                              controller: viewModel.nameController,
                              decoration: const InputDecoration(
                                hintText: 'Group Subject',
                                border: UnderlineInputBorder(),
                              ),
                              onChanged: (_) => viewModel.notifyListeners(),
                            ),
                            TextField(
                              controller: viewModel.descriptionController,
                              decoration: const InputDecoration(
                                hintText: 'Group Description (Optional)',
                                border: UnderlineInputBorder(),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  color: Theme.of(context).cardColor,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  width: double.infinity,
                  child: Text(
                    'PARTICIPANTS: ${viewModel.selectedPeers.length}',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
                Expanded(
                  child: viewModel.availablePeers.isEmpty
                      ? Center(
                          child: Text(
                            'No peers available on network.',
                            style: TextStyle(color: AppColors.textSecondary),
                          ),
                        )
                      : ListView.builder(
                          itemCount: viewModel.availablePeers.length,
                          itemBuilder: (context, index) {
                            final ip = viewModel.availablePeers.keys.elementAt(index);
                            final name = viewModel.availablePeers[ip] ?? 'Unknown';
                            final isSelected = viewModel.selectedPeers.contains(ip);

                            return ListTile(
                              leading: Stack(
                                children: [
                                  CircleAvatar(
                                    backgroundColor: AppColors.primary,
                                    child: Text(
                                      name[0].toUpperCase(),
                                      style: const TextStyle(color: Colors.white),
                                    ),
                                  ),
                                  if (isSelected)
                                    Positioned(
                                      right: 0,
                                      bottom: 0,
                                      child: CircleAvatar(
                                        radius: 10,
                                        backgroundColor: Colors.teal,
                                        child: const Icon(Icons.check, size: 12, color: Colors.white),
                                      ),
                                    ),
                                ],
                              ),
                              title: Text(name),
                              subtitle: Text(ip),
                              onTap: () => viewModel.togglePeer(ip),
                            );
                          },
                        ),
                ),
              ],
            ),
    );
  }

  @override
  CreateGroupViewModel viewModelBuilder(BuildContext context) =>
      CreateGroupViewModel();
}
