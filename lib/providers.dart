import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'models/models.dart';
import 'services/push_service.dart';
import 'services/repository.dart';

final supabaseProvider = Provider<SupabaseClient>((ref) => Supabase.instance.client);

final authStateProvider = StreamProvider<AuthState>(
    (ref) => ref.watch(supabaseProvider).auth.onAuthStateChange);

final repoProvider = Provider<Repository>((ref) => Repository(ref.watch(supabaseProvider)));

final profileProvider = FutureProvider<Profile?>((ref) async {
  ref.watch(authStateProvider);
  final repo = ref.read(repoProvider);
  final p = await repo.myProfile();
  if (p != null) PushService.register(repo); // fire and forget; failures are ignored
  return p;
});

final municipalitiesProvider =
    FutureProvider<List<Municipality>>((ref) => ref.read(repoProvider).municipalities());

final categoriesProvider =
    FutureProvider<List<Category>>((ref) => ref.read(repoProvider).categories());

final listingFilterProvider = StateProvider<ListingFilter>((ref) => const ListingFilter());

final listingsProvider = FutureProvider.autoDispose<List<Listing>>(
    (ref) => ref.read(repoProvider).listings(ref.watch(listingFilterProvider)));

final myListingsProvider = FutureProvider.autoDispose<List<Listing>>(
    (ref) => ref.read(repoProvider).myListings());

final buyerOrdersProvider = FutureProvider.autoDispose<List<OrderModel>>(
    (ref) => ref.read(repoProvider).buyerOrders());

final producerOrdersProvider = FutureProvider.autoDispose<List<OrderModel>>(
    (ref) => ref.read(repoProvider).producerOrders());

final notificationsProvider = FutureProvider.autoDispose<List<AppNotification>>(
    (ref) => ref.read(repoProvider).notifications());

final buyerTabProvider = StateProvider<int>((ref) => 0);

final municipalitySupplyProvider = FutureProvider.autoDispose<List<MunicipalitySupply>>(
    (ref) => ref.read(repoProvider).municipalitySupply());

final priceRecordsProvider = FutureProvider.autoDispose<List<PriceRecord>>(
    (ref) => ref.read(repoProvider).priceRecords());

/// All active listings, used to compute marketplace (user-submitted) price averages.
final allActiveListingsProvider = FutureProvider.autoDispose<List<Listing>>(
    (ref) => ref.read(repoProvider).listings(const ListingFilter()));

final adminStatsProvider = FutureProvider.autoDispose<AdminStats>(
    (ref) => ref.read(repoProvider).adminStats());

final adminProfilesProvider = FutureProvider.autoDispose<List<Profile>>(
    (ref) => ref.read(repoProvider).allProfiles());

final adminListingsProvider = FutureProvider.autoDispose<List<Listing>>(
    (ref) => ref.read(repoProvider).allListings());

final producerRatingProvider = FutureProvider.autoDispose.family<ProducerRating, String>(
    (ref, producerId) => ref.read(repoProvider).producerRating(producerId));

final adminReportsProvider = FutureProvider.autoDispose<List<AdminReport>>(
    (ref) => ref.read(repoProvider).reports());
