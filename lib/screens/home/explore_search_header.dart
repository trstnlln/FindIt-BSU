import 'package:flutter/material.dart';

import '../../services/community_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/helpers.dart';

class ExploreSearchHeader extends StatelessWidget {
  const ExploreSearchHeader({
    super.key,
    required this.searchController,
    required this.searchQuery,
    required this.selectedCategory,
    required this.selectedLocation,
    required this.selectedStatus,
    required this.selectedDate,
    required this.onSearchChanged,
    required this.onCategoryChanged,
    required this.onClearLocation,
    required this.onClearStatus,
    required this.onClearDate,
    required this.onPickCategory,
    required this.onPickLocation,
    required this.onPickStatus,
    required this.onPickDate,
    required this.onReset,
  });

  final TextEditingController searchController;
  final String searchQuery;
  final String? selectedCategory;
  final String? selectedLocation;
  final String? selectedStatus;
  final DateTime? selectedDate;
  final ValueChanged<String> onSearchChanged;
  final ValueChanged<String?> onCategoryChanged;
  final VoidCallback onClearLocation;
  final VoidCallback onClearStatus;
  final VoidCallback onClearDate;
  final VoidCallback onPickCategory;
  final VoidCallback onPickLocation;
  final VoidCallback onPickStatus;
  final VoidCallback onPickDate;
  final VoidCallback onReset;

  bool get _hasActiveFilters =>
      searchQuery.isNotEmpty ||
      selectedCategory != null ||
      selectedLocation != null ||
      selectedStatus != null ||
      selectedDate != null;

  int get _activeFilterCount {
    int count = 0;
    if (selectedCategory != null) count++;
    if (selectedLocation != null) count++;
    if (selectedStatus != null) count++;
    if (selectedDate != null) count++;
    return count;
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final dateLabel = selectedDate != null
        ? '${selectedDate!.month}/${selectedDate!.day}/${selectedDate!.year}'
        : null;

    final statusLabel = selectedStatus != null
        ? itemStatuses.firstWhere((s) => s['value'] == selectedStatus)['label']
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
            controller: searchController,
            textInputAction: TextInputAction.search,
            onChanged: onSearchChanged,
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
                  if (searchQuery.isNotEmpty)
                    IconButton(
                      icon: const Icon(Icons.clear_rounded, size: 18),
                      tooltip: 'Clear search',
                      onPressed: () {
                        searchController.clear();
                        onSearchChanged('');
                      },
                    ),
                  IconButton(
                    icon: const Icon(Icons.filter_list_rounded),
                    tooltip: 'Filter by category',
                    onPressed: onPickCategory,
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
                  onSelected: (_) => onReset(),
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
                    selected: selectedCategory == category,
                    showCheckmark: false,
                    onSelected: (selected) =>
                        onCategoryChanged(selected ? category : null),
                    shape: const StadiumBorder(),
                    side: BorderSide.none,
                    backgroundColor: AppTheme.tabTrack,
                    selectedColor: colorScheme.primary,
                    labelStyle: TextStyle(
                      color: selectedCategory == category
                          ? colorScheme.onPrimary
                          : colorScheme.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
                const SizedBox(width: 8),
                _ExploreFilterChip(
                  icon: Icons.location_on_outlined,
                  label: selectedLocation == null
                      ? 'Location'
                      : 'Loc: $selectedLocation',
                  onOpen: onPickLocation,
                  onClear: selectedLocation == null ? null : onClearLocation,
                ),
                const SizedBox(width: 8),
                _ExploreFilterChip(
                  icon: Icons.category_outlined,
                  label: selectedCategory == null
                      ? 'Category'
                      : 'Cat: $selectedCategory',
                  onOpen: onPickCategory,
                  onClear: selectedCategory == null
                      ? null
                      : () => onCategoryChanged(null),
                ),
                const SizedBox(width: 8),
                _ExploreFilterChip(
                  icon: Icons.flag_outlined,
                  label: statusLabel == null
                      ? 'Status'
                      : 'Status: $statusLabel',
                  onOpen: onPickStatus,
                  onClear: selectedStatus == null ? null : onClearStatus,
                ),
                const SizedBox(width: 8),
                _ExploreFilterChip(
                  icon: Icons.calendar_today_outlined,
                  iconSize: 14,
                  label: dateLabel == null ? 'Date' : 'Date: $dateLabel',
                  onOpen: onPickDate,
                  onClear: selectedDate == null ? null : onClearDate,
                ),

                const SizedBox(width: 8),
                ActionChip(
                  avatar: const Icon(Icons.bookmark_add_outlined, size: 18),
                  label: const Text('Save search'),
                  onPressed: () async {
                    try {
                      await CommunityService().saveSearch(
                        query: searchQuery,
                        category: selectedCategory,
                        location: selectedLocation,
                      );
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Search saved. Open it from Profile → Saved searches.',
                            ),
                          ),
                        );
                      }
                    } catch (_) {
                      if (context.mounted) {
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
                      'Clear (${_activeFilterCount + (searchQuery.isNotEmpty ? 1 : 0)})',
                      style: TextStyle(
                        fontSize: 12,
                        color: colorScheme.error,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    onPressed: onReset,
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
                        if (searchQuery.isNotEmpty) '“$searchQuery”',
                        ?selectedCategory,
                        ?selectedLocation,
                        ?statusLabel,
                        ?dateLabel,
                      ].join(' • '),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                  TextButton(
                    onPressed: onReset,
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
