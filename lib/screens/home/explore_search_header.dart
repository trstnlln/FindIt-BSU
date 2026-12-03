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

          SingleChildScrollView(
            key: const PageStorageKey('explore-filter-row'),
            scrollDirection: Axis.horizontal,
            child: Row(
              spacing: 8,
              children: [
                _ExploreFilterChip(
                  icon: Icons.location_on_outlined,
                  label: selectedLocation == null
                      ? 'Location'
                      : 'Location: $selectedLocation',
                  onOpen: onPickLocation,
                  onClear: selectedLocation == null ? null : onClearLocation,
                ),
                _ExploreFilterChip(
                  icon: Icons.category_outlined,
                  label: selectedCategory == null
                      ? 'Category'
                      : 'Category: $selectedCategory',
                  onOpen: onPickCategory,
                  onClear: selectedCategory == null
                      ? null
                      : () => onCategoryChanged(null),
                ),
                _ExploreFilterChip(
                  icon: Icons.flag_outlined,
                  label: statusLabel == null
                      ? 'Status: Open'
                      : 'Status: $statusLabel',
                  onOpen: onPickStatus,
                  onClear: selectedStatus == null ? null : onClearStatus,
                ),
                _ExploreFilterChip(
                  icon: Icons.calendar_today_outlined,
                  iconSize: 14,
                  label: dateLabel == null ? 'Date' : 'Date: $dateLabel',
                  onOpen: onPickDate,
                  onClear: selectedDate == null ? null : onClearDate,
                ),
              ],
            ),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: Wrap(
              children: [
                if (_hasActiveFilters)
                  TextButton(
                    onPressed: onReset,
                    child: const Text('Clear all'),
                  ),
                TextButton.icon(
                  icon: const Icon(Icons.bookmark_add_outlined, size: 18),
                  label: const Text('Save search'),
                  onPressed: () => _saveSearch(context),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _saveSearch(BuildContext context) async {
    String message;
    try {
      await CommunityService().saveSearch(
        query: searchQuery,
        category: selectedCategory,
        location: selectedLocation,
      );
      message = 'Search saved. Open it from Profile → Saved searches.';
    } catch (_) {
      message = 'Enter a keyword or choose a category/location, then try saving again.';
    }
    if (context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    }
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
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 280),
      child: Tooltip(
        message: label,
        excludeFromSemantics: true,
        child: FilterChip(
          avatar: Icon(icon, size: iconSize, color: colors.primary),
          label: Text(
            label,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: colors.primary,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
            ),
          ),
          selected: selected,
          onSelected: (_) => onOpen(),
          showCheckmark: false,
          deleteIcon: selected
              ? Icon(Icons.close_rounded, size: 16, color: colors.primary)
              : null,
          onDeleted: onClear,
          shape: const StadiumBorder(),
          side: BorderSide(
            color: colors.primary.withValues(alpha: selected ? 0.42 : 0.18),
          ),
          backgroundColor: colors.surface,
          selectedColor: AppTheme.rose,
        ),
      ),
    );
  }
}
