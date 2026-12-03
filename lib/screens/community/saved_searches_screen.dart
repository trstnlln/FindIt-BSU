import 'package:flutter/material.dart';

import '../../services/community_service.dart';
import '../../widgets/empty_state_view.dart';
import '../../widgets/campus_page.dart';
import '../../widgets/campus_motion.dart';
import 'saved_search_results_screen.dart';

class SavedSearchesScreen extends StatefulWidget {
  const SavedSearchesScreen({super.key});
  @override
  State<SavedSearchesScreen> createState() => _SavedSearchesScreenState();
}

class _SavedSearchesScreenState extends State<SavedSearchesScreen> {
  late final _searches = CommunityService().savedSearches();
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: campusPageBar(context, 'Saved searches'),
    body: StreamBuilder(
      stream: _searches,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const EmptyStateView(
            icon: Icons.sync_problem_rounded,
            title: 'Could not load saved searches',
            subtitle:
                'Check your connection and reopen Saved searches to try again.',
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final docs = snapshot.data!.docs;
        if (docs.isEmpty) {
          return const EmptyStateView(
            icon: Icons.bookmark_border,
            title: 'Keep an eye out',
            subtitle:
                'Search in Explore, choose a category or location, then tap Save search to receive alerts for new matching reports.',
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          itemCount: docs.length + 1,
          separatorBuilder: (_, _) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            if (index == 0) {
              return const CampusEntrance(
                child: CampusCallout(
                  icon: Icons.bookmarks_outlined,
                  message:
                      'Open a saved search to check for matching open reports.',
                ),
              );
            }
            final doc = docs[index - 1];
            final data = doc.data();
            final query = data['query'] as String? ?? '';
            final filters = [data['category'], data['location']]
                .whereType<String>()
                .where((value) => value.isNotEmpty)
                .join(' • ');
            return Card(
              clipBehavior: Clip.antiAlias,
              child: ListTile(
                contentPadding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => SavedSearchResultsScreen(search: data),
                  ),
                ),
                leading: const CampusIconTile(Icons.saved_search),
                title: Text(
                  query.isEmpty ? 'Filtered search' : query,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                subtitle: filters.isEmpty ? null : Text(filters),
                trailing: IconButton(
                  tooltip: 'Remove saved search',
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () async {
                    try {
                      await doc.reference.delete();
                    } catch (_) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Could not remove this search.'),
                          ),
                        );
                      }
                    }
                  },
                ),
              ),
            );
          },
        );
      },
    ),
  );
}
