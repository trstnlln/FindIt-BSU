import 'dart:math' as math;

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

          LayoutBuilder(
            builder: (context, constraints) {
              const gap = 6.0;
              final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
              final width = math.max(
                (constraints.maxWidth - gap * 3) / 4,
                64 * textScale,
              );
              final filters = [
                _ExploreFilterTile(
                  icon: Icons.location_on_outlined,
                  label: 'Location',
                  value: selectedLocation,
                  onOpen: onPickLocation,
                  onClear: selectedLocation == null ? null : onClearLocation,
                ),
                _ExploreFilterTile(
                  icon: Icons.category_outlined,
                  label: 'Category',
                  value: selectedCategory,
                  onOpen: onPickCategory,
                  onClear: selectedCategory == null
                      ? null
                      : () => onCategoryChanged(null),
                ),
                _ExploreFilterTile(
                  icon: Icons.flag_outlined,
                  label: 'Status',
                  value: statusLabel ?? 'Open',
                  onOpen: onPickStatus,
                  onClear: selectedStatus == null ? null : onClearStatus,
                ),
                _ExploreFilterTile(
                  icon: Icons.calendar_today_outlined,
                  label: 'Date',
                  value: dateLabel,
                  onOpen: onPickDate,
                  onClear: selectedDate == null ? null : onClearDate,
                ),
              ];
              return SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: IntrinsicHeight(
                  child: Row(
                    spacing: gap,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final tile in filters)
                        SizedBox(width: width, child: tile),
                    ],
                  ),
                ),
              );
            },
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

class _ExploreFilterTile extends StatelessWidget {
  const _ExploreFilterTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.onOpen,
    required this.onClear,
  });

  final IconData icon;
  final String label;
  final String? value;
  final VoidCallback onOpen;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final red = theme.colorScheme.primary;
    final selected = onClear != null;
    return Material(
      color: selected ? AppTheme.rose : theme.colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: red.withValues(alpha: selected ? .36 : .18)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.passthrough,
        children: [
          Tooltip(
            message: value == null ? label : '$label: $value',
            excludeFromSemantics: true,
            child: InkWell(
              onTap: onOpen,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(4, 8, 4, 7),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(icon, size: 18, color: red),
                    const SizedBox(height: 4),
                    Text(
                      label,
                      maxLines: 1,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: red,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (value case final String text)
                      Text(
                        text,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelSmall,
                      ),
                  ],
                ),
              ),
            ),
          ),
          if (onClear case final VoidCallback clear)
            PositionedDirectional(
              top: 0,
              end: 0,
              child: IconButton(
                tooltip: 'Clear ${label.toLowerCase()} filter',
                onPressed: clear,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints.tightFor(
                  width: 28,
                  height: 32,
                ),
                icon: Icon(Icons.close_rounded, size: 14, color: red),
              ),
            ),
        ],
      ),
    );
  }
}
