import '../models/activity_entry.dart';
import '../models/claim_model.dart';
import '../models/item_model.dart';
import 'helpers.dart';

String? pickupOfficeForReport(ItemModel? item) {
  final office = item?.custodyLocation?.trim();
  if (office == null ||
      office.isEmpty ||
      office == 'With Finder (Not Surrendered)') {
    return null;
  }
  return custodyLocationLabel(office);
}

String returnStatusMessage(DateTime? date) {
  if (date == null || date.millisecondsSinceEpoch <= 0) {
    return 'This item was returned. Return date unavailable.';
  }
  return 'Returned on ${formatDate(date.toLocal())}.';
}

String claimStatusMessage(
  ClaimModel claim, {
  ItemModel? item,
  bool asReporter = false,
}) {
  switch (claim.status) {
    case 'approved' when asReporter:
      return 'Waiting to be marked ready for pickup. Mark the claim ready when the item can be collected.';
    case 'ready':
      final office = pickupOfficeForReport(item);
      final status = office == null
          ? 'Ready for pickup.'
          : 'Ready for pickup at $office.';
      if (asReporter) return '$status Confirm the return after the handover.';
      return '$status Confirm the handover details in private chat.';
    case 'returned':
      // A returned claim's updatedAt is written during the return transition.
      return returnStatusMessage(claim.updatedAt);
    default:
      return claimGuidance(claim.status);
  }
}

String reportHandoverMessage(ItemModel item, Iterable<ClaimModel> claims) {
  if (item.status == 'returned') {
    final returned = claims.where((claim) => claim.status == 'returned');
    return returnStatusMessage(returned.firstOrNull?.updatedAt);
  }
  final pickup = claims
      .where((claim) => ['approved', 'ready'].contains(claim.status))
      .firstOrNull;
  return pickup == null
      ? 'Pickup status is unavailable.'
      : claimStatusMessage(pickup, item: item, asReporter: true);
}
