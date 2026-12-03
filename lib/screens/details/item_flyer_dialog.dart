import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../models/item_model.dart';
import '../../utils/helpers.dart';
import '../../widgets/cached_image.dart';

void showItemFlyerDialog(BuildContext context, ItemModel item) {
  final colorScheme = Theme.of(context).colorScheme;
  final isLost = item.type.toLowerCase() == 'lost';

  showDialog(
    context: context,
    builder: (ctx) => Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.25),
              blurRadius: 20,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // BSU Alangilan Header Banner
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
              decoration: BoxDecoration(
                color: isLost
                    ? const Color(0xFF8B0000)
                    : const Color(0xFF006666),
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(20),
                ),
              ),
              child: Column(
                children: [
                  const Text(
                    'BATANGAS STATE UNIVERSITY',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    isLost ? 'LOST ITEM NOTICE' : 'FOUND ITEM NOTICE',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.0,
                    ),
                  ),
                  const Text(
                    'The National Engineering University • Alangilan Campus',
                    style: TextStyle(color: Colors.white70, fontSize: 9),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  if (item.photoUrl != null && item.photoUrl!.isNotEmpty)
                    CachedImage(
                      imageUrl: item.photoUrl,
                      width: 130,
                      height: 130,
                      borderRadius: 12,
                    )
                  else
                    Container(
                      width: 90,
                      height: 90,
                      decoration: BoxDecoration(
                        color: colorScheme.primary.withValues(alpha: 0.1),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        getCategoryIcon(item.category),
                        size: 44,
                        color: colorScheme.primary,
                      ),
                    ),
                  const SizedBox(height: 12),
                  Text(
                    item.title,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${item.location}${item.specificLocation != null && item.specificLocation!.isNotEmpty ? " • ${item.specificLocation}" : ""}',
                    style: const TextStyle(
                      fontSize: 13,
                      color: Colors.black54,
                      fontWeight: FontWeight.w600,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Colors.grey.shade300),
                    ),
                    child: Text(
                      item.description,
                      style: const TextStyle(
                        fontSize: 11,
                        color: Colors.black87,
                        height: 1.3,
                      ),
                      textAlign: TextAlign.center,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade50,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Colors.grey.shade300),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.qr_code_2_rounded,
                          size: 28,
                          color: colorScheme.primary,
                        ),
                        const SizedBox(width: 8),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Reported on FindIt BSU',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: colorScheme.primary,
                              ),
                            ),
                            Text(
                              'ID: ${item.id.isNotEmpty ? (item.id.length < 8 ? item.id : item.id.substring(0, 8)) : "NEW"}',
                              style: const TextStyle(
                                fontSize: 9,
                                color: Colors.black45,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () {
                            final flyerText =
                                '========================================\n'
                                '  BATANGAS STATE UNIVERSITY - ALANGILAN\n'
                                '       ${isLost ? "LOST ITEM NOTICE" : "FOUND ITEM NOTICE"}\n'
                                '========================================\n'
                                'Item: ${item.title}\n'
                                'Category: ${item.category}\n'
                                'Campus Location: ${item.location}\n'
                                '${item.specificLocation != null ? "Room / Area: ${item.specificLocation}\n" : ""}'
                                'Date: ${formatDateFull(item.date)}\n'
                                'Details: ${item.description}\n'
                                '========================================\n'
                                'Found or claim on FindIt BSU App\n';
                            Clipboard.setData(ClipboardData(text: flyerText));
                            Navigator.of(ctx).pop();
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Printable bulletin text copied to clipboard!',
                                ),
                                behavior: SnackBarBehavior.floating,
                              ),
                            );
                          },
                          icon: const Icon(Icons.copy_rounded, size: 16),
                          label: const Text('Copy Flyer Text'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      FilledButton(
                        onPressed: () => Navigator.of(ctx).pop(),
                        child: const Text('Done'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
