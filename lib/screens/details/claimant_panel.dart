import 'package:flutter/material.dart';

import '../../models/item_model.dart';
import '../../services/claim_service.dart';

import 'package:provider/provider.dart';

import '../../models/activity_entry.dart';
import '../../models/claim_model.dart';
import '../../models/user_model.dart';
import '../../providers/auth_provider.dart';
import '../../utils/handover_details.dart';
import '../../widgets/claim_journey.dart';
import '../claims/conversation_screen.dart';
import 'claim_form_bottom_sheet.dart';

class ClaimantPanel extends StatefulWidget {
  const ClaimantPanel({
    super.key,
    required this.item,
    required this.user,
    required this.claimService,
  });

  final ItemModel item;
  final UserModel user;
  final ClaimService claimService;

  @override
  State<ClaimantPanel> createState() => _ClaimantPanelState();
}

class _ClaimantPanelState extends State<ClaimantPanel> {
  late final _claim = widget.claimService.getClaimByClaimantStream(
    itemId: widget.item.id,
    claimantId: widget.user.id,
  );

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final user = widget.user;
    final isLost = item.type.toLowerCase() == 'lost';
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return StreamBuilder<ClaimModel?>(
      stream: _claim,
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
              statusMsg = claimStatusMessage(existingClaim, item: item);
              break;
            case 'rejected':
              claimBadgeColor = colorScheme.error;
              claimIcon = Icons.cancel_rounded;
              statusMsg = isLost
                  ? 'The reporter could not confirm this match.'
                  : 'Your claim was reviewed and was not approved by the poster.';
              break;
            default:
              claimBadgeColor = Colors.orange.shade800;
              claimIcon = Icons.hourglass_top_rounded;
              statusMsg = isLost
                  ? 'The reporter has received your message and can contact you privately.'
                  : 'Your claim has been submitted. The poster is reviewing your secret verification proof.';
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
                    label: Text(claimConversationLabel(existingClaim.status)),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Icon(claimIcon, color: claimBadgeColor, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '${isLost ? 'Finder Response' : 'Your Claim Status'}: ${existingClaim.status.toUpperCase()}',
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
                    item.status == 'returned'
                        ? 'This item has been returned.'
                        : isLost
                        ? 'This report is no longer accepting finder responses.'
                        : 'This item is marked as ${item.status.toUpperCase()} and cannot be claimed.',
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

        return FilledButton.icon(
          onPressed: () => _openClaimForm(context, item, user),
          icon: Icon(
            isLost ? Icons.inventory_2_outlined : Icons.verified_user_rounded,
          ),
          label: Text(
            isLost ? 'I Found This Item' : 'Claim This Item',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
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

  void _openClaimForm(BuildContext context, ItemModel item, UserModel user) {
    if (!context.read<AuthProvider>().hasCampusAccess) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text(
            'Sign in with a university account or an approved staff account to reply to a report.',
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
}
