import 'package:flutter/material.dart';

import '../../models/item_model.dart';
import '../../services/item_service.dart';
import '../../widgets/campus_report_feed.dart';
import 'paged_explore_feed.dart';

class ExploreResultTab extends StatefulWidget {
  const ExploreResultTab({
    super.key,
    required this.itemService,
    required this.type,
    required this.query,
    required this.category,
    required this.location,
    required this.status,
    required this.date,
    required this.onResetFilters,
  });

  final ItemService itemService;
  final String type;
  final String query;
  final String? category;
  final String? location;
  final String? status;
  final DateTime? date;
  final VoidCallback onResetFilters;

  @override
  State<ExploreResultTab> createState() => _ExploreResultTabState();
}

class _ExploreResultTabState extends State<ExploreResultTab>
    with AutomaticKeepAliveClientMixin {
  late var _searchResults = _watchSearch();

  @override
  bool get wantKeepAlive => true;

  @override
  void didUpdateWidget(covariant ExploreResultTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.type != widget.type ||
        oldWidget.itemService != widget.itemService) {
      _searchResults = _watchSearch();
    }
  }

  // Match category and location on the same stream so filters still find older
  // reports with different capitalization.
  Stream<List<ItemModel>> _watchSearch() =>
      widget.itemService.getItemsStream(type: widget.type);

  @override
  Widget build(BuildContext context) {
    super.build(context);
    if (widget.query.isEmpty &&
        widget.category == null &&
        widget.location == null &&
        widget.date == null) {
      return PagedExploreFeed(
        key: ValueKey(widget.status),
        itemService: widget.itemService,
        type: widget.type,
        selectedStatus: widget.status,
        onResetFilters: widget.onResetFilters,
      );
    }

    return CampusReportFeed(
      itemsStream: _searchResults,
      type: widget.type,
      searchQuery: widget.query,
      selectedCategory: widget.category,
      selectedLocation: widget.location,
      selectedStatus: widget.status,
      selectedDate: widget.date,
      onResetFilters: widget.onResetFilters,
      onRetry: () => setState(() => _searchResults = _watchSearch()),
    );
  }
}
