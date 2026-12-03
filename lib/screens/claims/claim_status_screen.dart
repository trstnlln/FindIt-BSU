import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/activity_entry.dart';
import '../../models/claim_model.dart';
import '../../providers/activity_provider.dart';
import '../../utils/helpers.dart';
import '../../widgets/campus_page.dart';
import '../../widgets/claim_journey.dart';
import '../../widgets/status_chip.dart';
import '../details/item_details_screen.dart';
import 'conversation_screen.dart';

class ClaimStatusScreen extends StatelessWidget {
  const ClaimStatusScreen({super.key, required this.claim});

  final ClaimModel claim;

  @override
  Widget build(BuildContext context) {
    final current =
        context.select(
          (ActivityProvider activity) => activity.claim(claim.id),
        ) ??
        claim;
    final returned = current.status == 'returned';
    final date = current.updatedAt;
    return Scaffold(
      appBar: campusPageBar(context, 'Claim details'),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            current.itemTitle.isEmpty ? 'Item claim' : current.itemTitle,
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerLeft,
            child: StatusChip(status: current.status),
          ),
          const SizedBox(height: 12),
          Text(
            returned && date != null
                ? 'Returned on ${formatDate(date)}.'
                : claimGuidance(current.status),
          ),
          if (!returned) ...[
            const SizedBox(height: 20),
            ClaimJourney(status: current.status),
          ],
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => ConversationScreen(claim: current),
              ),
            ),
            icon: const Icon(Icons.chat_bubble_outline),
            label: Text(claimConversationLabel(current.status)),
          ),
          OutlinedButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => ItemDetailsScreen.byId(itemId: current.itemId),
              ),
            ),
            child: Text(returned ? 'View report history' : 'View report'),
          ),
        ],
      ),
    );
  }
}
