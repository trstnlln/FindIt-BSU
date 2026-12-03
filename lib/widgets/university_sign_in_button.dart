import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// A single action for university account registration and returning sign-in.
class UniversitySignInButton extends StatelessWidget {
  final VoidCallback? onPressed;
  final bool primary;
  final bool isLoading;
  const UniversitySignInButton({
    super.key,
    required this.onPressed,
    this.primary = false,
    this.isLoading = false,
  });

  static bool get isSupported =>
      kIsWeb ||
      defaultTargetPlatform == TargetPlatform.android ||
      defaultTargetPlatform == TargetPlatform.iOS ||
      defaultTargetPlatform == TargetPlatform.macOS;

  @override
  Widget build(BuildContext context) {
    if (!isSupported) return const SizedBox.shrink();
    const label = Padding(
      padding: EdgeInsets.symmetric(vertical: 8),
      child: Text('Continue with Google', textAlign: TextAlign.center),
    );
    final icon = isLoading
        ? const SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
        : const ExcludeSemantics(
            child: Text(
              'G',
              style: TextStyle(
                fontSize: 23,
                fontWeight: FontWeight.w900,
                height: 1,
              ),
            ),
          );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (primary)
          FilledButton.icon(
            onPressed: onPressed,
            icon: icon,
            label: label,
            style: FilledButton.styleFrom(shape: const StadiumBorder()),
          )
        else
          OutlinedButton.icon(onPressed: onPressed, icon: icon, label: label),
        const SizedBox(height: 8),
        Text(
          'Your Google name and email fill in automatically.',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 12,
            height: 1.4,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}
