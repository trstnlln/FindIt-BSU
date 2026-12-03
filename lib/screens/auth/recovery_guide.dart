import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';

class RecoveryGuide extends StatelessWidget {
  final bool compact;
  const RecoveryGuide({super.key, required this.compact});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: EdgeInsets.all(compact ? 16 : 20),
      decoration: BoxDecoration(
        color: AppTheme.rose,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'A little help goes a long way.',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: scheme.onPrimaryContainer,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Three steps to a happy reunion.',
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: 20),
          LayoutBuilder(
            builder: (context, constraints) {
              final stacked =
                  constraints.maxWidth < 240 ||
                  MediaQuery.textScalerOf(context).scale(12) > 18;
              final steps = [
                _step(
                  context,
                  Icons.search_rounded,
                  'Find',
                  'Browse reports',
                  stacked,
                ),
                _step(
                  context,
                  Icons.verified_user_outlined,
                  'Verify',
                  'Show your proof',
                  stacked,
                ),
                _step(
                  context,
                  Icons.handshake_outlined,
                  'Reunite',
                  'Meet on campus',
                  stacked,
                ),
              ];
              if (stacked) {
                return Column(
                  children: [
                    for (var i = 0; i < steps.length; i++) ...[
                      if (i > 0) const SizedBox(height: 16),
                      steps[i],
                    ],
                  ],
                );
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var i = 0; i < steps.length; i++) ...[
                    if (i > 0) const SizedBox(width: 12),
                    Expanded(child: steps[i]),
                  ],
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _step(
    BuildContext context,
    IconData icon,
    String title,
    String description,
    bool stacked,
  ) {
    final scheme = Theme.of(context).colorScheme;
    final symbol = Container(
      width: 38,
      height: 38,
      decoration: BoxDecoration(
        color: scheme.primary.withValues(alpha: .08),
        shape: BoxShape.circle,
      ),
      child: Icon(icon, size: 20, color: scheme.primary),
    );
    final text = Column(
      crossAxisAlignment: stacked
          ? CrossAxisAlignment.start
          : CrossAxisAlignment.center,
      children: [
        Text(
          title,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: scheme.onPrimaryContainer,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          description,
          textAlign: stacked ? TextAlign.start : TextAlign.center,
          style: TextStyle(
            fontSize: 11,
            height: 1.4,
            color: scheme.onSurfaceVariant,
          ),
        ),
      ],
    );
    if (stacked) {
      return Row(
        children: [
          symbol,
          const SizedBox(width: 12),
          Expanded(child: text),
        ],
      );
    }
    return Column(children: [symbol, const SizedBox(height: 8), text]);
  }
}
