import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../models/claim_model.dart';
import '../../models/item_model.dart';
import '../../models/user_model.dart';
import '../../providers/auth_provider.dart';
import '../../services/claim_service.dart';
import '../../services/item_service.dart';
import '../../utils/helpers.dart';
import '../../widgets/cached_image.dart';
import '../claims/item_claims_screen.dart';
import '../claims/conversation_screen.dart';
import '../report/edit_report_screen.dart';
import '../community/report_concern_screen.dart';
import '../../widgets/pickup_details.dart';
import '../../widgets/claim_journey.dart';

import 'claim_form_bottom_sheet.dart';
import 'item_flyer_dialog.dart';
import 'possible_matches_section.dart';

/// Screen displaying the complete details of a lost or found item,
/// with options to submit an ownership claim, view incoming claims,
/// see possible opposite-type matches, and mark items as returned.
class ItemDetailsScreen extends StatelessWidget {
  final ItemModel item;

  const ItemDetailsScreen({super.key, required this.item});

  Color _getStatusColor(String status, ColorScheme colorScheme) {
    switch (status.toLowerCase()) {
      case 'open':
        return colorScheme.primary;
      case 'claimed':
        return Colors.orange.shade800;
      case 'returned':
        return Colors.green.shade700;
      default:
        return colorScheme.outline;
    }
  }

  void _showFullscreenImage(BuildContext context, String imageUrl) {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(16),
        child: Stack(
          alignment: Alignment.topRight,
          children: [
            InteractiveViewer(
              clipBehavior: Clip.none,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Image.network(imageUrl, fit: BoxFit.contain),
              ),
            ),
            Positioned(
              top: 8,
              right: 8,
              child: IconButton.filled(
                style: IconButton.styleFrom(
                  backgroundColor: Colors.black.withValues(alpha: 0.7),
                ),
                icon: const Icon(Icons.close_rounded, color: Colors.white),
                onPressed: () => Navigator.of(ctx).pop(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openClaimForm(BuildContext context, ItemModel item, UserModel user) {
    if (!context.read<AuthProvider>().hasCampusAccess) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text(
            'Sign in with a university account or an approved staff account to claim an item.',
          ),
          backgroundColor: Theme.of(context).colorScheme.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => ClaimFormBottomSheet(item: item, currentUser: user),
    );
  }

  Future<void> _confirmMarkAsReturned(
    BuildContext context,
    ItemModel item,
    ItemService itemService,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Mark Item as Returned?'),
        content: Text(
          'Confirm that "${item.title}" has been successfully returned to its rightful owner.\n\n'
          'This will update the item status to "Returned" and mark this case as resolved.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Colors.green.shade700,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Confirm Returned'),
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
      await itemService.updateItemStatus(item.id, 'returned');
      if (context.mounted) {
        Navigator.of(context).pop(); // dismiss loading dialog
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('"${item.title}" marked as Returned!'),
            backgroundColor: Colors.green.shade800,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        Navigator.of(context).pop(); // dismiss loading dialog
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Failed to update status: $e')));
      }
    }
  }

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
        final statusColor = _getStatusColor(currentItem.status, colorScheme);
        final hasPhoto =
            currentItem.photoUrl != null && currentItem.photoUrl!.isNotEmpty;
        final isOwner =
            currentUser != null && currentUser.id == currentItem.ownerId;

        return Scaffold(
          appBar: AppBar(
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
                // ── Hero Header Card ───────────────────────────────────────
                Card(
                  elevation: 0,
                  color: colorScheme.surfaceContainerLow,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                    side: BorderSide(
                      color: colorScheme.outlineVariant.withValues(alpha: 0.5),
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Badges Row (Type + Status)
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: isLost
                                    ? Colors.red.shade50
                                    : Colors.teal.shade50,
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: isLost
                                      ? Colors.red.shade200
                                      : Colors.teal.shade200,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    isLost
                                        ? Icons.search_rounded
                                        : Icons.inventory_2_outlined,
                                    size: 16,
                                    color: isLost
                                        ? Colors.red.shade800
                                        : Colors.teal.shade800,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    isLost ? 'LOST ITEM' : 'FOUND ITEM',
                                    style: TextStyle(
                                      color: isLost
                                          ? Colors.red.shade800
                                          : Colors.teal.shade800,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12,
                                      letterSpacing: 0.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: statusColor.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                currentItem.status.toUpperCase(),
                                style: TextStyle(
                                  color: statusColor,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),

                        // Title
                        Text(
                          currentItem.title,
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: colorScheme.onSurface,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                if (currentItem.custodyLocation != null &&
                    currentItem.custodyLocation!.trim().isNotEmpty &&
                    currentItem.custodyLocation !=
                        'With Finder (Not Surrendered)') ...[
                  const SizedBox(height: 16),
                  Card(
                    elevation: 0,
                    color: Colors.teal.shade50,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                      side: BorderSide(color: Colors.teal.shade300),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.shield_rounded,
                            color: Colors.teal.shade800,
                            size: 28,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Surrendered to Campus Custody',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                    color: Colors.teal.shade900,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Custody Post: ${currentItem.custodyLocation}',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.teal.shade800,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'This item is physically held at ${currentItem.custodyLocation}. When claiming in person, present your official BatState-U Student/Faculty ID and mention this FindIt report.',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.teal.shade900,
                                    height: 1.35,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],

                const SizedBox(height: 16),

                // ── Item Photo Card (if photo uploaded) ────────────────────
                if (hasPhoto) ...[
                  Card(
                    elevation: 0,
                    clipBehavior: Clip.antiAlias,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                      side: BorderSide(
                        color: colorScheme.outlineVariant.withValues(
                          alpha: 0.5,
                        ),
                      ),
                    ),
                    child: InkWell(
                      onTap: () =>
                          _showFullscreenImage(context, currentItem.photoUrl!),
                      child: Stack(
                        alignment: Alignment.bottomRight,
                        children: [
                          CachedImage(
                            imageUrl: currentItem.photoUrl,
                            height: 240,
                            width: double.infinity,
                            borderRadius: 20,
                            fit: BoxFit.cover,
                          ),
                          Container(
                            margin: const EdgeInsets.all(12),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.65),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.fullscreen_rounded,
                                  size: 16,
                                  color: Colors.white,
                                ),
                                SizedBox(width: 4),
                                Text(
                                  'Tap to enlarge',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],

                // ── Information Key Details Card ───────────────────────────
                Card(
                  elevation: 0,
                  color: colorScheme.surfaceContainerLow,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                    side: BorderSide(
                      color: colorScheme.outlineVariant.withValues(alpha: 0.5),
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 16,
                    ),
                    child: Column(
                      children: [
                        _buildDetailTile(
                          icon: getCategoryIcon(currentItem.category),
                          label: 'Category',
                          value: currentItem.category,
                          colorScheme: colorScheme,
                        ),
                        const Divider(height: 24),
                        _buildDetailTile(
                          icon: Icons.location_on_rounded,
                          label: 'Campus Location',
                          value: currentItem.location,
                          colorScheme: colorScheme,
                        ),
                        const Divider(height: 24),
                        _buildDetailTile(
                          icon: Icons.calendar_today_rounded,
                          label: isLost ? 'Date Lost' : 'Date Found',
                          value: formatDateFull(currentItem.date),
                          colorScheme: colorScheme,
                        ),
                        const Divider(height: 24),
                        _buildDetailTile(
                          icon: Icons.access_time_rounded,
                          label: 'Reported Date',
                          value: formatDateFull(currentItem.createdAt),
                          colorScheme: colorScheme,
                        ),
                        if (currentItem.specificLocation != null &&
                            currentItem.specificLocation!
                                .trim()
                                .isNotEmpty) ...[
                          const Divider(height: 24),
                          _buildDetailTile(
                            icon: Icons.meeting_room_outlined,
                            label: 'Floor / Room / Area',
                            value: currentItem.specificLocation!,
                            colorScheme: colorScheme,
                          ),
                        ],
                        if (currentItem.custodyLocation != null &&
                            currentItem.custodyLocation!.trim().isNotEmpty &&
                            currentItem.custodyLocation !=
                                'With Finder (Not Surrendered)') ...[
                          const Divider(height: 24),
                          _buildDetailTile(
                            icon: Icons.shield_outlined,
                            label: 'Custody / Turn-in Post',
                            value: currentItem.custodyLocation!,
                            colorScheme: colorScheme,
                          ),
                        ],
                        if (currentItem.verificationQuestion != null &&
                            currentItem.verificationQuestion!
                                .trim()
                                .isNotEmpty) ...[
                          const Divider(height: 24),
                          _buildDetailTile(
                            icon: Icons.vpn_key_rounded,
                            label: 'Anti-Fraud Verification Prompt',
                            value: currentItem.verificationQuestion!,
                            colorScheme: colorScheme,
                          ),
                        ],
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 16),

                // ── Description Card ───────────────────────────────────────
                Card(
                  elevation: 0,
                  color: colorScheme.surfaceContainerLow,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                    side: BorderSide(
                      color: colorScheme.outlineVariant.withValues(alpha: 0.5),
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.description_outlined,
                              size: 20,
                              color: colorScheme.primary,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Description',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: colorScheme.onSurface,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          currentItem.description.isNotEmpty
                              ? currentItem.description
                              : 'No additional description provided.',
                          style: theme.textTheme.bodyLarge?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                            height: 1.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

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

                // ── Claim & Owner Action Section ───────────────────────────
                if (isOwner) ...[
                  // Current user is the owner — show Incoming Claims & Mark as Returned controls
                  _buildOwnerClaimsSection(
                    context: context,
                    item: currentItem,
                    claimService: claimService,
                    itemService: itemService,
                    colorScheme: colorScheme,
                    theme: theme,
                  ),
                ] else if (currentUser != null) ...[
                  // Current user is a potential claimant
                  _buildClaimantSection(
                    context: context,
                    item: currentItem,
                    user: currentUser,
                    claimService: claimService,
                    colorScheme: colorScheme,
                  ),
                ],

                const SizedBox(height: 24),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildDetailTile({
    required IconData icon,
    required String label,
    required String value,
    required ColorScheme colorScheme,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: colorScheme.primary.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, size: 22, color: colorScheme.primary),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: colorScheme.onSurface,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildOwnerClaimsSection({
    required BuildContext context,
    required ItemModel item,
    required ClaimService claimService,
    required ItemService itemService,
    required ColorScheme colorScheme,
    required ThemeData theme,
  }) {
    final isReturned = item.status.toLowerCase() == 'returned';

    return Card(
      elevation: 0,
      color: colorScheme.primaryContainer.withValues(alpha: 0.35),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: colorScheme.primary.withValues(alpha: 0.3)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(
                  Icons.verified_outlined,
                  color: colorScheme.primary,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Manage your report',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      color: colorScheme.primary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'Manage incoming claims for this item and mark it as returned once the exchange is complete.',
              style: TextStyle(
                fontSize: 12,
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 14),

            // Claims Review Button
            StreamBuilder<List<ClaimModel>>(
              stream: claimService.getClaimsForItemStream(
                item.id,
                ownerId: item.ownerId,
              ),
              builder: (context, snapshot) {
                final claims = snapshot.data ?? [];
                final pendingCount = claims
                    .where((c) => c.status == 'pending')
                    .length;

                return FilledButton.icon(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => ItemClaimsScreen(item: item),
                      ),
                    );
                  },
                  icon: const Icon(Icons.inbox_rounded),
                  label: Text(
                    pendingCount > 0
                        ? 'Review Claims ($pendingCount Pending)'
                        : 'View Claims (${claims.length})',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                );
              },
            ),

            const SizedBox(height: 10),

            // Mark as Returned Action or Resolved Banner
            if (isReturned) ...[
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: Colors.green.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.green.shade200),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.check_circle_rounded,
                      color: Colors.green.shade700,
                      size: 20,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'This item has been marked as RETURNED and resolved.',
                        style: TextStyle(
                          color: Colors.green.shade900,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ] else ...[
              OutlinedButton.icon(
                onPressed: () =>
                    _confirmMarkAsReturned(context, item, itemService),
                icon: const Icon(Icons.assignment_turned_in_rounded, size: 18),
                label: const Text('Mark as Returned'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.green.shade800,
                  side: BorderSide(color: Colors.green.shade700),
                  minimumSize: const Size.fromHeight(48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// Claimant section: shows "Claim This Item" button or existing claim status.
  Widget _buildClaimantSection({
    required BuildContext context,
    required ItemModel item,
    required UserModel user,
    required ClaimService claimService,
    required ColorScheme colorScheme,
  }) {
    return StreamBuilder<ClaimModel?>(
      stream: claimService.getClaimByClaimantStream(
        itemId: item.id,
        claimantId: user.id,
      ),
      builder: (context, snapshot) {
        final existingClaim = snapshot.data;

        // If user has already submitted a claim for this item
        if (existingClaim != null) {
          Color claimBadgeColor;
          IconData claimIcon;
          String statusMsg;

          switch (existingClaim.status.toLowerCase()) {
            case 'ready':
            case 'returned':
            case 'approved':
              claimBadgeColor = Colors.green.shade700;
              claimIcon = Icons.check_circle_rounded;
              statusMsg =
                  'Track your handover below and coordinate privately with the reporter.';
              break;
            case 'rejected':
              claimBadgeColor = colorScheme.error;
              claimIcon = Icons.cancel_rounded;
              statusMsg =
                  'Your claim was reviewed and was not approved by the poster.';
              break;
            default:
              claimBadgeColor = Colors.orange.shade800;
              claimIcon = Icons.hourglass_top_rounded;
              statusMsg =
                  'Your claim has been submitted. The poster is reviewing your secret verification proof.';
          }

          return Card(
            elevation: 0,
            color: claimBadgeColor.withValues(alpha: 0.08),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: claimBadgeColor.withValues(alpha: 0.3)),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClaimJourney(status: existingClaim.status),
                  const SizedBox(height: 16),
                  OutlinedButton.icon(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) =>
                            ConversationScreen(claim: existingClaim),
                      ),
                    ),
                    icon: const Icon(Icons.chat_bubble_outline),
                    label: const Text('Message reporter'),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Icon(claimIcon, color: claimBadgeColor, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Your Claim Status: ${existingClaim.status.toUpperCase()}',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: claimBadgeColor,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    statusMsg,
                    style: TextStyle(
                      fontSize: 12,
                      color: colorScheme.onSurface,
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        // Item is already claimed or returned by someone else
        if (item.archived || item.status.toLowerCase() != 'open') {
          return Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: colorScheme.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.lock_outline_rounded,
                  size: 20,
                  color: colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'This item is marked as ${item.status.toUpperCase()} and cannot be claimed.',
                    style: TextStyle(
                      fontSize: 13,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          );
        }

        // Item is open and current user hasn't claimed yet — Show "Claim This Item"
        return FilledButton.icon(
          onPressed: () => _openClaimForm(context, item, user),
          icon: const Icon(Icons.verified_user_rounded),
          label: const Text(
            'Claim This Item',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(52),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
        );
      },
    );
  }
}
