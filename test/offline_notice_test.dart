import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:finditbsu_app/utils/report_thumbnail.dart';
import 'package:finditbsu_app/widgets/offline_notice.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class TestConnectivity implements Connectivity {
  final changes = StreamController<List<ConnectivityResult>>.broadcast();

  @override
  Future<List<ConnectivityResult>> checkConnectivity() async => [
    ConnectivityResult.wifi,
  ];

  @override
  Stream<List<ConnectivityResult>> get onConnectivityChanged => changes.stream;
}

void main() {
  testWidgets(
    'offline notice appears and clears without replacing the screen',
    (tester) async {
      final connectivity = TestConnectivity();
      addTearDown(connectivity.changes.close);
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) =>
              OfflineNotice(connectivity: connectivity, child: child!),
          home: const Scaffold(body: TextField()),
        ),
      );
      await tester.enterText(find.byType(TextField), 'Unfinished report');
      expect(find.text('No internet connection'), findsNothing);
      connectivity.changes.add([ConnectivityResult.none]);
      await tester.pumpAndSettle();
      expect(find.text('No internet connection'), findsOneWidget);
      expect(find.text('Unfinished report'), findsOneWidget);
      connectivity.changes.add([ConnectivityResult.mobile]);
      await tester.pumpAndSettle();
      expect(find.text('No internet connection'), findsNothing);
      expect(find.text('Unfinished report'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  test('thumbnail URLs resize versioned public Cloudinary images', () {
    const image =
        'https://res.cloudinary.com/findit/image/upload/v2026/campus%20bag.jpg';
    final thumb = Uri.parse(reportThumbnailUrl(image, size: 240)!);
    expect(thumb.pathSegments, [
      'findit',
      'image',
      'upload',
      'c_limit,w_240,h_240',
      'q_auto,f_auto',
      'v2026',
      'campus bag.jpg',
    ]);
    for (final original in [
      null,
      'https://example.org/asset.jpg',
      'https://res.cloudinary.com/findit/image/upload/s--signed--/v2026/bag.jpg',
    ]) {
      expect(reportThumbnailUrl(original, size: 240), original);
    }
  });
}
