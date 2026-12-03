import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/activity_provider.dart';
import '../../models/activity_entry.dart';
import '../../services/backend_features.dart';
import '../../services/item_service.dart';
import '../../utils/helpers.dart';
import '../../widgets/empty_state_view.dart';
import '../../widgets/campus_inbox_tile.dart';
import '../../widgets/campus_motion.dart';
import '../../widgets/campus_page.dart';
import '../../widgets/form_error_banner.dart';
import '../claims/conversation_screen.dart';
import '../claims/claim_status_screen.dart';
import '../claims/item_claims_screen.dart';
import 'cloud_alerts_screen.dart';

class AlertsScreen extends StatelessWidget {
  const AlertsScreen({super.key});
  Future<void> _open(
    BuildContext context,
    ActivityProvider activity,
    ActivityEntry entry,
  ) async {
    try {
      final claim = activity.claim(entry.claimId);
      final Widget page;
      if (entry.id.startsWith('incoming-')) {
        final item =
            activity.report(entry.itemId) ??
            await ItemService().getItem(entry.itemId);
        if (item == null) throw StateError('Report unavailable');
        page = ItemClaimsScreen(
          item: item,
          focusedClaimId: entry.claimId,
          initialClaims: activity.incoming
              .where((claim) => claim.itemId == item.id)
              .toList(),
        );
      } else {
        if (claim == null) throw StateError('Claim unavailable');
        page = entry.message
            ? ConversationScreen(claim: claim)
            : ClaimStatusScreen(claim: claim);
      }
      if (!context.mounted) return;
      unawaited(
        Navigator.push(context, MaterialPageRoute<void>(builder: (_) => page)),
      );
      if (!entry.message) {
        unawaited(activity.markRead(entry).catchError((Object _) {}));
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not open this update. Please try again.'),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final activity = context.watch<ActivityProvider>();
    final entries = activity.entries;
    return Scaffold(
      appBar: campusPageBar(
        context,
        'Your alerts',
        actions: [
          IconButton(
            tooltip: 'Refresh activity',
            onPressed: activity.retry,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        itemCount: entries.length + 1,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          if (index > 0) {
            final entry = entries[index - 1];
            return CampusInboxTile(
              icon: entry.message
                  ? Icons.chat_bubble_outline_rounded
                  : Icons.assignment_outlined,
              title: entry.title,
              body: entry.body,
              time: formatTimeAgo(entry.date),
              unread: activity.isUnread(entry),
              onTap: () => _open(context, activity, entry),
            );
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const CampusEntrance(
                child: CampusCallout(
                  icon: Icons.notifications_none_rounded,
                  message: 'Live claim and message updates appear while you use FindIt BSU.',
                ),
              ),
              if (BackendFeatures.cloudAlerts) ...[
                const SizedBox(height: 12),
                CampusInboxTile(
                  icon: Icons.notifications_active_outlined,
                  title: 'Device alerts & server inbox',
                  body: '',
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => const CloudAlertsScreen(),
                    ),
                  ),
                ),
              ],
              if (activity.hasError && entries.isNotEmpty) ...[
                const SizedBox(height: 12),
                const FormErrorBanner(
                  message: 'Some updates could not load. Check your connection and tap Refresh.',
                ),
              ],
              if (entries.isEmpty)
                if (activity.isLoading)
                  const Padding(
                    padding: EdgeInsets.all(28),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else
                  EmptyStateView(
                    icon: Icons.notifications_none_rounded,
                    title: activity.hasError
                        ? 'Updates unavailable'
                        : 'You’re all caught up',
                    subtitle: activity.hasError ? 'Tap Refresh to reconnect.' : 'New claims, claim decisions and private messages will appear here.',
                  ),
            ],
          );
        },
      ),
    );
  }
}
