import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../services/item_service.dart';
import '../../utils/helpers.dart';
import '../../widgets/alerts_bell.dart';
import '../../widgets/campus_header.dart';
import '../../widgets/campus_surfaces.dart';
import 'explore_result_tab.dart';
import 'explore_search_header.dart';

class ExploreFeed extends StatefulWidget {
  const ExploreFeed({super.key});

  @override
  State<ExploreFeed> createState() => _ExploreFeedState();
}

class _ExploreFeedState extends State<ExploreFeed> {
  final ItemService _itemService = ItemService();
  final TextEditingController _searchController = TextEditingController();
  Timer? _searchDebounce;

  String _searchQuery = '';
  String? _selectedCategory;
  String? _selectedLocation;
  String? _selectedStatus; // null = open
  DateTime? _selectedDate;

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    _searchDebounce?.cancel();
    final query = value.trim();
    if (query.isEmpty) {
      if (_searchQuery.isNotEmpty) setState(() => _searchQuery = '');
      return;
    }
    _searchDebounce = Timer(const Duration(milliseconds: 300), () {
      if (mounted) setState(() => _searchQuery = query);
    });
  }

  void _resetFilters() {
    _searchDebounce?.cancel();
    _searchController.clear();
    setState(() {
      _searchQuery = '';
      _selectedCategory = null;
      _selectedLocation = null;
      _selectedStatus = null;
      _selectedDate = null;
    });
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? now,
      firstDate: now.subtract(const Duration(days: 365)),
      lastDate: now,
      helpText: 'Filter items by date',
    );
    if (picked != null && mounted) {
      setState(() => _selectedDate = picked);
    }
  }

  void _showCategoryPicker() => _showFilterPicker(
    title: 'Filter by Category',
    clearLabel: 'All Categories',
    selected: _selectedCategory,
    options: itemCategories.map((name) => (value: name, label: name)).toList(),
    onSelect: (value) => setState(() => _selectedCategory = value),
  );

  void _showLocationPicker() => _showFilterPicker(
    title: 'Filter by Campus Location',
    clearLabel: 'All Locations',
    selected: _selectedLocation,
    options: campusLocations.map((name) => (value: name, label: name)).toList(),
    onSelect: (value) => setState(() => _selectedLocation = value),
  );

  void _showStatusPicker() => _showFilterPicker(
    title: 'Filter by Item Status',
    clearLabel: 'Open Only',
    selected: _selectedStatus,
    options: itemStatuses
        .where((status) => status['value'] != 'open')
        .map((status) => (value: status['value']!, label: status['label']!))
        .toList(),
    onSelect: (value) => setState(() => _selectedStatus = value),
    scrollable: false,
  );

  void _showFilterPicker({
    required String title,
    required String clearLabel,
    required String? selected,
    required List<({String value, String label})> options,
    required ValueChanged<String?> onSelect,
    bool scrollable = true,
  }) {
    final theme = Theme.of(context);
    showModalBottomSheet(
      context: context,
      isScrollControlled: scrollable,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        Widget option(String label, String? value, {Widget? leading}) {
          return ListTile(
            leading: leading,
            title: Text(label),
            trailing: selected == value
                ? Icon(Icons.check_rounded, color: theme.colorScheme.primary)
                : null,
            onTap: () {
              onSelect(value);
              Navigator.of(sheetContext).pop();
            },
          );
        }

        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                option(
                  clearLabel,
                  null,
                  leading: const Icon(Icons.clear_all_rounded),
                ),
                const Divider(height: 1),
                if (scrollable)
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.45,
                    ),
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: options.length,
                      itemBuilder: (_, index) {
                        final entry = options[index];
                        return option(entry.label, entry.value);
                      },
                    ),
                  )
                else
                  for (final entry in options) option(entry.label, entry.value),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().currentUser;
    return DefaultTabController(
      length: 2,
      child: NestedScrollView(
        headerSliverBuilder: (context, innerBoxIsScrolled) => [
          SliverAppBar(
            pinned: true,
            toolbarHeight:
                68 + (MediaQuery.textScalerOf(context).scale(18) - 18) * 2,
            title: CampusAppBarTitle(name: user?.name),
            actions: const [AlertsBell(), SizedBox(width: 12)],
          ),
          const SliverToBoxAdapter(child: CampusWelcome()),
          SliverToBoxAdapter(
            child: ValueListenableBuilder(
              valueListenable: _searchController,
              builder: (context, input, _) => ExploreSearchHeader(
                searchController: _searchController,
                searchQuery: input.text.trim(),
                selectedCategory: _selectedCategory,
                selectedLocation: _selectedLocation,
                selectedStatus: _selectedStatus,
                selectedDate: _selectedDate,
                onSearchChanged: _onSearchChanged,
                onCategoryChanged: (value) =>
                    setState(() => _selectedCategory = value),
                onClearLocation: () => setState(() => _selectedLocation = null),
                onClearStatus: () => setState(() => _selectedStatus = null),
                onClearDate: () => setState(() => _selectedDate = null),
                onPickCategory: _showCategoryPicker,
                onPickLocation: _showLocationPicker,
                onPickStatus: _showStatusPicker,
                onPickDate: _pickDate,
                onReset: _resetFilters,
              ),
            ),
          ),
          SliverPersistentHeader(
            pinned: true,
            delegate: _FeedTabs(
              height: CampusTabs.heightOf(context) + 10,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 4),
                child: const CampusTabs(labels: ['Lost Items', 'Found Items']),
              ),
            ),
          ),
        ],
        body: TabBarView(
          children: [
            for (final type in ['lost', 'found'])
              ExploreResultTab(
                key: ValueKey(type),
                itemService: _itemService,
                type: type,
                query: _searchQuery,
                category: _selectedCategory,
                location: _selectedLocation,
                status: _selectedStatus,
                date: _selectedDate,
                onResetFilters: _resetFilters,
              ),
          ],
        ),
      ),
    );
  }
}

class _FeedTabs extends SliverPersistentHeaderDelegate {
  final Widget child;
  final double height;
  const _FeedTabs({required this.child, required this.height});
  @override
  double get minExtent => height;
  @override
  double get maxExtent => height;
  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) => Material(color: Theme.of(context).scaffoldBackgroundColor, child: child);
  @override
  bool shouldRebuild(covariant _FeedTabs oldDelegate) =>
      height != oldDelegate.height || child != oldDelegate.child;
}
