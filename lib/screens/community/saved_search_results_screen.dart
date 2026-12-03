import 'package:flutter/material.dart';

import '../../models/item_model.dart';
import '../../services/item_service.dart';
import '../../widgets/item_card.dart';
import '../../widgets/empty_state_view.dart';
import '../../widgets/campus_page.dart';
import '../../widgets/campus_motion.dart';

bool savedSearchMatches(Map<String, dynamic> search, ItemModel item) {
  if (item.archived || item.status != 'open') return false;
  if (search['category'] != null && search['category'] != item.category) {
    return false;
  }
  if (search['location'] != null && search['location'] != item.location) {
    return false;
  }
  final text =
      '${item.title} ${item.description} ${item.category} ${item.location} ${item.specificLocation ?? ''}'
          .toLowerCase();
  final query = (search['query'] as String? ?? '').trim().toLowerCase();
  if (query.isEmpty) {
    return search['category'] != null || search['location'] != null;
  }
  return query.split(RegExp(r'\s+')).every(text.contains);
}

class SavedSearchResultsScreen extends StatefulWidget {
  final Map<String, dynamic> search;
  const SavedSearchResultsScreen({super.key, required this.search});
  @override
  State<SavedSearchResultsScreen> createState() =>
      _SavedSearchResultsScreenState();
}

class _SavedSearchResultsScreenState extends State<SavedSearchResultsScreen> {
  late final _items = ItemService().getItemsStream();
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: campusPageBar(context, 'Saved search results'),
    body: StreamBuilder(
      stream: _items,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const EmptyStateView(
            icon: Icons.sync_problem_rounded,
            title: 'Could not load results',
            subtitle: 'Reopen this saved search to retry.',
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final items = snapshot.data!
            .where((item) => savedSearchMatches(widget.search, item))
            .toList();
        if (items.isEmpty) {
          return const EmptyStateView(
            icon: Icons.search_off,
            title: 'No open matches yet',
            subtitle:
                'Your search is saved. Reopen this saved search to check for new matches.',
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          itemCount: items.length + 1,
          separatorBuilder: (_, _) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            if (index > 0) return ItemCard(item: items[index - 1]);
            return CampusEntrance(
              child: CampusCallout(
                icon: Icons.saved_search,
                message:
                    '${items.length} open ${items.length == 1 ? 'match' : 'matches'}',
              ),
            );
          },
        );
      },
    ),
  );
}
