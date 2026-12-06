import 'package:flutter/material.dart';

import '../../widgets/brand_logo.dart';

class LoginBranding extends StatelessWidget {
  const LoginBranding({super.key, required this.compact});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildLogo(colorScheme),
        SizedBox(height: compact ? 20 : 24),
        Text(
          'Lost things.',
          style: theme.textTheme.headlineMedium?.copyWith(
            fontSize: compact ? 32 : 35,
            height: 1.12,
            fontWeight: FontWeight.w800,
            letterSpacing: -1.2,
          ),
        ),
        Text(
          'Found together.',
          style: theme.textTheme.headlineMedium?.copyWith(
            fontSize: compact ? 32 : 35,
            height: 1.12,
            fontWeight: FontWeight.w800,
            letterSpacing: -1.2,
            color: colorScheme.primary,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'Your campus community for finding what matters.',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  Widget _buildLogo(ColorScheme colorScheme) {
    return Row(
      children: [
        BrandLogo(size: compact ? 48 : 54),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'FindIt BSU',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: colorScheme.primary,
                  letterSpacing: -.7,
                ),
              ),
              Text(
                'ALANGILAN CAMPUS',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1.4,
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
