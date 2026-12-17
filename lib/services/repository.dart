import 'dart:convert';
import 'dart:io';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/models.dart';
import 'push_service.dart';

const _listingSelect =
    '*, category:categories(name), municipality:municipalities(name), '
    'producer:profiles!listings_producer_id_fkey(full_name, business_name, verified)';

const _orderSelect =
    '*, review:reviews(id), listing:listings(product_name, unit), '
    'buyer:profiles!orders_buyer_id_fkey(full_name, business_name, phone), '
    'producer:profiles!orders_producer_id_fkey(full_name, business_name, phone)';

class Repository {
  Repository(this.db);
  final SupabaseClient db;

  String get uid => db.auth.currentUser!.id;

  // ---- Auth ----
  Future<void> signIn(String email, String password) =>
      db.auth.signInWithPassword(email: email, password: password);

  Future<void> signUp({
    required String email,
    required String password,
    required String fullName,
    required String role,
    String? phone,
    String? businessName,
    int? municipalityId,
  }) =>
      db.auth.signUp(email: email, password: password, data: {
        'full_name': fullName,
        'role': role,
        'phone': phone,
        'business_name': businessName,
        'municipality_id': municipalityId?.toString() ?? '',
      });

  Future<void> signOut() async {
    await PushService.unregister(this);
    await db.auth.signOut();
  }

  // ---- Reference data ----
  Future<List<Municipality>> municipalities() async {
    final rows = await db.from('municipalities').select().order('name');
    return rows.map<Municipality>(Municipality.fromJson).toList();
  }

  Future<List<Category>> categories() async {
    final rows = await db.from('categories').select().order('id');
    return rows.map<Category>(Category.fromJson).toList();
  }

  // ---- Profile ----
  Future<Profile?> myProfile() async {
    if (db.auth.currentUser == null) return null;
    final row =
        await db.from('profiles').select().eq('id', uid).maybeSingle();
    return row == null ? null : Profile.fromJson(row);
  }

  Future<void> updateProfile({
    required String fullName,
    String? phone,
    String? businessName,
    int? municipalityId,
  }) =>
      db.from('profiles').update({
        'full_name': fullName,
        'phone': phone,
        'business_name': businessName,
        'municipality_id': municipalityId,
      }).eq('id', uid);

  // ---- Listings ----
  Future<List<Listing>> listings(ListingFilter f) async {
    var q = db.from('listings').select(_listingSelect).eq('status', 'active').gt('quantity', 0);
    if (f.query.trim().isNotEmpty) q = q.ilike('product_name', '%${f.query.trim()}%');
    if (f.categoryId != null) q = q.eq('category_id', f.categoryId!);
    if (f.municipalityId != null) q = q.eq('municipality_id', f.municipalityId!);
    if (f.maxPrice != null) q = q.lte('price', f.maxPrice!);
    final rows = await q.order('created_at', ascending: false);
    if (_isDefaultFilter(f)) _saveCache(rows);
    var list = rows.map<Listing>(Listing.fromJson).toList();
    if (f.verifiedOnly) list = list.where((l) => l.producerVerified).toList();
    return list;
  }

  Future<List<Listing>> myListings() async {
    final rows = await db
        .from('listings')
        .select(_listingSelect)
        .eq('producer_id', uid)
        .neq('status', 'removed')
        .order('created_at', ascending: false);
    return rows.map<Listing>(Listing.fromJson).toList();
  }

  Future<String?> uploadImage(File file) async {
    final ext = file.path.split('.').last.toLowerCase();
    final path = '$uid/${DateTime.now().millisecondsSinceEpoch}.$ext';
    await db.storage.from('listing-images').upload(path, file);
    return db.storage.from('listing-images').getPublicUrl(path);
  }

  Future<void> createListing(Map<String, dynamic> data) =>
      db.from('listings').insert({...data, 'producer_id': uid});

  Future<void> updateListing(String id, Map<String, dynamic> data) =>
      db.from('listings').update(data).eq('id', id);

  Future<void> removeListing(String id) =>
      db.from('listings').update({'status': 'removed'}).eq('id', id);

  // ---- Orders ----
  Future<void> requestOrder({
    required String listingId,
    required double quantity,
    String? note,
  }) =>
      db.from('orders').insert({
        'listing_id': listingId,
        'buyer_id': uid,
        'quantity': quantity,
        // producer_id and unit_price are set by a DB trigger
        'producer_id': uid,
        'unit_price': 0,
        'note': note,
      });

  Future<List<OrderModel>> buyerOrders() async {
    final rows = await db
        .from('orders')
        .select(_orderSelect)
        .eq('buyer_id', uid)
        .order('created_at', ascending: false);
    return rows.map<OrderModel>(OrderModel.fromJson).toList();
  }

  Future<List<OrderModel>> producerOrders() async {
    final rows = await db
        .from('orders')
        .select(_orderSelect)
        .eq('producer_id', uid)
        .order('created_at', ascending: false);
    return rows.map<OrderModel>(OrderModel.fromJson).toList();
  }

  Future<void> setOrderStatus(String id, String status) =>
      db.from('orders').update({'status': status}).eq('id', id);

  // ---- Notifications ----
  Future<List<AppNotification>> notifications() async {
    final rows = await db
        .from('notifications')
        .select()
        .eq('user_id', uid)
        .order('created_at', ascending: false)
        .limit(100);
    return rows.map<AppNotification>(AppNotification.fromJson).toList();
  }

  Future<void> markAllRead() => db
      .from('notifications')
      .update({'is_read': true})
      .eq('user_id', uid)
      .eq('is_read', false);

  // ---- Supply map & prices ----
  Future<List<MunicipalitySupply>> municipalitySupply() async {
    final rows = await db.rpc('municipality_supply') as List;
    return rows
        .map<MunicipalitySupply>((r) => MunicipalitySupply.fromJson(r as Map<String, dynamic>))
        .toList();
  }

  Future<List<PriceRecord>> priceRecords() async {
    final rows = await db
        .from('price_records')
        .select('*, municipality:municipalities(name)')
        .order('recorded_at', ascending: false)
        .limit(300);
    return rows.map<PriceRecord>(PriceRecord.fromJson).toList();
  }

  // ---- Admin (all calls are enforced by RLS; non-admins get no extra rows) ----
  Future<List<Profile>> allProfiles() async {
    final rows = await db.from('profiles').select().neq('role', 'admin').order('created_at', ascending: false);
    return rows.map<Profile>(Profile.fromJson).toList();
  }

  Future<void> setVerified(String id, bool verified) =>
      db.from('profiles').update({'verified': verified}).eq('id', id);

  Future<List<Listing>> allListings() async {
    final rows = await db
        .from('listings')
        .select(_listingSelect)
        .neq('status', 'removed')
        .order('created_at', ascending: false)
        .limit(300);
    return rows.map<Listing>(Listing.fromJson).toList();
  }

  Future<void> addPriceRecord({
    required String commodity,
    required String unit,
    int? municipalityId,
    required double price,
    required String source,
    required DateTime recordedAt,
  }) =>
      db.from('price_records').insert({
        'commodity': commodity,
        'unit': unit,
        'municipality_id': municipalityId,
        'price': price,
        'source': source,
        'recorded_at': recordedAt.toIso8601String().substring(0, 10),
        'created_by': uid,
      });

  Future<void> deletePriceRecord(String id) => db.from('price_records').delete().eq('id', id);

  Future<AdminStats> adminStats() async {
    final profiles = await db.from('profiles').select('role').neq('role', 'admin');
    final listings = await db.from('listings').select('product_name, status, quantity').neq('status', 'removed');
    final orders = await db
        .from('orders')
        .select('status, listing:listings(municipality:municipalities(name))');

    final producers = profiles.where((r) => r['role'] != 'buyer').length;
    final active = listings.where((l) => l['status'] == 'active').toList();

    final byMuni = <String, int>{};
    for (final o in orders) {
      final name = (((o['listing'] as Map?)?['municipality']) as Map?)?['name'] as String? ?? 'Unknown';
      byMuni[name] = (byMuni[name] ?? 0) + 1;
    }
    final byCommodity = <String, int>{};
    for (final l in active) {
      final n = (l['product_name'] as String).trim();
      byCommodity[n] = (byCommodity[n] ?? 0) + 1;
    }
    return AdminStats(
      producers: producers,
      buyers: profiles.length - producers,
      activeListings: active.length,
      totalOrders: orders.length,
      completedOrders: orders.where((o) => o['status'] == 'completed').length,
      cancelledOrders: orders.where((o) => o['status'] == 'cancelled').length,
      ordersByMunicipality: byMuni,
      listingsByCommodity: byCommodity,
    );
  }

  // ---- Chat ----
  Stream<List<ChatMessage>> messageStream(String orderId) => db
      .from('messages')
      .stream(primaryKey: ['id'])
      .eq('order_id', orderId)
      .order('created_at')
      .map((rows) => rows.map(ChatMessage.fromJson).toList());

  Future<void> sendMessage(String orderId, String body) =>
      db.from('messages').insert({'order_id': orderId, 'sender_id': uid, 'body': body.trim()});

  // ---- Reviews ----
  Future<void> submitReview({
    required String orderId,
    required String producerId,
    required int rating,
    String? comment,
  }) =>
      db.from('reviews').insert({
        'order_id': orderId,
        'reviewer_id': uid,
        'producer_id': producerId,
        'rating': rating,
        'comment': comment,
      });

  Future<ProducerRating> producerRating(String producerId) async {
    final rows = await db.from('reviews').select('rating').eq('producer_id', producerId);
    if (rows.isEmpty) return const ProducerRating(0, 0);
    final sum = rows.fold<int>(0, (a, r) => a + (r['rating'] as int));
    return ProducerRating(sum / rows.length, rows.length);
  }

  // ---- Reports ----
  Future<void> reportListing({required String listingId, required String producerId, required String reason}) =>
      db.from('reports').insert({
        'reporter_id': uid,
        'reported_user_id': producerId,
        'listing_id': listingId,
        'reason': reason.trim(),
      });

  // ---- Push tokens ----
  Future<void> saveDeviceToken(String token) =>
      db.rpc('register_device_token', params: {'t': token});

  Future<void> removeDeviceToken(String token) =>
      db.from('device_tokens').delete().eq('token', token);

  // ---- Admin: reports ----
  Future<List<AdminReport>> reports() async {
    final rows = await db
        .from('reports')
        .select('*, reporter:profiles!reports_reporter_id_fkey(full_name, business_name), '
            'reported:profiles!reports_reported_user_id_fkey(full_name, business_name), '
            'listing:listings(product_name)')
        .order('created_at', ascending: false)
        .limit(200);
    return rows.map<AdminReport>(AdminReport.fromJson).toList();
  }

  Future<void> setReportStatus(String id, String status) =>
      db.from('reports').update({'status': status}).eq('id', id);

  // ---- Offline cache for the unfiltered marketplace ----
  static const _cacheKey = 'cache_listings_v1';

  bool _isDefaultFilter(ListingFilter f) =>
      f.query.trim().isEmpty &&
      f.categoryId == null &&
      f.municipalityId == null &&
      f.maxPrice == null &&
      !f.verifiedOnly;

  Future<void> _saveCache(List<Map<String, dynamic>> rows) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_cacheKey, jsonEncode(rows));
    } catch (_) {}
  }

  Future<List<Listing>?> _readCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_cacheKey);
      if (raw == null) return null;
      return (jsonDecode(raw) as List)
          .map<Listing>((e) => Listing.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    } catch (_) {
      return null;
    }
  }

  List<Listing> _applyFilter(List<Listing> all, ListingFilter f) {
    final q = f.query.trim().toLowerCase();
    return all
        .where((l) =>
            (q.isEmpty || l.productName.toLowerCase().contains(q)) &&
            (f.categoryId == null || l.categoryId == f.categoryId) &&
            (f.municipalityId == null || l.municipalityId == f.municipalityId) &&
            (f.maxPrice == null || l.price <= f.maxPrice!) &&
            (!f.verifiedOnly || l.producerVerified))
        .toList();
  }

  /// Falls back to the last saved marketplace when the network is unavailable.
  Future<({List<Listing> items, bool offline})> listingsWithCache(ListingFilter f) async {
    try {
      return (items: await listings(f), offline: false);
    } catch (e) {
      if (e is PostgrestException) rethrow; // a real server/permission error, not connectivity
      final cached = await _readCache();
      if (cached == null) rethrow;
      return (items: _applyFilter(cached, f), offline: true);
    }
  }

  // ---- Supplier profile & favorites ----
  Future<Profile?> supplierProfile(String id) async {
    final row = await db.from('profiles').select().eq('id', id).maybeSingle();
    return row == null ? null : Profile.fromJson(row);
  }

  Future<SupplierSummary> supplierSummary(String id) async {
    final rows = await db.rpc('supplier_summary', params: {'pid': id}) as List;
    return SupplierSummary.fromJson(rows.first as Map<String, dynamic>);
  }

  Future<List<ReviewItem>> supplierReviews(String id) async {
    final rows = await db
        .from('reviews')
        .select('rating, comment, created_at, '
            'reviewer:profiles!reviews_reviewer_id_fkey(full_name, business_name)')
        .eq('producer_id', id)
        .order('created_at', ascending: false)
        .limit(20);
    return rows.map<ReviewItem>(ReviewItem.fromJson).toList();
  }

  Future<List<Listing>> supplierListings(String id) async {
    final rows = await db
        .from('listings')
        .select(_listingSelect)
        .eq('producer_id', id)
        .eq('status', 'active')
        .gt('quantity', 0)
        .order('created_at', ascending: false);
    return rows.map<Listing>(Listing.fromJson).toList();
  }

  Future<Set<String>> favoriteIds() async {
    final rows = await db.from('favorites').select('producer_id').eq('buyer_id', uid);
    return rows.map<String>((r) => r['producer_id'] as String).toSet();
  }

  Future<void> setFavorite(String producerId, bool on) async {
    if (on) {
      await db.from('favorites').insert({'buyer_id': uid, 'producer_id': producerId});
    } else {
      await db.from('favorites').delete().eq('buyer_id', uid).eq('producer_id', producerId);
    }
  }

  Future<List<Profile>> favoriteProducers() async {
    final rows = await db
        .from('favorites')
        .select('producer:profiles!favorites_producer_id_fkey(*)')
        .eq('buyer_id', uid)
        .order('created_at', ascending: false);
    return rows
        .map<Profile>((r) => Profile.fromJson(r['producer'] as Map<String, dynamic>))
        .toList();
  }
}
