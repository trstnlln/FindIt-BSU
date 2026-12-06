import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';
import '../../widgets/campus_motion.dart';
import 'report_photo_source.dart';

class ReportPhotoField extends StatelessWidget {
  const ReportPhotoField({
    super.key,
    required this.previewBytes,
    required this.onChanged,
  });

  final Uint8List? previewBytes;
  final ValueChanged<Uint8List?> onChanged;

  Future<void> _choose(BuildContext context) async {
    final bytes = await chooseReportPhoto(context);
    if (bytes != null && context.mounted) onChanged(bytes);
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final bytes = previewBytes;
    if (bytes != null) {
      // Image is selected — show preview card with remove & replace actions
      return CampusEntrance(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Item Photo',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: colorScheme.onSurface,
                  ),
                ),
                TextButton.icon(
                  onPressed: () => _choose(context),
                  icon: const Icon(Icons.edit_outlined, size: 16),
                  label: const Text('Change'),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Stack(
              children: [
                Container(
                  height: 180,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: colorScheme.outlineVariant.withValues(alpha: 0.5),
                    ),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: Image.memory(bytes, fit: BoxFit.cover),
                  ),
                ),
                Positioned(
                  top: 8,
                  right: 8,
                  child: Material(
                    color: Colors.black54,
                    shape: const CircleBorder(),
                    child: IconButton(
                      icon: const Icon(
                        Icons.close_rounded,
                        color: Colors.white,
                        size: 20,
                      ),
                      tooltip: 'Remove photo',
                      onPressed: () => onChanged(null),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    }

    // No photo selected — show tap-to-upload area
    return InkWell(
      onTap: () => _choose(context),
      borderRadius: BorderRadius.circular(14),
      child: CustomPaint(
        foregroundPainter: _PhotoOutline(colorScheme.primary),
        child: Container(
          constraints: const BoxConstraints(minHeight: 110),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            color: AppTheme.rose,
          ),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.add_a_photo_outlined,
                  size: 32,
                  color: colorScheme.primary,
                ),
                const SizedBox(height: 6),
                Text(
                  'Add Photo (Optional)',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                    color: colorScheme.primary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Photos help others identify your item faster',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 11,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PhotoOutline extends CustomPainter {
  const _PhotoOutline(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final outline = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          (Offset.zero & size).deflate(1),
          const Radius.circular(14),
        ),
      );
    final pen = Paint()
      ..color = color
      ..strokeWidth = 1.4
      ..style = PaintingStyle.stroke;
    for (final metric in outline.computeMetrics()) {
      for (double start = 0; start < metric.length; start += 10) {
        canvas.drawPath(metric.extractPath(start, start + 5.5), pen);
      }
    }
  }

  @override
  bool shouldRepaint(_PhotoOutline oldDelegate) => color != oldDelegate.color;
}
