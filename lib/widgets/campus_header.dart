import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'brand_logo.dart';
import 'campus_motion.dart';

class CampusAppBarTitle extends StatelessWidget {
  final String? name;
  const CampusAppBarTitle({super.key, this.name});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      children: [
        const BrandLogo(size: 38),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'FindIt BSU',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -.5,
                ),
              ),
              Text(
                name == null ? 'Alangilan campus' : 'Hi, $name',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w400,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class CampusWelcome extends StatelessWidget {
  const CampusWelcome({super.key});

  @override
  Widget build(BuildContext context) {
    return CampusEntrance(
      child: Container(
        margin: const EdgeInsets.fromLTRB(20, 20, 20, 8),
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          gradient: AppTheme.heroGradient,
          borderRadius: BorderRadius.circular(24),
          boxShadow: const [
            BoxShadow(
              color: Color(0x25810D25),
              blurRadius: 16,
              offset: Offset(0, 7),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'YOUR CAMPUS, CONNECTED',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.4,
                color: const Color(0xFFFFE2E6),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Spartans look out for Spartans.',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                color: Colors.white,
                letterSpacing: -.65,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'A lost item. A helping hand. A way back.',
              style: TextStyle(
                fontSize: 13,
                height: 1.5,
                color: const Color(0xFFFFE2E6),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
