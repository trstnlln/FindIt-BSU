import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../widgets/campus_motion.dart';
import '../../providers/auth_provider.dart';
import '../../services/community_service.dart';
import '../community/alerts_screen.dart';
import '../community/saved_searches_screen.dart';
import '../community/moderation_screen.dart';
import '../community/campus_offices_screen.dart';
import 'profile_cards.dart';

/// Campus Hub / User Profile screen displaying user account details,
/// activity summary counters, BSU Alangilan lost & found guidelines,
/// and logout.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  String? _userId;
  Future<bool>? _canModerate;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final userId = context.watch<AuthProvider>().currentUser?.id;
    if (_userId == userId) return;
    _userId = userId;
    _canModerate = userId == null ? null : CommunityService().canModerate();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final authProvider = context.watch<AuthProvider>();
    final user = authProvider.currentUser;

    if (user == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Your campus space',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout_rounded),
            tooltip: 'Log out',
            onPressed: () => _confirmLogout(context, authProvider),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ── User Header Card ──────────────────────────────────────
            CampusEntrance(child: ProfileIdentityCard(user: user)),
            const SizedBox(height: 16),

            Card(
              clipBehavior: Clip.antiAlias,
              child: ListTileTheme(
                iconColor: colorScheme.primary,
                contentPadding: const EdgeInsets.symmetric(horizontal: 18),
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.notifications_none_rounded),
                      title: const Text('Alerts & match updates'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const AlertsScreen(),
                        ),
                      ),
                    ),
                    ListTile(
                      leading: const Icon(Icons.bookmarks_outlined),
                      title: const Text('Saved searches'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const SavedSearchesScreen(),
                        ),
                      ),
                    ),
                    ListTile(
                      leading: const Icon(Icons.location_on_outlined),
                      title: const Text('Campus pickup offices'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const CampusOfficesScreen(),
                        ),
                      ),
                    ),
                    FutureBuilder<bool>(
                      key: ValueKey(_userId),
                      future: _canModerate,
                      builder: (context, snapshot) => snapshot.data == true
                          ? ListTile(
                              leading: const Icon(Icons.shield_outlined),
                              title: const Text('Campus moderation'),
                              trailing: const Icon(Icons.chevron_right),
                              onTap: () => Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => const ModerationScreen(),
                                ),
                              ),
                            )
                          : const SizedBox.shrink(),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            // ── Activity Summary Stats ────────────────────────────────
            const ProfileStatsCard(),
            const SizedBox(height: 16),

            // ── Campus Lost & Found Guidelines Card ───────────────────
            const CampusGuideCard(),
            const SizedBox(height: 16),

            // ── Logout Button ─────────────────────────────────────────
            OutlinedButton.icon(
              onPressed: () => _confirmLogout(context, authProvider),
              icon: Icon(Icons.logout_rounded, color: colorScheme.error),
              label: Text(
                'Log Out',
                style: TextStyle(
                  color: colorScheme.error,
                  fontWeight: FontWeight.bold,
                ),
              ),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
                side: BorderSide(color: colorScheme.error),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  void _confirmLogout(BuildContext context, AuthProvider authProvider) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Log Out'),
        content: const Text('Are you sure you want to log out of FindIt BSU?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              authProvider.logout();
            },
            child: const Text('Log Out'),
          ),
        ],
      ),
    );
  }
}
