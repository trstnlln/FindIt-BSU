import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/item_model.dart';
import '../../providers/auth_provider.dart';
import '../../services/claim_service.dart';
import '../../services/community_service.dart';
import '../../services/item_service.dart';
import '../../widgets/pickup_details.dart';
import '../../widgets/campus_surfaces.dart';
import '../../widgets/campus_motion.dart';

import 'claimant_panel.dart';
import 'item_report_options.dart';
import 'item_summary.dart';
import 'owner_claim_actions.dart';
import 'possible_matches_section.dart';

/// Screen displaying the complete details of a lost or found item,
/// with options to submit an ownership claim, view incoming claims,
/// see possible opposite-type matches, and mark items as returned.
class ItemDetailsScreen extends StatefulWidget {
  final ItemModel? item;
  final String? itemId;
  String get _resolvedItemId => itemId ?? item!.id;

  const ItemDetailsScreen({super.key, required ItemModel this.item})
    : itemId = null;

  const ItemDetailsScreen.byId({super.key, required String this.itemId})
    : item = null;

  @override
  State<ItemDetailsScreen> createState() => _ItemDetailsScreenState();
}

class _ItemDetailsScreenState extends State<ItemDetailsScreen> {
  final _itemService = ItemService();
  final _claimService = ClaimService();
  late Stream<ItemModel?> _itemStream = _itemService.getItemStream(
    widget._resolvedItemId,
  );
  String? _moderatorUid;
  Future<bool>? _moderatorAccess;

  @override
  void didUpdateWidget(covariant ItemDetailsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget._resolvedItemId != oldWidget._resolvedItemId) {
      _itemStream = _itemService.getItemStream(widget._resolvedItemId);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final auth = context.watch<AuthProvider>();
    final uid = auth.isEmailVerified && auth.hasCampusAccess
        ? auth.currentUser?.id
        : null;
    if (_moderatorUid == uid) return;
    _moderatorUid = uid;
    _moderatorAccess = uid == null ? null : CommunityService().canModerate();
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final itemService = _itemService;
    final claimService = _claimService;
    final currentUser = context.watch<AuthProvider>().currentUser;

    // Listen to real-time updates for this specific item if it changes in Firestore
    return StreamBuilder<ItemModel?>(
      key: ValueKey(widget._resolvedItemId),
      stream: _itemStream,
      initialData: item,
      builder: (context, snapshot) {
        if (item == null &&
            snapshot.connectionState == ConnectionState.waiting) {
          return Scaffold(
            appBar: AppBar(title: const Text('Report details')),
            body: const Center(child: CircularProgressIndicator()),
          );
        }
        if (item == null && snapshot.hasError) {
          return Scaffold(
            appBar: AppBar(title: const Text('Report details')),
            body: Center(
              child: OutlinedButton(
                onPressed: () => setState(
                  () => _itemStream = _itemService.getItemStream(
                    widget._resolvedItemId,
                  ),
                ),
                child: const Text('Couldn’t load report. Try again'),
              ),
            ),
          );
        }
        if (snapshot.connectionState == ConnectionState.active &&
            snapshot.data == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Item Removed')),
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        color: colorScheme.surfaceContainerHighest,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.delete_sweep_outlined,
                        size: 36,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      'Report No Longer Available',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'This item report has been deleted or removed.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 20),
                    FilledButton.icon(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.arrow_back_rounded),
                      label: const Text('Back to Feed'),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        final currentItem = (snapshot.data ?? item)!;
        final isLost = currentItem.type.toLowerCase() == 'lost';
        final isOwner =
            currentUser != null && currentUser.id == currentItem.ownerId;

        return Scaffold(
          appBar: AppBar(
            backgroundColor: theme.scaffoldBackgroundColor,
            flexibleSpace: const CampusGlow(child: SizedBox.expand()),
            toolbarHeight: 64,
            title: Text(
              isLost ? 'Lost Item Details' : 'Found Item Details',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            actions: [
              ItemReportOptions(
                key: ValueKey(_moderatorUid),
                currentItem: currentItem,
                itemService: itemService,
                isOwner: isOwner,
                moderatorAccess: _moderatorAccess,
              ),
            ],
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (currentItem.archived) ...[
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(
                        currentItem.moderated
                            ? 'Removed by a campus moderator • Hidden from Explore. Existing claims and messages remain available.'
                            : 'Archived report • Hidden from Explore. Existing claims and messages remain available.',
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                CampusEntrance(child: ItemSummary(item: currentItem)),
                const SizedBox(height: 16),
                PickupDetails(item: currentItem),
                if (!currentItem.archived && currentItem.status == 'open') ...[
                  const SizedBox(height: 16),
                  PossibleMatchesSection(
                    key: ValueKey(currentItem.type),
                    currentItem: currentItem,
                    itemService: itemService,
                    onOpenItem: (item) => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => ItemDetailsScreen(item: item),
                      ),
                    ),
                  ),
                ],

                const SizedBox(height: 20),

                if (isOwner)
                  OwnerClaimActions(
                    key: ValueKey((currentItem.id, currentItem.ownerId)),
                    item: currentItem,
                    claimService: claimService,
                    itemService: itemService,
                  )
                else if (currentUser != null)
                  ClaimantPanel(
                    key: ValueKey((currentItem.id, currentUser.id)),
                    item: currentItem,
                    user: currentUser,
                    claimService: claimService,
                  ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        );
      },
    );
  }
}
