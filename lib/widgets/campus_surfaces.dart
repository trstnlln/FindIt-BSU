import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// The warm highlight used behind sign-in and screen headers.
class CampusGlow extends StatelessWidget {
  const CampusGlow({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      const Positioned(
        top: 0,
        left: 0,
        right: 0,
        height: 190,
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: Alignment(0, -1.25),
              radius: 1.15,
              colors: [Color(0xFFFFADB1), Color(0x00FFE2E4)],
            ),
          ),
        ),
      ),
      child,
    ],
  );
}

/// A pill-shaped tab track with a sliding selection indicator.
class CampusTabs extends StatelessWidget {
  const CampusTabs({super.key, required this.labels});

  final List<String> labels;

  static double heightOf(BuildContext context) =>
      48 + (MediaQuery.textScalerOf(context).scale(14) - 14).clamp(0.0, 28.0);

  void _drag(TabController controller, double tabs) {
    if (controller.indexIsChanging) return;
    controller.offset = (controller.offset + tabs).clamp(
      controller.index == 0 ? 0.0 : -1.0,
      controller.index == controller.length - 1 ? 0.0 : 1.0,
    );
  }

  void _finishDrag(TabController controller, {double velocity = 0}) {
    if (controller.indexIsChanging) return;
    final offset = controller.offset;
    final fling = offset.abs() >= .08 && velocity * offset.sign > 450;
    if (offset.abs() >= .5 || fling) {
      controller.animateTo(
        controller.index + offset.sign.toInt(),
        curve: Curves.easeOut,
      );
    } else {
      controller.offset = 0;
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final controller = DefaultTabController.of(context);
    final direction = Directionality.of(context) == TextDirection.ltr ? -1 : 1;
    return DecoratedBox(
      decoration: const ShapeDecoration(
        color: AppTheme.tabTrack,
        shape: StadiumBorder(),
      ),
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: LayoutBuilder(
          builder: (context, constraints) => GestureDetector(
            onHorizontalDragUpdate: (details) => _drag(
              controller,
              direction *
                  details.delta.dx /
                  (constraints.maxWidth / labels.length),
            ),
            onHorizontalDragEnd: (details) => _finishDrag(
              controller,
              velocity: direction * (details.primaryVelocity ?? 0),
            ),
            onHorizontalDragCancel: () {
              if (!controller.indexIsChanging) controller.offset = 0;
            },
            child: TabBar(
              controller: controller,
              dividerHeight: 0,
              indicatorSize: TabBarIndicatorSize.tab,
              indicatorAnimation: TabIndicatorAnimation.linear,
              indicator: ShapeDecoration(
                color: colors.primary,
                shape: const StadiumBorder(),
              ),
              labelColor: colors.onPrimary,
              unselectedLabelColor: colors.onSurfaceVariant,
              labelPadding: const EdgeInsets.symmetric(horizontal: 8),
              splashBorderRadius: BorderRadius.circular(28),
              tabs: [
                for (final label in labels)
                  Tab(
                    height: heightOf(context) - 8,
                    child: Text(label, textAlign: TextAlign.center),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
