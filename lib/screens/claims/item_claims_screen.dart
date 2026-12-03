import 'package:flutter/material.dart';

import '../../models/claim_model.dart';
import '../../models/item_model.dart';
import '../../services/claim_service.dart';
import '../../services/item_service.dart';
import 'incoming_claim_card.dart';

/// Screen where the item owner views incoming ownership claims
/// and can approve or reject each claim.
class ItemClaimsScreen extends StatefulWidget {
  final ItemModel item;

  const ItemClaimsScreen({super.key, required this.item});

  @override
  State<ItemClaimsScreen> createState() => _ItemClaimsScreenState();
}

class _ItemClaimsScreenState extends State<ItemClaimsScreen> {
  final ClaimService _claimService = ClaimService();
  final ItemService _itemService = ItemService();
  bool _isProcessing = false;

  Future<void> _approveClaim(ClaimModel claim) => _confirmAction(
    title: 'Approve This Claim?',
    description:
        'Are you sure ${claim.claimantName} is the rightful owner?\n\n'
        'Approving will:\n'
        '• Update item status to "Claimed"\n'
        '• Mark this claim as "Approved"\n'
        '• Reject other pending claims for this item',
    confirmLabel: 'Approve Claim',
    confirmColor: Colors.green.shade700,
    action: () =>
        _claimService.approveClaim(claimId: claim.id, itemId: widget.item.id),
    success: SnackBar(
      content: Text(
        'Claim approved! "${widget.item.title}" is now marked as Claimed.',
      ),
      backgroundColor: Colors.green.shade800,
      behavior: SnackBarBehavior.floating,
    ),
    failureMessage: 'Failed to approve claim',
  );

  Future<void> _rejectClaim(ClaimModel claim) => _confirmAction(
    title: 'Reject This Claim?',
    description:
        'Are you sure you want to reject the claim from ${claim.claimantName}?',
    confirmLabel: 'Reject Claim',
    confirmColor: Theme.of(context).colorScheme.error,
    action: () => _claimService.rejectClaim(claim.id),
    success: const SnackBar(
      content: Text('Claim rejected.'),
      behavior: SnackBarBehavior.floating,
    ),
    failureMessage: 'Failed to reject claim',
  );

  Future<void> _confirmMarkAsReturned(ItemModel item) => _confirmAction(
    title: 'Mark Item as Returned?',
    description:
        'Confirm that "${item.title}" has been successfully returned to its rightful owner.\n\n'
        'This will update the item status to "Returned" and mark this case as resolved.',
    confirmLabel: 'Confirm Returned',
    confirmColor: Colors.green.shade700,
    action: () => _itemService.updateItemStatus(item.id, 'returned'),
    success: SnackBar(
      content: Text('"${item.title}" marked as Returned!'),
      backgroundColor: Colors.green.shade800,
      behavior: SnackBarBehavior.floating,
    ),
    failureMessage: 'Failed to update status',
  );

  Future<void> _confirmAction({
    required String title,
    required String description,
    required String confirmLabel,
    required Color confirmColor,
    required Future<void> Function() action,
    required SnackBar success,
    required String failureMessage,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(description),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: confirmColor),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(confirmLabel),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _isProcessing = true);
    try {
      await action();
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(success);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('$failureMessage: $error')));
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  Future<void> _setStage(ClaimModel claim, String stage) async {
    if (_isProcessing) return;
    setState(() => _isProcessing = true);
    try {
      await _claimService.updateStage(claim.id, stage);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not update the stage. Refresh and try again.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    // Listen to real-time item status to reflect changes if approved
    return StreamBuilder<ItemModel?>(
      stream: _itemService.getItemStream(widget.item.id),
      initialData: widget.item,
      builder: (context, itemSnapshot) {
        final currentItem = itemSnapshot.data ?? widget.item;

        return Scaffold(
          appBar: AppBar(
            title: const Text(
              'Incoming Claims',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            actions: [
              if (currentItem.status.toLowerCase() != 'returned')
                IconButton(
                  tooltip: 'Mark returned',
                  onPressed: _isProcessing
                      ? null
                      : () => _confirmMarkAsReturned(currentItem),
                  icon: const Icon(Icons.assignment_turned_in_outlined),
                ),
            ],
          ),
          body: Column(
            children: [
              if (_isProcessing) const LinearProgressIndicator(),
              // ── Item Summary Banner ──────────────────────────────────────
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 14,
                ),
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainerLow,
                  border: Border(
                    bottom: BorderSide(
                      color: colorScheme.outlineVariant.withValues(alpha: 0.5),
                    ),
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            currentItem.title,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            currentItem.specificLocation != null &&
                                    currentItem.specificLocation!
                                        .trim()
                                        .isNotEmpty
                                ? 'Location: ${currentItem.location} • ${currentItem.specificLocation}'
                                : 'Location: ${currentItem.location}',
                            style: TextStyle(
                              fontSize: 12,
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                          if (currentItem.custodyLocation != null &&
                              currentItem.custodyLocation!.trim().isNotEmpty &&
                              currentItem.custodyLocation !=
                                  'With Finder (Not Surrendered)') ...[
                            const SizedBox(height: 2),
                            Text(
                              'Custody: ${currentItem.custodyLocation}',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: Colors.teal.shade800,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: currentItem.status == 'claimed'
                            ? Colors.green.shade50
                            : colorScheme.primary.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        currentItem.status.toUpperCase(),
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: currentItem.status == 'claimed'
                              ? Colors.green.shade800
                              : colorScheme.primary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // ── Claims Stream ───────────────────────────────────────────
              Expanded(
                child: StreamBuilder<List<ClaimModel>>(
                  stream: _claimService.getClaimsForItemStream(
                    currentItem.id,
                    ownerId: currentItem.ownerId,
                  ),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    if (snapshot.hasError) {
                      return Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text(
                            'Error loading claims: ${snapshot.error}',
                            textAlign: TextAlign.center,
                          ),
                        ),
                      );
                    }

                    final claims = snapshot.data ?? [];

                    if (claims.isEmpty) {
                      return Center(
                        child: Padding(
                          padding: const EdgeInsets.all(32),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                width: 64,
                                height: 64,
                                decoration: BoxDecoration(
                                  color: colorScheme.primary.withValues(
                                    alpha: 0.08,
                                  ),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  Icons.inbox_rounded,
                                  size: 32,
                                  color: colorScheme.primary,
                                ),
                              ),
                              const SizedBox(height: 16),
                              Text(
                                'No Claims Submitted Yet',
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'When someone claims this item, their message and secret proof will appear here for you to verify.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 13,
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }

                    return ListView.separated(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 16,
                      ),
                      itemCount: claims.length,
                      separatorBuilder: (context, index) =>
                          const SizedBox(height: 14),
                      itemBuilder: (context, index) {
                        final claim = claims[index];
                        return IncomingClaimCard(
                          claim: claim,
                          onStartReview: _isProcessing
                              ? null
                              : () => _setStage(claim, 'reviewing'),
                          onReady: _isProcessing
                              ? null
                              : () => _setStage(claim, 'ready'),
                          onReject: _isProcessing
                              ? null
                              : () => _rejectClaim(claim),
                          onApprove: _isProcessing
                              ? null
                              : () => _approveClaim(claim),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
