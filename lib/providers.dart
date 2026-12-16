import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'models/models.dart';
import 'services/repository.dart';

final supabaseProvider = Provider<SupabaseClient>((ref) => Supabase.instance.client);

final authStateProvider = StreamProvider<AuthState>(
    (ref) => ref.watch(supabaseProvider).auth.onAuthStateChange);

final repoProvider = Provider<Repository>((ref) => Repository(ref.watch(supabaseProvider)));

final profileProvider = FutureProvider<Profile?>((ref) async {
  ref.watch(authStateProvider);
  return ref.read(repoProvider).myProfile();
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
