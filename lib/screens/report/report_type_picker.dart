import 'package:flutter/material.dart';

import '../../widgets/campus_motion.dart';
import '../../widgets/campus_page.dart';

class ReportTypePicker extends StatelessWidget {
  const ReportTypePicker({
    super.key,
    required this.onSelect,
    this.draftType,
    this.draftTitle,
  });

  final ValueChanged<String> onSelect;
  final String? draftType;
  final String? draftTitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: CampusEntrance(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('What happened?', style: theme.textTheme.headlineSmall),
                  const SizedBox(height: 18),
                  if (draftType case final String savedType) ...[
                    _ReportTypeOption(
                      icon: Icons.edit_document,
                      title: 'Resume draft',
                      description: draftTitle?.trim().isNotEmpty == true
                          ? draftTitle!
                          : savedType == 'found'
                          ? 'Saved found report'
                          : 'Saved lost report',
                      onTap: () => onSelect(savedType),
                    ),
                    const SizedBox(height: 12),
                  ],
                  _ReportTypeOption(
                    icon: Icons.search_rounded,
                    title: 'I lost an item',
                    description: draftType == 'lost'
                        ? 'Resume your saved lost report.'
                        : 'Ask the campus community to help you find it.',
                    onTap: () => onSelect('lost'),
                  ),
                  const SizedBox(height: 12),
                  _ReportTypeOption(
                    icon: Icons.inventory_2_outlined,
                    title: 'I found an item',
                    description: draftType == 'found'
                        ? 'Resume your saved found report.'
                        : 'Post what you found so its owner can claim it.',
                    onTap: () => onSelect('found'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ReportTypeOption extends StatelessWidget {
  const _ReportTypeOption({
    required this.icon,
    required this.title,
    required this.description,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String description;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 12,
        ),
        leading: CampusIconTile(icon),
        title: Text(title, style: theme.textTheme.titleMedium),
        subtitle: Text(description),
        trailing: Icon(
          Icons.chevron_right_rounded,
          color: theme.colorScheme.primary,
        ),
        onTap: onTap,
      ),
    );
  }
}
