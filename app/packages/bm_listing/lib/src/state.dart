import 'package:bm_api/bm_api.dart';
import 'package:bm_core/bm_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// One listing as this viewer may see it: the free preview, or everything.
/// Re-fetched when the user or their plan changes, so unlocked data never
/// outlives the entitlement and never crosses accounts.
final listingProvider = FutureProvider.autoDispose.family<ListingView, String>((ref, id) {
  ref.watch(currentUserProvider.select((u) => u?.id));
  ref.watch(hasTenantPlanProvider);
  return ref.watch(apiProvider).listings.listing(id);
});

/// IDs of the tenant's favourites. Saving updates the screen at once
/// (optimistic) and rolls back if the server refuses (section 21.4 J).
class FavouritesController extends AsyncNotifier<Set<String>> {
  @override
  Future<Set<String>> build() async {
    final user = ref.watch(currentUserProvider);
    if (user == null || user.role != UserRole.tenant) return const {};
    return ref.watch(apiProvider).listings.favouriteIds();
  }

  /// Returns false and restores the previous state if the change failed.
  Future<bool> toggle(String listingId) async {
    final before = state.valueOrNull ?? const <String>{};
    final adding = !before.contains(listingId);
    state = AsyncData(adding ? {...before, listingId} : ({...before}..remove(listingId)));
    try {
      await ref.read(apiProvider).listings.setFavourite(listingId, favourite: adding);
      ref.invalidate(favouriteListProvider);
      return true;
    } on ApiException {
      state = AsyncData(before);
      return false;
    }
  }
}

final favouritesProvider = AsyncNotifierProvider<FavouritesController, Set<String>>(FavouritesController.new);

final favouriteListProvider = FutureProvider.autoDispose<List<ListingPreview>>((ref) {
  ref.watch(currentUserProvider.select((u) => u?.id));
  final api = ref.watch(apiProvider).listings;
  var alive = true;
  ref.onDispose(() => alive = false);
  return cachedFirst(
    read: (from) => api.favourites(from: from),
    onSaved: (saved) => alive ? ref.state = AsyncData(saved) : null,
  );
});

final taggedProvider = FutureProvider.autoDispose<List<TaggedListing>>((ref) {
  ref.watch(currentUserProvider.select((u) => u?.id));
  return ref.watch(apiProvider).listings.tagged();
});

/// Side-by-side details for up to 3 favourites (plan required, FAV-02).
final compareProvider = FutureProvider.autoDispose.family<List<ListingDetails>, String>(
  (ref, ids) => ref.watch(apiProvider).listings.compare(ids.split(',')),
);
