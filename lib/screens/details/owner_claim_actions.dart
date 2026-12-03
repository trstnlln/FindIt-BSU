import 'package:flutter/material.dart';

import '../../models/item_model.dart';
import '../../services/claim_service.dart';
import '../../models/claim_model.dart';
import '../../services/item_service.dart';
import '../claims/item_claims_screen.dart';

class OwnerClaimActions extends StatefulWidget {
  const OwnerClaimActions({
    super.key,
    required this.item,
    required this.claimService,
    required this.itemService,
  });

  final ItemModel item;
  final ClaimService claimService;
  final ItemService itemService;

  @override
  State<OwnerClaimActions> createState() => _OwnerClaimActionsState();
}

class _OwnerClaimActionsState extends State<OwnerClaimActions> {
  late final _claims = widget.claimService.getClaimsForItemStream(
    widget.item.id,
    ownerId: widget.item.ownerId,
  );

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final itemService = widget.itemService;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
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
              stream: _claims,
              builder: (context, snapshot) {
                final claims = snapshot.data ?? [];
                final pendingCount = claims
                    .where((c) => c.status == 'pending')
                    .length;

                return FilledButton.icon(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) =>
                            ItemClaimsScreen(item: item, initialClaims: claims),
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
}
