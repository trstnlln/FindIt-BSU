import 'package:flutter/material.dart';

import '../../models/item_model.dart';
import '../../utils/helpers.dart';
import 'item_custody_card.dart';
import 'item_photo_card.dart';

class ItemSummary extends StatelessWidget {
  const ItemSummary({super.key, required this.item});

  final ItemModel item;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final statusColor = getStatusColor(item.status, colorScheme);
    final isLost = item.type.toLowerCase() == 'lost';
    final hasPhoto = item.photoUrl?.isNotEmpty ?? false;
    final specificLocation = item.specificLocation;
    final custody = item.custodyLocation;
    final question = item.verificationQuestion;
    final hasCustody =
        custody != null &&
        custody.trim().isNotEmpty &&
        custody != 'With Finder (Not Surrendered)';
    final details = <({IconData icon, String label, String value})>[
      (
        icon: getCategoryIcon(item.category),
        label: 'Category',
        value: item.category,
      ),
      (
        icon: Icons.location_on_rounded,
        label: 'Campus Location',
        value: item.location,
      ),
      (
        icon: Icons.calendar_today_rounded,
        label: isLost ? 'Date Lost' : 'Date Found',
        value: formatDateFull(item.date),
      ),
      (
        icon: Icons.access_time_rounded,
        label: 'Reported Date',
        value: formatDateFull(item.createdAt),
      ),
      if (specificLocation != null && specificLocation.trim().isNotEmpty)
        (
          icon: Icons.meeting_room_outlined,
          label: 'Floor / Room / Area',
          value: specificLocation,
        ),
      if (hasCustody)
        (
          icon: Icons.shield_outlined,
          label: 'Custody / Turn-in Post',
          value: custody,
        ),
      if (question != null && question.trim().isNotEmpty)
        (
          icon: Icons.vpn_key_rounded,
          label: 'Anti-Fraud Verification Prompt',
          value: question,
        ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // ── Hero Header Card ───────────────────────────────────────
        Card(
          color: colorScheme.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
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
                SizedBox(
                  width: double.infinity,
                  child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    spacing: 12,
                    runSpacing: 8,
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
                          borderRadius: BorderRadius.circular(22),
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
                          borderRadius: BorderRadius.circular(22),
                        ),
                        child: Text(
                          item.status.toUpperCase(),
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
                ),
                const SizedBox(height: 16),

                // Title
                Text(
                  item.title,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontSize: 30,
                    fontWeight: FontWeight.bold,
                    color: colorScheme.onSurface,
                  ),
                ),
              ],
            ),
          ),
        ),

        if (hasCustody) ...[
          const SizedBox(height: 16),
          ItemCustodyCard(custody: custody),
        ],

        const SizedBox(height: 16),

        if (hasPhoto) ...[
          ItemPhotoCard(imageUrl: item.photoUrl!),
          const SizedBox(height: 16),
        ],

        // ── Information Key Details Card ───────────────────────────
        Card(
          color: colorScheme.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
            side: BorderSide(
              color: colorScheme.outlineVariant.withValues(alpha: 0.5),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Column(
              children: [
                for (var index = 0; index < details.length; index++) ...[
                  if (index > 0) const Divider(height: 24),
                  _buildDetailTile(
                    icon: details[index].icon,
                    label: details[index].label,
                    value: details[index].value,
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
          color: colorScheme.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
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
                  item.description.isNotEmpty
                      ? item.description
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
      ],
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
          width: 43,
          height: 43,
          decoration: BoxDecoration(
            color: colorScheme.primaryContainer,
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
}
