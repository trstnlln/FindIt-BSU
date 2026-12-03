import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../models/item_model.dart';
import '../../services/item_service.dart';
import '../../utils/helpers.dart';
import '../community/report_concern_screen.dart';
import '../report/edit_report_screen.dart';
import 'item_flyer_dialog.dart';

class ItemReportOptions extends StatelessWidget {
  const ItemReportOptions({
    super.key,
    required this.currentItem,
    required this.itemService,
    required this.isOwner,
    required this.moderatorAccess,
  });

  final ItemModel currentItem;
  final ItemService itemService;
  final bool isOwner;
  final Future<bool>? moderatorAccess;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return FutureBuilder<bool>(
      future: moderatorAccess,
      builder: (context, access) => PopupMenuButton<String>(
        tooltip: 'Report options',
        onSelected: (action) async {
          switch (action) {
            case 'edit':
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => EditReportScreen(item: currentItem),
                ),
              );
            case 'flag':
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => ReportConcernScreen(itemId: currentItem.id),
                ),
              );
            case 'print':
              showItemFlyerDialog(context, currentItem);
            case 'copy':
              await Clipboard.setData(
                ClipboardData(
                  text: [
                    'FindIt BSU [${currentItem.type.toUpperCase()}]',
                    'Item: ${currentItem.title}',
                    'Category: ${currentItem.category}',
                    'Location: ${currentItem.location}',
                    'Date: ${formatDateFull(currentItem.date)}',
                    'Description: ${currentItem.description}',
                  ].join('\n'),
                ),
              );
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Report details copied.')),
                );
              }
            case 'restore':
              await itemService.archiveItem(currentItem.id, archived: false);
            case 'remove':
              if (access.data == true && !currentItem.archived) {
                await _confirmArchiveItem(
                  context,
                  currentItem,
                  itemService,
                  moderation: true,
                );
              }
            case 'archive':
              await _confirmArchiveItem(context, currentItem, itemService);
          }
        },
        itemBuilder: (_) => [
          if (isOwner &&
              !currentItem.archived &&
              currentItem.status != 'returned')
            const PopupMenuItem(value: 'edit', child: Text('Edit report')),
          const PopupMenuItem(value: 'copy', child: Text('Copy item details')),
          const PopupMenuItem(value: 'print', child: Text('Printable flyer')),
          const PopupMenuItem(value: 'flag', child: Text('Report a concern')),
          if (isOwner && currentItem.archived && !currentItem.moderated)
            const PopupMenuItem(
              value: 'restore',
              child: Text('Restore report'),
            ),
          if (isOwner && !currentItem.archived)
            const PopupMenuItem(
              value: 'archive',
              child: Text('Archive report'),
            ),
          if (access.data == true && !currentItem.archived)
            PopupMenuItem(
              value: 'remove',
              child: Text(
                'Remove report',
                style: TextStyle(color: colorScheme.error),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _confirmArchiveItem(
    BuildContext context,
    ItemModel item,
    ItemService itemService, {
    bool moderation = false,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          moderation ? 'Remove this report?' : 'Archive this report?',
        ),
        content: Text(
          moderation
              ? 'Remove "${item.title}" from Explore? The owner cannot restore it. Existing claims and private messages stay linked.'
              : 'Archive "${item.title}"?\n\n'
                    'It will leave Explore. Your report, claims and private messages stay available in My Activity. You can restore it later.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(moderation ? 'Remove report' : 'Archive'),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;

    // Show loading spinner
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const PopScope(
        canPop: false,
        child: Center(child: CircularProgressIndicator()),
      ),
    );

    try {
      await itemService.archiveItem(item.id, moderation: moderation);
      if (context.mounted) {
        final messenger = ScaffoldMessenger.of(context);
        Navigator.of(context).pop(); // dismiss loading dialog
        Navigator.of(context).pop(); // pop details screen back to feed
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              moderation
                  ? 'Report for "${item.title}" removed from Explore.'
                  : 'Report for "${item.title}" archived.',
            ),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        Navigator.of(context).pop(); // dismiss loading dialog
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              moderation
                  ? 'Could not remove this report. Check your access and try again.'
                  : 'Could not archive this report. Check your connection and try again.',
            ),
          ),
        );
      }
    }
  }
}
