import 'package:flutter/material.dart';

import '../../services/community_service.dart';
import '../../services/item_service.dart';
import '../../widgets/campus_page.dart';
import '../../widgets/empty_state_view.dart';
import '../details/item_details_screen.dart';

class ModerationScreen extends StatefulWidget {
  const ModerationScreen({super.key});
  @override
  State<ModerationScreen> createState() => _ModerationScreenState();
}

class _ModerationScreenState extends State<ModerationScreen> {
  final _service = CommunityService();
  late final _reports = _service.db
      .collection('abuseReports')
      .where('status', isEqualTo: 'open')
      .snapshots();
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: campusPageBar(context, 'Campus moderation'),
    body: StreamBuilder(
      stream: _reports,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const EmptyStateView(
            icon: Icons.admin_panel_settings_outlined,
            title: 'Moderation inbox unavailable',
            subtitle:
                'This inbox requires campus moderator access. Ask your project administrator if you need access.',
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.data!.docs.isEmpty) {
          return const EmptyStateView(
            icon: Icons.verified_user_outlined,
            title: 'No open concerns',
            subtitle:
                'New concerns from the campus community will appear here for review.',
          );
        }
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: snapshot.data!.docs.map((doc) {
            final data = doc.data();
            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const CampusIconTile(Icons.flag_outlined),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            data['reason'] as String? ?? 'Concern',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ),
                      ],
                    ),
                    if (data['details'] case final String details
                        when details.trim().isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Text(details),
                    ],
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 12,
                      children: [
                        TextButton(
                          onPressed: () async {
                            try {
                              final item = await ItemService().getItem(
                                data['itemId'] as String,
                              );
                              if (context.mounted && item != null) {
                                Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) =>
                                        ItemDetailsScreen(item: item),
                                  ),
                                );
                              }
                            } catch (_) {
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Could not open the report.'),
                                  ),
                                );
                              }
                            }
                          },
                          child: const Text('Inspect report'),
                        ),
                        TextButton(
                          onPressed: () async {
                            try {
                              await doc.reference.update({
                                'status': 'resolved',
                              });
                            } catch (_) {
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Could not resolve this concern.',
                                    ),
                                  ),
                                );
                              }
                            }
                          },
                          child: const Text('Mark reviewed'),
                        ),
                        TextButton(
                          onPressed: () async {
                            final confirmed = await showDialog<bool>(
                              context: context,
                              builder: (ctx) => AlertDialog(
                                title: const Text('Remove this report?'),
                                content: const Text(
                                  'Archive the report after reviewing this concern. It leaves Explore while claims and messages remain linked for review.',
                                ),
                                actions: [
                                  TextButton(
                                    onPressed: () => Navigator.pop(ctx, false),
                                    child: const Text('Cancel'),
                                  ),
                                  FilledButton(
                                    onPressed: () => Navigator.pop(ctx, true),
                                    child: const Text('Remove'),
                                  ),
                                ],
                              ),
                            );
                            if (confirmed != true) return;
                            try {
                              await ItemService().archiveItem(
                                data['itemId'] as String,
                                moderation: true,
                              );
                              await doc.reference.update({
                                'status': 'resolved',
                              });
                            } catch (_) {
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Could not complete removal. Check the report and retry.',
                                    ),
                                  ),
                                );
                              }
                            }
                          },
                          child: const Text('Archive report'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        );
      },
    ),
  );
}
