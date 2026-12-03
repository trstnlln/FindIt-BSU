import 'package:flutter/material.dart';

import '../../models/claim_model.dart';
import '../../models/item_model.dart';
import '../../services/claim_service.dart';
import '../../services/item_service.dart';
import '../../utils/helpers.dart';
import '../../widgets/campus_motion.dart';
import '../../widgets/campus_page.dart';
import '../../widgets/empty_state_view.dart';
import 'incoming_claim_card.dart';

/// Screen where the item owner views incoming ownership claims
/// and can approve or reject each claim.
class ItemClaimsScreen extends StatefulWidget {
  final ItemModel item;
  final String? focusedClaimId;
  final List<ClaimModel>? initialClaims;

  const ItemClaimsScreen({
    super.key,
    required this.item,
    this.focusedClaimId,
    this.initialClaims,
  });

  @override
  State<ItemClaimsScreen> createState() => _ItemClaimsScreenState();
}

class _ItemClaimsScreenState extends State<ItemClaimsScreen> {
  final ClaimService _claimService = ClaimService();
  final ItemService _itemService = ItemService();
  late final _item = _itemService.getItemStream(widget.item.id);
  late final _claims = _claimService.getClaimsForItemStream(
    widget.item.id,
    ownerId: widget.item.ownerId,
  );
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
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('$failureMessage: $error')));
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
    // Listen to real-time item status to reflect changes if approved
    return StreamBuilder<ItemModel?>(
      stream: _item,
      initialData: widget.item,
      builder: (context, itemSnapshot) {
        final currentItem = itemSnapshot.data ?? widget.item;

        return Scaffold(
          appBar: campusPageBar(
            context,
            'Incoming Claims',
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
              Expanded(
                child: StreamBuilder<List<ClaimModel>>(
                  stream: _claims,
                  initialData: widget.initialClaims,
                  builder: (context, snapshot) {
                    final allClaims = snapshot.data ?? [];
                    final focusedIndex = allClaims.indexWhere(
                      (claim) => claim.id == widget.focusedClaimId,
                    );
                    final claims = focusedIndex > 0
                        ? [
                            allClaims[focusedIndex],
                            ...allClaims.take(focusedIndex),
                            ...allClaims.skip(focusedIndex + 1),
                          ]
                        : allClaims;
                    final hasList = !snapshot.hasError && claims.isNotEmpty;
                    final location = [
                      currentItem.location,
                      if (currentItem.specificLocation?.trim().isNotEmpty ==
                          true)
                        currentItem.specificLocation!,
                    ].join(' • ');
                    final custody = currentItem.custodyLocation;
                    return CustomScrollView(
                      slivers: [
                        SliverPadding(
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                          sliver: SliverToBoxAdapter(
                            child: CampusEntrance(
                              child: CampusCallout(
                                icon: Icons.assignment_outlined,
                                title: currentItem.title,
                                message: [
                                  location,
                                  currentItem.status.toUpperCase(),
                                  if (custody != null &&
                                      custody.trim().isNotEmpty &&
                                      custody !=
                                          'With Finder (Not Surrendered)')
                                    'Custody: ${custodyLocationLabel(custody)}',
                                ].join('\n'),
                              ),
                            ),
                          ),
                        ),
                        if (currentItem.status == 'claimed' &&
                            !currentItem.archived)
                          SliverPadding(
                            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                            sliver: SliverToBoxAdapter(
                              child: OutlinedButton.icon(
                                onPressed: _isProcessing
                                    ? null
                                    : () => _confirmMarkAsReturned(currentItem),
                                icon: const Icon(
                                  Icons.assignment_turned_in_outlined,
                                ),
                                label: const Text(
                                  'Confirm return after handover',
                                ),
                              ),
                            ),
                          ),
                        if (hasList)
                          SliverPadding(
                            padding: const EdgeInsets.all(16),
                            sliver: SliverList.separated(
                              itemCount: claims.length,
                              separatorBuilder: (_, _) =>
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
                            ),
                          )
                        else
                          SliverFillRemaining(
                            hasScrollBody: false,
                            child: snapshot.hasError
                                ? const EmptyStateView(
                                    icon: Icons.sync_problem_outlined,
                                    title: 'Couldn’t load claims',
                                    subtitle: 'Check your connection and reopen this report to retry.',
                                  )
                                : snapshot.connectionState ==
                                      ConnectionState.waiting
                                ? const Center(
                                    child: CircularProgressIndicator(),
                                  )
                                : const EmptyStateView(
                                    icon: Icons.inbox_rounded,
                                    title: 'No Claims Submitted Yet',
                                    subtitle: 'When someone claims this item, their message and private proof will appear here.',
                                  ),
                          ),
                      ],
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
