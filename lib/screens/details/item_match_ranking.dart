import '../../models/item_model.dart';

/// Helper model for ranked possible matches.
class ScoredMatch {
  final ItemModel item;
  final String reason;
  final int score;

  const ScoredMatch({
    required this.item,
    required this.reason,
    required this.score,
  });
}

const Set<String> _commonMatchStopWords = {
  'the',
  'and',
  'for',
  'with',
  'from',
  'this',
  'that',
  'lost',
  'found',
  'item',
  'have',
  'has',
  'near',
  'around',
  'area',
  'bsu',
  'color',
  'black',
  'white',
  'blue',
  'red',
  'large',
  'small',
  'old',
  'new',
};

List<ScoredMatch> findScoredMatches(
  ItemModel currentItem,
  List<ItemModel> oppositeItems,
) {
  final currentTitleTokens = currentItem.title
      .toLowerCase()
      .split(RegExp(r'[^a-zA-Z0-9]+'))
      .where((w) => w.length >= 3 && !_commonMatchStopWords.contains(w))
      .toSet();

  final results = <ScoredMatch>[];

  for (final other in oppositeItems) {
    if (currentItem.status != 'open' ||
        other.status != 'open' ||
        other.ownerId == currentItem.ownerId ||
        other.id == currentItem.id) {
      continue;
    }

    // 1. Same category requirement
    if (other.category.toLowerCase() != currentItem.category.toLowerCase()) {
      continue;
    }

    // 2. Title keywords similarity
    final otherTitleTokens = other.title
        .toLowerCase()
        .split(RegExp(r'[^a-zA-Z0-9]+'))
        .where((w) => w.length >= 3 && !_commonMatchStopWords.contains(w))
        .toSet();

    final sharedWords = currentTitleTokens.intersection(otherTitleTokens);
    final hasKeywordMatch = sharedWords.isNotEmpty;

    // 3. Location match
    final hasLocationMatch =
        other.location.toLowerCase() == currentItem.location.toLowerCase();

    // Match if category matches AND (similar keywords OR same location)
    if (hasKeywordMatch || hasLocationMatch) {
      int score = 0;
      String reason;

      if (hasKeywordMatch && hasLocationMatch) {
        score = 3;
        reason = 'Same Location & Keyword "${sharedWords.first}"';
      } else if (hasKeywordMatch) {
        score = 2;
        reason = 'Matching Keyword "${sharedWords.join(', ')}"';
      } else {
        score = 1;
        reason = 'Matching Campus Location';
      }

      results.add(ScoredMatch(item: other, reason: reason, score: score));
    }
  }

  // Sort by highest score first, then newest
  results.sort((a, b) {
    if (b.score != a.score) return b.score.compareTo(a.score);
    return b.item.createdAt.compareTo(a.item.createdAt);
  });

  return results;
}
