import 'package:flutter/material.dart';

import '../../utils/helpers.dart';

class ItemCustodyCard extends StatelessWidget {
  const ItemCustodyCard({super.key, required this.custody});

  final String custody;

  @override
  Widget build(BuildContext context) {
    final office = custodyLocationLabel(custody);
    return Card(
      elevation: 0,
      color: Colors.teal.shade50,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: Colors.teal.shade300),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.shield_rounded, color: Colors.teal.shade800, size: 28),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Surrendered to Campus Custody',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      color: Colors.teal.shade900,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Custody Post: $office',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: Colors.teal.shade800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'This item is physically held at $office. When claiming in person, '
                    'present your official BatState-U Student/Faculty ID and mention this FindIt report.',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.teal.shade900,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
