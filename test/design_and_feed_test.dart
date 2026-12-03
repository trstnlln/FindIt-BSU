import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:finditbsu_app/models/item_model.dart';
import 'package:finditbsu_app/models/user_model.dart';
import 'package:finditbsu_app/screens/details/claim_form_bottom_sheet.dart';
import 'package:finditbsu_app/screens/details/item_match_ranking.dart';
import 'package:finditbsu_app/screens/home/explore_search_header.dart';
import 'package:finditbsu_app/theme/app_theme.dart';
import 'package:finditbsu_app/widgets/campus_header.dart';
import 'package:finditbsu_app/widgets/campus_report_feed.dart';
import 'package:finditbsu_app/widgets/campus_surfaces.dart';
import 'package:finditbsu_app/widgets/item_card.dart';

ItemModel report({String status = 'open'}) => ItemModel(
  id: 'report',
  type: 'found',
  title: 'Scientific calculator with a very long identifying description',
  description: 'Red sticker on the cover',
  category: 'Electronics',
  location: 'College of Informatics & Computing Sciences',
  specificLocation: 'Second floor',
  custodyLocation: 'Library Front Desk',
  date: DateTime(2026, 11, 1),
  status: status,
  ownerId: 'finder',
  createdAt: DateTime(2026, 11, 1),
);

Widget host(Widget child, {double scale = 1}) => MaterialApp(
  theme: AppTheme.light,
  home: MediaQuery(
    data: MediaQueryData(textScaler: TextScaler.linear(scale)),
    child: Scaffold(body: child),
  ),
);

void main() {
  testWidgets('campus tabs follow the drag on the tab strip and the page', (
    tester,
  ) async {
    await tester.pumpWidget(
      host(
        const DefaultTabController(
          length: 2,
          child: Column(
            children: [
              CampusTabs(labels: ['Lost Items', 'Found Items']),
              Expanded(
                child: TabBarView(
                  children: [
                    Center(child: Text('Lost feed')),
                    Center(child: Text('Found feed')),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
    final tabs = find.byType(TabBar);
    final tabBar = tester.widget<TabBar>(tabs);
    final controller = tabBar.controller!;
    final width = tester.getSize(tabs).width;
    expect(tabBar.indicatorAnimation, TabIndicatorAnimation.linear);

    final stripDrag = await tester.startGesture(tester.getCenter(tabs));
    await stripDrag.moveBy(const Offset(-22, 0));
    await stripDrag.moveBy(Offset(-width * .17, 0));
    await tester.pump();
    expect(controller.index, 0);
    expect(controller.animation!.value, inExclusiveRange(0, 1));
    await stripDrag.moveBy(Offset(-width * .16, 0));
    await stripDrag.up();
    await tester.pumpAndSettle();
    expect(controller.index, 1);
    expect(find.text('Found feed').hitTestable(), findsOneWidget);

    final page = find.byType(TabBarView);
    final pageDrag = await tester.startGesture(tester.getCenter(page));
    await pageDrag.moveBy(const Offset(22, 0));
    await pageDrag.moveBy(Offset(width * .35, 0));
    await tester.pump();
    expect(controller.animation!.value, inExclusiveRange(0, 1));
    await pageDrag.moveBy(Offset(width * .3, 0));
    await pageDrag.up();
    await tester.pumpAndSettle();
    expect(controller.index, 0);
    expect(find.text('Lost feed').hitTestable(), findsOneWidget);
  });
  test(
    'matches explain the ranking and exclude inactive and archived reports',
    () {
      final lost = ItemModel.fromMap({
        'title': 'Scientific calculator',
        'type': 'lost',
        'category': 'Electronics',
        'location': report().location,
        'ownerId': 'student',
      }, 'lost');
      final matches = findScoredMatches(lost, [
        report(),
        report(status: 'claimed'),
        report(status: 'returned'),
        report().copyWith(archived: true),
        report().copyWith(type: 'lost'),
      ]);
      expect(matches.single.reason, contains('Same category'));
      expect(matches.single.reason, contains('Same campus location'));
      expect(matches.single.reason, contains('calculator'));
    },
  );

  testWidgets(
    'Explore shows red pill filters in one horizontally scrollable row',
    (tester) async {
      tester.view.physicalSize = const Size(390, 700);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      var categoryOpened = false;
      Widget searchHeader(double scale) => host(
        ExploreSearchHeader(
          searchController: controller,
          searchQuery: '',
          selectedCategory: null,
          selectedLocation: null,
          selectedStatus: null,
          selectedDate: null,
          onSearchChanged: (_) {},
          onCategoryChanged: (_) {},
          onClearLocation: () {},
          onClearStatus: () {},
          onClearDate: () {},
          onPickCategory: () => categoryOpened = true,
          onPickLocation: () {},
          onPickStatus: () {},
          onPickDate: () {},
          onReset: () {},
        ),
        scale: scale,
      );
      await tester.pumpWidget(searchHeader(1));
      final rowTop = tester.getTopLeft(find.text('Location')).dy;
      for (final label in ['Location', 'Category', 'Status: Open', 'Date']) {
        expect(tester.getTopLeft(find.text(label)).dy, rowTop);
        final text = tester.widget<Text>(find.text(label));
        expect(text.style?.color, AppTheme.light.colorScheme.primary);
      }
      for (final label in ['Bags', 'Electronics', 'IDs/Cards']) {
        expect(find.text(label), findsNothing);
      }
      await tester.tap(find.text('Category'));
      expect(categoryOpened, isTrue);
      tester.view.physicalSize = const Size(320, 700);
      await tester.pumpWidget(searchHeader(1.8));
      expect(find.text('Date').hitTestable(), findsNothing);
      final row = find.byKey(const PageStorageKey('explore-filter-row'));
      for (var i = 0; i < 2; i++) {
        final swipe = await tester.startGesture(tester.getCenter(row));
        await swipe.moveBy(const Offset(-24, 0));
        await swipe.moveBy(const Offset(-240, 0));
        await swipe.moveBy(const Offset(-240, 0));
        await swipe.up();
        await tester.pumpAndSettle();
      }
      expect(find.text('Date').hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('lost reports accept finder responses without ownership proof', (
    tester,
  ) async {
    final user = UserModel(
      id: 'responder',
      name: 'Test student',
      email: 'student@g.batstate-u.edu.ph',
      role: 'student',
      createdAt: DateTime(2026),
    );
    await tester.pumpWidget(
      host(
        ClaimFormBottomSheet(
          item: report().copyWith(type: 'lost'),
          currentUser: user,
        ),
      ),
    );
    expect(find.text('I Found This Item'), findsOneWidget);
    expect(find.text('Send Finder Response'), findsOneWidget);
    expect(find.text('Ownership proof'), findsNothing);

    await tester.pumpWidget(
      host(
        ClaimFormBottomSheet(
          key: const ValueKey('found'),
          item: report(),
          currentUser: user,
        ),
      ),
    );
    expect(find.text('Claim This Item'), findsOneWidget);
    expect(find.text('Submit Claim'), findsOneWidget);
    expect(find.text('Ownership proof'), findsOneWidget);
  });

  for (final scale in [1.0, 2.0]) {
    testWidgets(
      'campus header and cards fit narrow screens at text scale $scale',
      (tester) async {
        tester.view.physicalSize = const Size(320, 800);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await tester.pumpWidget(
          host(
            SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    const CampusAppBarTitle(
                      name:
                          'A student with a very long university account name',
                    ),
                    const CampusWelcome(),
                    for (final status in ['open', 'claimed', 'returned'])
                      ItemCard(item: report(status: status)),
                  ],
                ),
              ),
            ),
            scale: scale,
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Safe at Library Front Desk'), findsNWidgets(2));
        expect(find.text('RETURNED'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets(
    'feed failure hides technical errors and retries with a fresh stream',
    (tester) async {
      var source = Stream<List<ItemModel>>.error(
        StateError('private backend details'),
      );
      var retries = 0;
      await tester.pumpWidget(
        host(
          StatefulBuilder(
            builder: (context, setState) => CampusReportFeed(
              itemsStream: source,
              type: 'found',
              searchQuery: '',
              selectedCategory: null,
              selectedLocation: null,
              selectedStatus: null,
              selectedDate: null,
              onResetFilters: () {},
              onRetry: () => setState(() {
                retries++;
                source = Stream.value([report()]);
              }),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Couldn’t load campus reports'), findsOneWidget);
      expect(find.textContaining('private backend details'), findsNothing);
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(retries, 1);
      expect(find.byType(ItemCard), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('search includes custody and empty results can reset filters', (
    tester,
  ) async {
    final source = Stream.value([report()]);
    var query = 'does not exist';
    await tester.pumpWidget(
      host(
        StatefulBuilder(
          builder: (context, setState) => CampusReportFeed(
            itemsStream: source,
            type: 'found',
            searchQuery: query,
            selectedCategory: null,
            selectedLocation: null,
            selectedStatus: null,
            selectedDate: null,
            onRetry: () {},
            onResetFilters: () => setState(() => query = 'library front desk'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('No matches just yet'), findsOneWidget);
    await tester.tap(find.text('Reset Search & Filters'));
    await tester.pumpAndSettle();
    expect(find.byType(ItemCard), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
