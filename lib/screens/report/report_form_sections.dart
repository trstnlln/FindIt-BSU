import 'package:flutter/material.dart';

import '../../widgets/form_error_banner.dart';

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

class ReportFormSubmit extends StatelessWidget {
  const ReportFormSubmit({
    super.key,
    required this.isLost,
    required this.isLoading,
    required this.uploadProgress,
    required this.errorMessage,
    required this.onSubmit,
  });

  final bool isLost;
  final bool isLoading;
  final double? uploadProgress;
  final String? errorMessage;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // ── Error Banner ────────────────────────────────────────
        if (errorMessage != null) ...[
          FormErrorBanner(message: errorMessage!),
          const SizedBox(height: 12),
        ],

        // ── Submit Button ───────────────────────────────────────
        const SizedBox(height: 8),
        if (isLoading) ...[
          LinearProgressIndicator(value: uploadProgress),
          const SizedBox(height: 8),
          Text(
            uploadProgress == null
                ? 'Saving your report…'
                : 'Uploading photo: ${(uploadProgress! * 100).round()}%',
          ),
          const SizedBox(height: 12),
        ],
        _buildSubmitButton(context),
      ],
    );
  }

  Widget _buildSubmitButton(BuildContext context) {
    return FilledButton(
      onPressed: isLoading ? null : onSubmit,
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(52),
        shape: const StadiumBorder(),
        elevation: 3,
        shadowColor: Theme.of(context).colorScheme.primary
            .withValues(alpha: .28),
      ),
      child: isLoading
          ? const SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                color: Colors.white,
              ),
            )
          : Text(
              isLost ? 'Submit Lost Report' : 'Submit Found Report',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
    );
  }
}
