import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../services/community_service.dart';
import '../../services/item_service.dart';
import '../details/item_details_screen.dart';
import '../../widgets/empty_state_view.dart';
import '../../services/device_alerts.dart';
import '../../models/document_dates.dart';
import '../../utils/helpers.dart';
import '../../widgets/campus_page.dart';
import '../../widgets/campus_motion.dart';
import '../../widgets/campus_inbox_tile.dart';

class CloudAlertsScreen extends StatefulWidget {
  const CloudAlertsScreen({super.key});
  @override
  State<CloudAlertsScreen> createState() => _CloudAlertsScreenState();
}

class _CloudAlertsScreenState extends State<CloudAlertsScreen> {
  final service = CommunityService();
  late final _alerts = service.notifications();
  bool _enabling = false;
  Future<void> _enable() async {
    setState(() => _enabling = true);
    try {
      await DeviceAlerts.enable();
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Device alerts enabled.')));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Check notification permissions and try again.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _enabling = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: campusPageBar(context, 'Server alerts'),
    body: Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: CampusEntrance(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (kIsWeb && defaultTargetPlatform == TargetPlatform.iOS)
                  const Padding(
                    padding: EdgeInsets.only(bottom: 12),
                    child: Text(
                      'On iOS 16.4 or later, open FindIt BSU in Safari and use Share → Add to Home Screen. Open it from your Home Screen to enable alerts.',
                    ),
                  ),
                OutlinedButton.icon(
                  onPressed: _enabling ? null : _enable,
                  icon: const Icon(Icons.notifications_active_outlined),
                  label: Text(_enabling ? 'Enabling…' : 'Enable device alerts'),
                  style: OutlinedButton.styleFrom(shape: const StadiumBorder()),
                ),
              ],
            ),
          ),
        ),
        Expanded(
          child: StreamBuilder(
            stream: _alerts,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return const EmptyStateView(
                  icon: Icons.cloud_off_outlined,
                  title: 'Couldn’t load alerts',
                  subtitle:
                      'Check your connection and try opening this inbox again.',
                );
              }
              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final docs = snapshot.data!.docs;
              if (docs.isEmpty) {
                return const EmptyStateView(
                  icon: Icons.notifications_none_rounded,
                  title: 'You’re all caught up',
                  subtitle:
                      'Match alerts, saved-search results, claim updates, and report reminders appear here.',
                );
              }
              return ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemCount: docs.length,
                itemBuilder: (context, index) {
                  final doc = docs[index];
                  final data = doc.data();
                  final read = data['read'] == true;
                  return CampusInboxTile(
                    icon: read
                        ? Icons.notifications_none
                        : Icons.notifications_active,
                    unread: !read,
                    title: data['title'] as String? ?? 'FindIt update',
                    body: data['body'] as String? ?? '',
                    time: data['createdAt'] == null
                        ? null
                        : formatTimeAgo(parseDocumentDate(data['createdAt'])),
                    onTap: () async {
                      try {
                        await doc.reference.update({'read': true});
                        final id = data['itemId'] as String?;
                        if (id == null) return;
                        final item = await ItemService().getItem(id);
                        if (context.mounted && item != null) {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => ItemDetailsScreen(item: item),
                            ),
                          );
                        }
                      } catch (_) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Could not open this alert. Please try again.',
                              ),
                            ),
                          );
                        }
                      }
                    },
                  );
                },
              );
            },
          ),
        ),
      ],
    ),
  );
}
