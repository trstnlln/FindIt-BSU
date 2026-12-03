import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/item_model.dart';
import '../../providers/auth_provider.dart';
import '../../services/community_service.dart';
import '../../services/item_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/helpers.dart';
import '../../widgets/alerts_bell.dart';
import '../../widgets/campus_header.dart';
import '../../widgets/campus_report_feed.dart';
import '../../widgets/campus_surfaces.dart';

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
                68 + (MediaQuery.textScalerOf(context).scale(18) - 18) * 2,
            title: CampusAppBarTitle(name: user?.name),
            actions: const [AlertsBell(), SizedBox(width: 12)],
          ),
          const SliverToBoxAdapter(child: CampusWelcome()),
          SliverToBoxAdapter(child: _buildSearchAndFilterHeader(colorScheme)),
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
              suffixIcon: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (_searchQuery.isNotEmpty)
                    IconButton(
                      icon: const Icon(Icons.clear_rounded, size: 18),
                      tooltip: 'Clear search',
                      onPressed: () {
                        _searchController.clear();
                        setState(() => _searchQuery = '');
                      },
                    ),
                  IconButton(
                    icon: const Icon(Icons.filter_list_rounded),
                    tooltip: 'Filter by category',
                    onPressed: _showCategoryPicker,
                  ),
                ],
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 10,
              ),
              filled: true,
              fillColor: AppTheme.rose.withValues(alpha: .55),
            ),
          ),

          const SizedBox(height: 8),

          // ── Filter Chips Bar ────────────────────────────────────────
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                ChoiceChip(
                  label: const Text('All'),
                  selected: !_hasActiveFilters,
                  showCheckmark: false,
                  onSelected: (_) => _resetFilters(),
                  shape: const StadiumBorder(),
                  side: BorderSide.none,
                  backgroundColor: AppTheme.tabTrack,
                  selectedColor: colorScheme.primary,
                  labelStyle: TextStyle(
                    color: _hasActiveFilters
                        ? colorScheme.primary
                        : colorScheme.onPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                for (final (category, label) in const [
                  ('Bags / Wallets', 'Bags'),
                  ('Electronics', 'Electronics'),
                  ('ID / Cards', 'IDs/Cards'),
                ]) ...[
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: Text(label),
                    selected: _selectedCategory == category,
                    showCheckmark: false,
                    onSelected: (selected) => setState(
                      () => _selectedCategory = selected ? category : null,
                    ),
                    shape: const StadiumBorder(),
                    side: BorderSide.none,
                    backgroundColor: AppTheme.tabTrack,
                    selectedColor: colorScheme.primary,
                    labelStyle: TextStyle(
                      color: _selectedCategory == category
                          ? colorScheme.onPrimary
                          : colorScheme.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
                const SizedBox(width: 8),
                _ExploreFilterChip(
                  icon: Icons.location_on_outlined,
                  label: _selectedLocation == null
                      ? 'Location'
                      : 'Loc: $_selectedLocation',
                  onOpen: _showLocationPicker,
                  onClear: _selectedLocation == null
                      ? null
                      : () => setState(() => _selectedLocation = null),
                ),
                const SizedBox(width: 8),
                _ExploreFilterChip(
                  icon: Icons.category_outlined,
                  label: _selectedCategory == null
                      ? 'Category'
                      : 'Cat: $_selectedCategory',
                  onOpen: _showCategoryPicker,
                  onClear: _selectedCategory == null
                      ? null
                      : () => setState(() => _selectedCategory = null),
                ),
                const SizedBox(width: 8),
                _ExploreFilterChip(
                  icon: Icons.flag_outlined,
                  label: statusLabel == null
                      ? 'Status'
                      : 'Status: $statusLabel',
                  onOpen: _showStatusPicker,
                  onClear: _selectedStatus == null
                      ? null
                      : () => setState(() => _selectedStatus = null),
                ),
                const SizedBox(width: 8),
                _ExploreFilterChip(
                  icon: Icons.calendar_today_outlined,
                  iconSize: 14,
                  label: dateLabel == null ? 'Date' : 'Date: $dateLabel',
                  onOpen: _pickDate,
                  onClear: _selectedDate == null
                      ? null
                      : () => setState(() => _selectedDate = null),
                ),

                const SizedBox(width: 8),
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

class _ExploreFilterChip extends StatelessWidget {
  const _ExploreFilterChip({
    required this.icon,
    required this.label,
    required this.onOpen,
    required this.onClear,
    this.iconSize = 15,
  });

  final IconData icon;
  final String label;
  final VoidCallback onOpen;
  final VoidCallback? onClear;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final selected = onClear != null;
    return FilterChip(
      avatar: Icon(
        icon,
        size: iconSize,
        color: selected ? colors.primary : colors.onSurfaceVariant,
      ),
      label: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: selected ? FontWeight.bold : FontWeight.normal,
        ),
      ),
      selected: selected,
      onSelected: (_) => onOpen(),
      showCheckmark: false,
      deleteIcon: selected ? const Icon(Icons.close_rounded, size: 14) : null,
      onDeleted: onClear,
      shape: const StadiumBorder(),
      side: BorderSide.none,
      backgroundColor: AppTheme.tabTrack,
    );
  }
}
