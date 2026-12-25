import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/activity_label.dart';
import '../../providers/activity_provider.dart';
import '../../widgets/confirm_delete_dialog.dart';
import '../../widgets/empty_state_view.dart';
import '../../widgets/primary_action_button.dart';
import 'label_form_screen.dart';

class ManageLabelsScreen extends StatelessWidget {
  const ManageLabelsScreen({super.key});

  Future<void> _navigateToForm(BuildContext context, [ActivityCategoryLabel? label]) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => LabelFormScreen(existingLabel: label),
      ),
    );
    if (result == true && context.mounted) {
      Provider.of<ActivityProvider>(context, listen: false).fetchLabels();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Manage Labels'),
        centerTitle: true,
      ),
      body: Consumer<ActivityProvider>(
        builder: (context, provider, child) {
          final labels = provider.labels;

          if (labels.isEmpty) {
            return const EmptyStateView(
              icon: Icons.label_off_outlined,
              title: 'No labels created yet',
              subtitle: 'Tap below to add your first label!',
            );
          }

          return ReorderableListView.builder(
            padding: const EdgeInsets.only(left: 16, right: 16, top: 12, bottom: 80),
            itemCount: labels.length,
            proxyDecorator: (Widget child, int index, Animation<double> animation) {
              return AnimatedBuilder(
                animation: animation,
                builder: (BuildContext context, Widget? child) {
                  return Material(
                    elevation: 4,
                    color: Colors.transparent,
                    borderRadius: BorderRadius.circular(12),
                    child: child,
                  );
                },
                child: child,
              );
            },
            onReorder: (oldIndex, newIndex) {
              provider.reorderLabels(oldIndex, newIndex);
            },
            itemBuilder: (context, index) {
              final label = labels[index];
              return Container(
                key: ValueKey(label.id),
                margin: const EdgeInsets.only(bottom: 8),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: ListTile(
                  leading: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1A73E8).withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFF1A73E8).withValues(alpha: 0.3)),
                    ),
                    child: Text(
                      label.name,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1A73E8),
                        fontSize: 14,
                      ),
                    ),
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.edit_outlined, color: Colors.grey, size: 20),
                        onPressed: () => _navigateToForm(context, label),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline, color: Colors.redAccent, size: 20),
                        onPressed: () async {
                          final confirm = await ConfirmDeleteDialog.show(
                            context,
                            title: 'Delete Label?',
                            message: 'Are you sure you want to delete "${label.name}"?',
                          );

                          if (confirm) {
                            await provider.deleteLabel(label.id);
                          }
                        },
                      ),
                      const SizedBox(width: 4),
                      ReorderableDragStartListener(
                        index: index,
                        child: const Icon(Icons.drag_handle, color: Colors.grey),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: PrimaryActionButton(
            label: 'Add New Label',
            icon: Icons.add,
            onPressed: () => _navigateToForm(context),
          ),
        ),
      ),
    );
  }
}
