import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/models.dart';

const _listingSelect =
    '*, category:categories(name), municipality:municipalities(name), '
    'producer:profiles!listings_producer_id_fkey(full_name, business_name, verified)';

const _orderSelect =
    '*, listing:listings(product_name, unit), '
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

  Future<void> signOut() => db.auth.signOut();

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
}
