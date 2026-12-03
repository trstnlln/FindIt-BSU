import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../widgets/brand_logo.dart';
import '../../widgets/campus_motion.dart';
import '../../widgets/campus_page.dart';
import '../../widgets/campus_surfaces.dart';

class VerifyEmailScreen extends StatefulWidget {
  const VerifyEmailScreen({super.key});
  @override
  State<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends State<VerifyEmailScreen> {
  bool _busy = false;
  DateTime? _sent;
  String? _message;
  Future<void> _check() async {
    setState(() => _busy = true);
    final message = await context.read<AuthProvider>().refreshVerification();
    if (mounted) {
      setState(() {
        _message = message;
        _busy = false;
      });
    }
  }

  Future<void> _resend() async {
    if (_sent != null && DateTime.now().difference(_sent!).inSeconds < 60) {
      setState(
        () =>
            _message = 'Please wait a minute before requesting another email.',
      );
      return;
    }
    setState(() => _busy = true);
    final error = await context.read<AuthProvider>().sendVerificationEmail();
    if (mounted) {
      setState(() {
        _busy = false;
        _message =
            error ??
            'Verification email sent. Check your inbox and spam folder.';
        if (error == null) _sent = DateTime.now();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final email = context.watch<AuthProvider>().currentUser?.email;
    return Scaffold(
      body: CampusGlow(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: CampusEntrance(
                  child: Column(
                    children: [
                      const BrandLogo(size: 54),
                      const SizedBox(height: 18),
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(22),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const Center(
                                child: CampusIconTile(
                                  Icons.mark_email_unread_outlined,
                                ),
                              ),
                              const SizedBox(height: 16),
                              Text(
                                'Verify your email',
                                style: theme.textTheme.headlineSmall,
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 10),
                              const Text(
                                'Open the verification link in your inbox, then return here to continue.',
                                textAlign: TextAlign.center,
                              ),
                              if (email != null) ...[
                                const SizedBox(height: 10),
                                Text(
                                  email,
                                  textAlign: TextAlign.center,
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: colors.primary,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                              if (_message != null) ...[
                                const SizedBox(height: 14),
                                Semantics(
                                  liveRegion: true,
                                  child: CampusCallout(
                                    icon: Icons.info_outline_rounded,
                                    message: _message!,
                                  ),
                                ),
                              ],
                              const SizedBox(height: 22),
                              FilledButton(
                                onPressed: _busy ? null : _check,
                                style: FilledButton.styleFrom(
                                  shape: const StadiumBorder(),
                                ),
                                child: Text(
                                  _busy
                                      ? 'Checking…'
                                      : 'I’ve verified my email',
                                ),
                              ),
                              const SizedBox(height: 8),
                              OutlinedButton(
                                onPressed: _busy ? null : _resend,
                                style: OutlinedButton.styleFrom(
                                  shape: const StadiumBorder(),
                                ),
                                child: const Text('Resend verification email'),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextButton(
                        onPressed: _busy
                            ? null
                            : () => context.read<AuthProvider>().logout(),
                        child: const Text('Use another account'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
