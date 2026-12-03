import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../services/device_alerts.dart';
import '../../widgets/campus_motion.dart';
import '../activity/my_activity_screen.dart';
import '../profile/profile_screen.dart';
import '../report/report_item_screen.dart';
import 'explore_feed.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const _tabs = [ExploreFeed(), MyActivityScreen(), ProfileScreen()];
  final _visitedTabs = {0};
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    unawaited(DeviceAlerts.restore());
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          for (var index = 0; index < _tabs.length; index++)
            if (_visitedTabs.contains(index))
              Visibility(
                key: ValueKey(index),
                visible: index == _currentIndex,
                maintainState: true,
                child: _tabs[index],
              ),
        ],
      ),
      bottomNavigationBar: DecoratedBox(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: Color(0xFFECE7E9))),
        ),
        child: Stack(
          children: [
            NavigationBar(
              selectedIndex: _currentIndex,
              animationDuration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : campusMotionDuration,
              onDestinationSelected: (index) {
                if (index == _currentIndex) return;
                setState(() {
                  _visitedTabs.add(index);
                  _currentIndex = index;
                });
              },
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.search_rounded),
                  selectedIcon: Icon(Icons.search_rounded),
                  label: 'Explore',
                ),
                NavigationDestination(
                  icon: Icon(Icons.assignment_outlined),
                  selectedIcon: Icon(Icons.assignment_rounded),
                  label: 'My Activity',
                ),
                NavigationDestination(
                  icon: Icon(Icons.person_outline_rounded),
                  selectedIcon: Icon(Icons.person_rounded),
                  label: 'Profile',
                ),
              ],
            ),
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: IgnorePointer(
                child: LayoutBuilder(
                  builder: (context, constraints) => AnimatedAlign(
                    duration: MediaQuery.disableAnimationsOf(context)
                        ? Duration.zero
                        : campusMotionDuration,
                    curve: Curves.easeOutCubic,
                    alignment: Alignment((_currentIndex - 1) * 0.72, 0),
                    child: Container(
                      width: constraints.maxWidth / 6,
                      height: 3,
                      decoration: BoxDecoration(
                        color: colorScheme.primary,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: _currentIndex == 0
          ? FloatingActionButton.extended(
              onPressed: () {
                final user = context.read<AuthProvider>().currentUser;
                if (user == null ||
                    !context.read<AuthProvider>().hasCampusAccess) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: const Text(
                        'Domain Restricted: Only users with a valid @g.batstate-u.edu.ph email address can post items.',
                      ),
                      backgroundColor: colorScheme.error,
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                  return;
                }
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const ReportItemScreen()),
                );
              },
              icon: const Icon(Icons.add_rounded),
              label: const Text('Report item'),
            )
          : null,
    );
  }
}
