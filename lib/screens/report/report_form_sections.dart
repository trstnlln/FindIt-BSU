import 'package:flutter/material.dart';

class ReportFormHeading extends StatelessWidget {
  const ReportFormHeading({
    super.key,
    required this.isLost,
    required this.onChangeType,
    required this.draftMessage,
  });

  final bool isLost;
  final VoidCallback onChangeType;
  final String? draftMessage;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Let’s bring it back.',
          style: Theme.of(context).textTheme.headlineSmall
              ?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 6),
        Text(
          'A few details can make someone’s day.',
          style: TextStyle(color: colorScheme.onSurfaceVariant),
        ),
        const SizedBox(height: 24),
        if (draftMessage != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Text(draftMessage!),
          ),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          children: [
            Text(
              isLost ? 'Lost item report' : 'Found item report',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            TextButton(
              onPressed: onChangeType,
              child: const Text('Change report type'),
            ),
          ],
        ),
        const SizedBox(height: 20),
      ],
    );
  }
}
