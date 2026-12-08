import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/item_provider.dart';
import '../../utils/helpers.dart';
import '../../widgets/campus_page.dart';
import '../../widgets/form_error_banner.dart';

class ReportPreview {
  const ReportPreview({
    required this.type,
    required this.title,
    required this.description,
    required this.category,
    required this.location,
    required this.date,
    this.specificLocation,
    this.custodyLocation,
    this.verificationQuestion,
    this.photoBytes,
  });

  final String type;
  final String title;
  final String description;
  final String category;
  final String location;
  final DateTime date;
  final String? specificLocation;
  final String? custodyLocation;
  final String? verificationQuestion;
  final Uint8List? photoBytes;

  bool get isLost => type == 'lost';
}

class ReportReviewScreen extends StatefulWidget {
  const ReportReviewScreen({
    super.key,
    required this.report,
    required this.onPost,
  });

  final ReportPreview report;
  final Future<String?> Function() onPost;

  @override
  State<ReportReviewScreen> createState() => _ReportReviewScreenState();
}

class _ReportReviewScreenState extends State<ReportReviewScreen> {
  bool _posting = false;
  String? _error;

  Future<void> _post() async {
    if (_posting) return;
    setState(() {
      _posting = true;
      _error = null;
    });
    final error = await widget.onPost();
    if (!mounted) return;
    if (error == null) {
      Navigator.of(context).pop(true);
      return;
    }
    setState(() {
      _error = error;
      _posting = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final progress = context.select<ItemProvider, double?>(
      (items) => items.uploadProgress,
    );
    return PopScope(
      canPop: !_posting,
      child: Scaffold(
        appBar: campusPageBar(context, 'Review report'),
        body: CampusFormBody(
          header: const CampusCallout(
            icon: Icons.visibility_outlined,
            message: 'Check the details and photo other campus users can see.',
          ),
          child: _ReportPublicDetails(report: widget.report),
        ),
        bottomNavigationBar: Material(
          color: Theme.of(context).colorScheme.surface,
          child: SafeArea(
            top: false,
            minimum: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_error case final error?) ...[
                  Semantics(
                    liveRegion: true,
                    child: FormErrorBanner(message: error),
                  ),
                  const SizedBox(height: 8),
                ],
                if (_posting) ...[
                  LinearProgressIndicator(value: progress),
                  const SizedBox(height: 8),
                  Text(
                    progress == null
                        ? 'Saving your report…'
                        : 'Uploading photo: ${(progress * 100).round()}%',
                  ),
                  const SizedBox(height: 8),
                ],
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _posting
                            ? null
                            : () => Navigator.of(context).pop(),
                        child: const Text('Edit'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton(
                        onPressed: _posting ? null : _post,
                        child: const Text('Post report'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ReportPublicDetails extends StatelessWidget {
  const _ReportPublicDetails({required this.report});

  final ReportPreview report;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final details = <(String, String)>[
      ('Category', report.category),
      if (report.specificLocation case final location?)
        ('Floor / Room / Area', location),
      if (report.custodyLocation case final office?)
        ('Pickup office', custodyLocationLabel(office)),
      (report.isLost ? 'Date lost' : 'Date found', formatDate(report.date)),
      if (report.verificationQuestion case final question?)
        ('Verification question', question),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          report.isLost ? 'Lost item report' : 'Found item report',
          style: theme.textTheme.labelLarge?.copyWith(
            color: theme.colorScheme.primary,
          ),
        ),
        const SizedBox(height: 6),
        Text(report.title, style: theme.textTheme.headlineSmall),
        const SizedBox(height: 8),
        Text('Campus location', style: theme.textTheme.labelLarge),
        Text(report.location),
        if (report.photoBytes case final bytes?) ...[
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 240),
              child: Image.memory(
                bytes,
                fit: BoxFit.contain,
                semanticLabel: 'Report photo',
              ),
            ),
          ),
        ],
        const SizedBox(height: 16),
        Text(report.description),
        const SizedBox(height: 16),
        for (final (label, value) in details) ...[
          Text(label, style: theme.textTheme.labelLarge),
          Text(value),
          const SizedBox(height: 10),
        ],
      ],
    );
  }
}
