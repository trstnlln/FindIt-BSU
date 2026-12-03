import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../models/item_model.dart';
import '../../providers/auth_provider.dart';
import '../../services/claim_service.dart';
import '../../services/item_service.dart';
import '../../utils/helpers.dart';
import '../report/edit_report_screen.dart';
import '../community/report_concern_screen.dart';
import '../../widgets/pickup_details.dart';
import '../../widgets/campus_surfaces.dart';
import '../../widgets/campus_motion.dart';

import 'claimant_panel.dart';
import 'item_flyer_dialog.dart';
import 'item_summary.dart';
import 'owner_claim_actions.dart';
import 'possible_matches_section.dart';

/// Screen displaying the complete details of a lost or found item,
/// with options to submit an ownership claim, view incoming claims,
/// see possible opposite-type matches, and mark items as returned.
class ItemDetailsScreen extends StatelessWidget {
  final ItemModel item;

  const ItemDetailsScreen({super.key, required this.item});

  Future<void> _confirmArchiveItem(
    BuildContext context,
    ItemModel item,
    ItemService itemService,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Archive this report?'),
        content: Text(
          'Archive "${item.title}"?\n\n'
          'It will leave Explore. Your report, claims and private messages stay available in My Activity. You can restore it later.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Archive'),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;

    // Show loading spinner
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );

    try {
      await itemService.archiveItem(item.id);
      if (context.mounted) {
        final messenger = ScaffoldMessenger.of(context);
        Navigator.of(context).pop(); // dismiss loading dialog
        Navigator.of(context).pop(); // pop details screen back to feed
        messenger.showSnackBar(
          SnackBar(
            content: Text('Report for "${item.title}" archived.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        Navigator.of(context).pop(); // dismiss loading dialog
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Could not archive this report. Check your connection and try again.',
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final itemService = ItemService();
    final claimService = ClaimService();
    final currentUser = context.watch<AuthProvider>().currentUser;

    // Listen to real-time updates for this specific item if it changes in Firestore
    return StreamBuilder<ItemModel?>(
      stream: itemService.getItemStream(item.id),
      initialData: item,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.active &&
            snapshot.data == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Item Removed')),
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        color: colorScheme.surfaceContainerHighest,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.delete_sweep_outlined,
                        size: 36,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      'Report No Longer Available',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'This item report has been deleted or removed.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 20),
                    FilledButton.icon(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.arrow_back_rounded),
                      label: const Text('Back to Feed'),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        final currentItem = snapshot.data ?? item;
        final isLost = currentItem.type.toLowerCase() == 'lost';
        final isOwner =
            currentUser != null && currentUser.id == currentItem.ownerId;

        return Scaffold(
          appBar: AppBar(
            backgroundColor: theme.scaffoldBackgroundColor,
            flexibleSpace: const CampusGlow(child: SizedBox.expand()),
            toolbarHeight: 64,
            title: Text(
              isLost ? 'Lost Item Details' : 'Found Item Details',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            actions: [
              PopupMenuButton<String>(
                tooltip: 'Report options',
                onSelected: (action) async {
                  switch (action) {
                    case 'edit':
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => EditReportScreen(item: currentItem),
                        ),
                      );
                    case 'flag':
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) =>
                              ReportConcernScreen(itemId: currentItem.id),
                        ),
                      );
                    case 'print':
                      showItemFlyerDialog(context, currentItem);
                    case 'copy':
                      await Clipboard.setData(
                        ClipboardData(
                          text:
                              'FindIt BSU [${currentItem.type.toUpperCase()}]\nItem: ${currentItem.title}\nCategory: ${currentItem.category}\nLocation: ${currentItem.location}\nDate: ${formatDateFull(currentItem.date)}\nDescription: ${currentItem.description}',
                        ),
                      );
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Report details copied.'),
                          ),
                        );
                      }
                    case 'restore':
                      await itemService.archiveItem(
                        currentItem.id,
                        archived: false,
                      );
                    case 'delete':
                      await _confirmArchiveItem(
                        context,
                        currentItem,
                        itemService,
                      );
                  }
                },
                itemBuilder: (_) => [
                  if (isOwner &&
                      !currentItem.archived &&
                      currentItem.status != 'returned')
                    const PopupMenuItem(
                      value: 'edit',
                      child: Text('Edit report'),
                    ),
                  const PopupMenuItem(
                    value: 'copy',
                    child: Text('Copy item details'),
                  ),
                  const PopupMenuItem(
                    value: 'print',
                    child: Text('Printable flyer'),
                  ),
                  const PopupMenuItem(
                    value: 'flag',
                    child: Text('Report a concern'),
                  ),
                  if (isOwner && currentItem.archived && !currentItem.moderated)
                    const PopupMenuItem(
                      value: 'restore',
                      child: Text('Restore report'),
                    ),
                  if (isOwner && !currentItem.archived)
                    const PopupMenuItem(
                      value: 'delete',
                      child: Text('Archive report'),
                    ),
                ],
              ),
            ],
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (currentItem.archived) ...[
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Text(
                        'Archived report • Hidden from Explore. Existing claims and messages remain available.',
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                CampusEntrance(child: ItemSummary(item: currentItem)),
                const SizedBox(height: 16),
                PickupDetails(item: currentItem),
                const SizedBox(height: 16),
                // ── Possible Matches Section ───────────────────────────────
                PossibleMatchesSection(
                  currentItem: currentItem,
                  itemService: itemService,
                  onOpenItem: (item) => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => ItemDetailsScreen(item: item),
                    ),
                  ),
                ),

                const SizedBox(height: 20),

                if (isOwner)
                  OwnerClaimActions(
                    item: currentItem,
                    claimService: claimService,
                    itemService: itemService,
                  )
                else if (currentUser != null)
                  ClaimantPanel(
                    item: currentItem,
                    user: currentUser,
                    claimService: claimService,
                  ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        );
      },
    );
  }
}
