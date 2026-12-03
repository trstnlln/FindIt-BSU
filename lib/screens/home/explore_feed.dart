import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/item_model.dart';
import '../../providers/auth_provider.dart';
import '../../services/community_service.dart';
import '../../services/item_service.dart';
import '../../utils/helpers.dart';
import '../../widgets/alerts_bell.dart';
import '../../widgets/campus_header.dart';
import '../../widgets/campus_report_feed.dart';

class ExploreFeed extends StatefulWidget {
  const ExploreFeed({super.key});

  @override
  State<ExploreFeed> createState() => _ExploreFeedState();
}

class _ExploreFeedState extends State<ExploreFeed> {
  final ItemService _itemService = ItemService();
  late Stream<List<ItemModel>> _lostItems = _itemService.getItemsStream(
    type: 'lost',
  );
  late Stream<List<ItemModel>> _foundItems = _itemService.getItemsStream(
    type: 'found',
  );
  final TextEditingController _searchController = TextEditingController();

  String _searchQuery = '';
  String? _selectedCategory;
  String? _selectedLocation;
  String? _selectedStatus; // null = All, 'open', 'claimed', 'returned'
  DateTime? _selectedDate;

  bool get _hasActiveFilters =>
      _searchQuery.isNotEmpty ||
      _selectedCategory != null ||
      _selectedLocation != null ||
      _selectedStatus != null ||
      _selectedDate != null;

  int get _activeFilterCount {
    int count = 0;
    if (_selectedCategory != null) count++;
    if (_selectedLocation != null) count++;
    if (_selectedStatus != null) count++;
    if (_selectedDate != null) count++;
    return count;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _retryFeed() {
    setState(() {
      _lostItems = _itemService.getItemsStream(type: 'lost');
      _foundItems = _itemService.getItemsStream(type: 'found');
    });
  }

  void _resetFilters() {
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
    clearLabel: 'All Statuses (Open, Claimed, Returned)',
    selected: _selectedStatus,
    options: itemStatuses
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
    final colorScheme = Theme.of(context).colorScheme;
    final user = context.watch<AuthProvider>().currentUser;
    return DefaultTabController(
      length: 2,
      child: NestedScrollView(
        headerSliverBuilder: (context, innerBoxIsScrolled) => [
          SliverAppBar(
            pinned: true,
            toolbarHeight:
                72 + (MediaQuery.textScalerOf(context).scale(18) - 18) * 2,
            title: CampusAppBarTitle(name: user?.name),
            actions: const [AlertsBell(), SizedBox(width: 12)],
          ),
          const SliverToBoxAdapter(child: CampusWelcome()),
          SliverToBoxAdapter(child: _buildSearchAndFilterHeader(colorScheme)),
          SliverPersistentHeader(
            pinned: true,
            delegate: _FeedTabs(
              height: 56 + (MediaQuery.textScalerOf(context).scale(14) - 14),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 4),
                child: TabBar(
                  dividerHeight: 0,
                  indicator: BoxDecoration(
                    color: colorScheme.primary,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  labelColor: colorScheme.onPrimary,
                  unselectedLabelColor: colorScheme.onSurfaceVariant,
                  tabs: const [
                    Tab(text: 'Lost Items'),
                    Tab(text: 'Found Items'),
                  ],
                ),
              ),
            ),
          ),
        ],
        body: TabBarView(
          children: [
            for (final type in ['lost', 'found'])
              CampusReportFeed(
                key: ValueKey(type),
                itemsStream: type == 'lost' ? _lostItems : _foundItems,
                type: type,
                searchQuery: _searchQuery,
                selectedCategory: _selectedCategory,
                selectedLocation: _selectedLocation,
                selectedStatus: _selectedStatus,
                selectedDate: _selectedDate,
                onResetFilters: _resetFilters,
                onRetry: _retryFeed,
              ),
          ],
        ),
      ),
    );
  }

  /// Search input field and horizontally scrollable filter chips.
  Widget _buildSearchAndFilterHeader(ColorScheme colorScheme) {
    final dateLabel = _selectedDate != null
        ? '${_selectedDate!.month}/${_selectedDate!.day}/${_selectedDate!.year}'
        : null;

    final statusLabel = _selectedStatus != null
        ? itemStatuses.firstWhere((s) => s['value'] == _selectedStatus)['label']
        : null;

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        border: Border(
          bottom: BorderSide(
            color: colorScheme.outlineVariant.withValues(alpha: 0.3),
          ),
        ),
      ),
      child: Column(
        children: [
          // ── Search TextField ────────────────────────────────────────
          TextField(
            controller: _searchController,
            textInputAction: TextInputAction.search,
            onChanged: (val) => setState(() => _searchQuery = val.trim()),
            decoration: InputDecoration(
              hintText: 'Search items or places',
              labelText: 'Search campus reports',
              floatingLabelBehavior: FloatingLabelBehavior.auto,
              hintStyle: TextStyle(
                fontSize: 13,
                color: colorScheme.onSurfaceVariant.withValues(alpha: 0.8),
              ),
              prefixIcon: const Icon(Icons.search_rounded, size: 20),
              suffixIcon: _searchQuery.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear_rounded, size: 18),
                      tooltip: 'Clear search',
                      onPressed: () {
                        _searchController.clear();
                        setState(() => _searchQuery = '');
                      },
                    )
                  : null,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 10,
              ),
              filled: true,
              fillColor: colorScheme.surfaceContainerHighest.withValues(
                alpha: 0.45,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
            ),
          ),

          const SizedBox(height: 8),

          // ── Filter Chips Bar ────────────────────────────────────────
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                ActionChip(
                  avatar: const Icon(Icons.bookmark_add_outlined, size: 18),
                  label: const Text('Save search'),
                  onPressed: () async {
                    try {
                      await CommunityService().saveSearch(
                        query: _searchQuery,
                        category: _selectedCategory,
                        location: _selectedLocation,
                      );
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Search saved. Open it from Profile → Saved searches.',
                            ),
                          ),
                        );
                      }
                    } catch (_) {
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Enter a keyword or choose a category/location, then try saving again.',
                            ),
                          ),
                        );
                      }
                    }
                  },
                ),
                const SizedBox(width: 8),
                // Category Filter Chip
                FilterChip(
                  avatar: Icon(
                    Icons.category_outlined,
                    size: 15,
                    color: _selectedCategory != null
                        ? colorScheme.primary
                        : colorScheme.onSurfaceVariant,
                  ),
                  label: Text(
                    _selectedCategory != null
                        ? 'Cat: $_selectedCategory'
                        : 'Category',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: _selectedCategory != null
                          ? FontWeight.bold
                          : FontWeight.normal,
                    ),
                  ),
                  selected: _selectedCategory != null,
                  onSelected: (_) => _showCategoryPicker(),
                  showCheckmark: false,
                  deleteIcon: _selectedCategory != null
                      ? const Icon(Icons.close_rounded, size: 14)
                      : null,
                  onDeleted: _selectedCategory != null
                      ? () => setState(() => _selectedCategory = null)
                      : null,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),

                const SizedBox(width: 8),

                // Location Filter Chip
                FilterChip(
                  avatar: Icon(
                    Icons.location_on_outlined,
                    size: 15,
                    color: _selectedLocation != null
                        ? colorScheme.primary
                        : colorScheme.onSurfaceVariant,
                  ),
                  label: Text(
                    _selectedLocation != null
                        ? 'Loc: $_selectedLocation'
                        : 'Location',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: _selectedLocation != null
                          ? FontWeight.bold
                          : FontWeight.normal,
                    ),
                  ),
                  selected: _selectedLocation != null,
                  onSelected: (_) => _showLocationPicker(),
                  showCheckmark: false,
                  deleteIcon: _selectedLocation != null
                      ? const Icon(Icons.close_rounded, size: 14)
                      : null,
                  onDeleted: _selectedLocation != null
                      ? () => setState(() => _selectedLocation = null)
                      : null,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),

                const SizedBox(width: 8),

                // Status Filter Chip
                FilterChip(
                  avatar: Icon(
                    Icons.flag_outlined,
                    size: 15,
                    color: _selectedStatus != null
                        ? colorScheme.primary
                        : colorScheme.onSurfaceVariant,
                  ),
                  label: Text(
                    statusLabel != null ? 'Status: $statusLabel' : 'Status',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: _selectedStatus != null
                          ? FontWeight.bold
                          : FontWeight.normal,
                    ),
                  ),
                  selected: _selectedStatus != null,
                  onSelected: (_) => _showStatusPicker(),
                  showCheckmark: false,
                  deleteIcon: _selectedStatus != null
                      ? const Icon(Icons.close_rounded, size: 14)
                      : null,
                  onDeleted: _selectedStatus != null
                      ? () => setState(() => _selectedStatus = null)
                      : null,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),

                const SizedBox(width: 8),

                // Date Filter Chip
                FilterChip(
                  avatar: Icon(
                    Icons.calendar_today_outlined,
                    size: 14,
                    color: _selectedDate != null
                        ? colorScheme.primary
                        : colorScheme.onSurfaceVariant,
                  ),
                  label: Text(
                    dateLabel != null ? 'Date: $dateLabel' : 'Date',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: _selectedDate != null
                          ? FontWeight.bold
                          : FontWeight.normal,
                    ),
                  ),
                  selected: _selectedDate != null,
                  onSelected: (_) => _pickDate(),
                  showCheckmark: false,
                  deleteIcon: _selectedDate != null
                      ? const Icon(Icons.close_rounded, size: 14)
                      : null,
                  onDeleted: _selectedDate != null
                      ? () => setState(() => _selectedDate = null)
                      : null,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),

                // Clear All Filters Chip (if active)
                if (_hasActiveFilters) ...[
                  const SizedBox(width: 8),
                  ActionChip(
                    avatar: Icon(
                      Icons.restart_alt_rounded,
                      size: 16,
                      color: colorScheme.error,
                    ),
                    label: Text(
                      'Clear (${_activeFilterCount + (_searchQuery.isNotEmpty ? 1 : 0)})',
                      style: TextStyle(
                        fontSize: 12,
                        color: colorScheme.error,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    onPressed: _resetFilters,
                    backgroundColor: colorScheme.errorContainer.withValues(
                      alpha: 0.3,
                    ),
                    side: BorderSide(
                      color: colorScheme.error.withValues(alpha: 0.4),
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (_hasActiveFilters)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      [
                        if (_searchQuery.isNotEmpty) '“$_searchQuery”',
                        ?_selectedCategory,
                        ?_selectedLocation,
                        ?statusLabel,
                        ?dateLabel,
                      ].join(' • '),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                  TextButton(
                    onPressed: _resetFilters,
                    child: const Text('Clear all'),
                  ),
                ],
              ),
            ),
        ],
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
