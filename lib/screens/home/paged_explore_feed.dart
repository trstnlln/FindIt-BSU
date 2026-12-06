import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../models/item_model.dart';
import '../../services/item_service.dart';
import '../../widgets/campus_report_feed.dart';

class PagedExploreFeed extends StatefulWidget {
  const PagedExploreFeed({
    super.key,
    required this.itemService,
    required this.type,
    required this.selectedStatus,
    required this.onResetFilters,
  });

  final ItemService itemService;
  final String type;
  final String? selectedStatus;
  final VoidCallback onResetFilters;

  @override
  State<PagedExploreFeed> createState() => _PagedExploreFeedState();
}

class _PagedExploreFeedState extends State<PagedExploreFeed> {
  static const _pageSize = 30;
  late final _query = widget.itemService.exploreReports(
    widget.type,
    widget.selectedStatus ?? 'open',
  );
  late var _head = _query.limit(_pageSize).snapshots();
  late var _fallback = widget.itemService.getItemsStream(type: widget.type);
  final _older = <List<QueryDocumentSnapshot<Map<String, dynamic>>>>[];
  final _listeners =
      <StreamSubscription<QuerySnapshot<Map<String, dynamic>>>>[];
  QueryDocumentSnapshot<Map<String, dynamic>>? _headBoundary;
  QueryDocumentSnapshot<Map<String, dynamic>>? _cursor;
  bool _hasMore = true;
  bool _loadingOlder = false;
  bool _olderError = false;

  Future<void> _loadMore(
    QueryDocumentSnapshot<Map<String, dynamic>> after,
  ) async {
    setState(() {
      _loadingOlder = true;
      _olderError = false;
    });
    try {
      final query = _query.startAfterDocument(after);
      final next = await query
          .limit(_pageSize)
          .get(const GetOptions(source: Source.server));
      if (!mounted) return;
      final docs = next.docs;
      if (docs.isNotEmpty) {
        if (_cursor == null) {
          // Freeze the boundary once older reports are loaded. New reports in
          // the live first range can no longer push items into a pagination gap.
          _headBoundary = after;
          _head = _query.endAtDocument(after).snapshots();
        }
        final index = _older.length;
        _older.add(docs);
        _cursor = docs.last;
        _listeners.add(
          query
              .endAtDocument(docs.last)
              .snapshots()
              .listen(
                (snapshot) {
                  if (mounted) setState(() => _older[index] = snapshot.docs);
                },
                onError: (Object error) {
                  if (mounted) setState(() => _olderError = true);
                },
              ),
        );
      }
      setState(() => _hasMore = docs.length == _pageSize);
    } catch (_) {
      if (mounted) setState(() => _olderError = true);
    } finally {
      if (mounted) setState(() => _loadingOlder = false);
    }
  }

  @override
  void dispose() {
    for (final listener in _listeners) {
      unawaited(listener.cancel());
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => StreamBuilder(
    stream: _head,
    builder: (context, snapshot) {
      // Roll out Hosting and Firestore indexes independently. Older indexes
      // can still serve the original feed while the new ones are building.
      final error = snapshot.error;
      if (error is FirebaseException && error.code == 'failed-precondition') {
        return CampusReportFeed(
          itemsStream: _fallback,
          type: widget.type,
          selectedStatus: widget.selectedStatus,
          searchQuery: '',
          selectedCategory: null,
          selectedLocation: null,
          selectedDate: null,
          onResetFilters: widget.onResetFilters,
          onRetry: () => setState(
            () => _fallback = widget.itemService.getItemsStream(
              type: widget.type,
            ),
          ),
        );
      }

      final head = snapshot.data?.docs;
      final seen = <String>{};
      final items = [
        for (final docs in [?head, ..._older])
          for (final doc in docs)
            if (seen.add(doc.id)) ItemModel.fromMap(doc.data(), doc.id),
      ];
      final after = _cursor ?? (head?.lastOrNull);
      final canLoadMore =
          after != null &&
          _hasMore &&
          (_cursor != null || (head?.length ?? 0) >= _pageSize);
      final page = error != null
          ? AsyncSnapshot<List<ItemModel>>.withError(
              snapshot.connectionState,
              error,
            )
          : AsyncSnapshot.withData(
              head == null ? snapshot.connectionState : ConnectionState.active,
              items,
            );

      return CampusReportFeed.page(
        page: page,
        type: widget.type,
        selectedStatus: widget.selectedStatus,
        onResetFilters: widget.onResetFilters,
        onRetry: () => setState(
          () => _head = _cursor == null
              ? _query.limit(_pageSize).snapshots()
              : _query.endAtDocument(_headBoundary!).snapshots(),
        ),
        footer: canLoadMore
            ? Center(
                child: OutlinedButton(
                  onPressed: _loadingOlder ? null : () => _loadMore(after),
                  child: Text(
                    _loadingOlder
                        ? 'Loading…'
                        : _olderError
                        ? 'Retry loading older reports'
                        : 'Load older reports',
                  ),
                ),
              )
            : null,
      );
    },
  );
}
