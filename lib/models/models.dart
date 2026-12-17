class Municipality {
  final int id;
  final String name;
  final String province;
  Municipality({required this.id, required this.name, required this.province});
  factory Municipality.fromJson(Map<String, dynamic> j) =>
      Municipality(id: j['id'], name: j['name'], province: j['province']);
  String get label => '$name, $province';
}

class Category {
  final int id;
  final String name;
  Category({required this.id, required this.name});
  factory Category.fromJson(Map<String, dynamic> j) =>
      Category(id: j['id'], name: j['name']);
}

class Profile {
  final String id;
  final String fullName;
  final String? phone;
  final String role;
  final String? businessName;
  final int? municipalityId;
  final bool verified;
  Profile({
    required this.id,
    required this.fullName,
    this.phone,
    required this.role,
    this.businessName,
    this.municipalityId,
    required this.verified,
  });
  factory Profile.fromJson(Map<String, dynamic> j) => Profile(
        id: j['id'],
        fullName: j['full_name'],
        phone: j['phone'],
        role: j['role'],
        businessName: j['business_name'],
        municipalityId: j['municipality_id'],
        verified: j['verified'] ?? false,
      );
  bool get isProducer => const ['farmer', 'fisherman', 'cooperative'].contains(role);
  String get displayName =>
      (businessName != null && businessName!.isNotEmpty) ? businessName! : fullName;
}

class Listing {
  final String id;
  final String producerId;
  final String productName;
  final String? description;
  final String? imageUrl;
  final double quantity;
  final String unit;
  final double price;
  final double minOrder;
  final DateTime? harvestDate;
  final String? pickupPoint;
  final String fulfillment;
  final String status;
  final String? categoryName;
  final int? categoryId;
  final int? municipalityId;
  final String? municipalityName;
  final String? producerName;
  final bool producerVerified;

  Listing({
    required this.id,
    required this.producerId,
    required this.productName,
    this.description,
    this.imageUrl,
    required this.quantity,
    required this.unit,
    required this.price,
    required this.minOrder,
    this.harvestDate,
    this.pickupPoint,
    required this.fulfillment,
    required this.status,
    this.categoryName,
    this.categoryId,
    this.municipalityId,
    this.municipalityName,
    this.producerName,
    this.producerVerified = false,
  });

  factory Listing.fromJson(Map<String, dynamic> j) {
    final producer = j['producer'] as Map<String, dynamic>?;
    return Listing(
      id: j['id'],
      producerId: j['producer_id'],
      productName: j['product_name'],
      description: j['description'],
      imageUrl: j['image_url'],
      quantity: (j['quantity'] as num).toDouble(),
      unit: j['unit'],
      price: (j['price'] as num).toDouble(),
      minOrder: (j['min_order'] as num).toDouble(),
      harvestDate:
          j['harvest_date'] == null ? null : DateTime.parse(j['harvest_date']),
      pickupPoint: j['pickup_point'],
      fulfillment: j['fulfillment'],
      status: j['status'],
      categoryName: (j['category'] as Map?)?['name'],
      categoryId: j['category_id'],
      municipalityId: j['municipality_id'],
      municipalityName: (j['municipality'] as Map?)?['name'],
      producerName: producer == null
          ? null
          : ((producer['business_name'] as String?)?.isNotEmpty ?? false)
              ? producer['business_name']
              : producer['full_name'],
      producerVerified: producer?['verified'] ?? false,
    );
  }
}

class OrderModel {
  final String id;
  final String listingId;
  final double quantity;
  final double unitPrice;
  final double total;
  final String status;
  final String? note;
  final DateTime createdAt;
  final String productName;
  final String unit;
  final String? buyerName;
  final String? buyerPhone;
  final String? producerName;
  final String? producerPhone;
  final String producerId;
  final DateTime updatedAt;
  final bool reviewed;

  OrderModel({
    required this.producerId,
    required this.updatedAt,
    this.reviewed = false,
    required this.id,
    required this.listingId,
    required this.quantity,
    required this.unitPrice,
    required this.total,
    required this.status,
    this.note,
    required this.createdAt,
    required this.productName,
    required this.unit,
    this.buyerName,
    this.buyerPhone,
    this.producerName,
    this.producerPhone,
  });

  factory OrderModel.fromJson(Map<String, dynamic> j) {
    final l = j['listing'] as Map<String, dynamic>? ?? {};
    final b = j['buyer'] as Map<String, dynamic>? ?? {};
    final p = j['producer'] as Map<String, dynamic>? ?? {};
    String? nm(Map<String, dynamic> m) =>
        ((m['business_name'] as String?)?.isNotEmpty ?? false)
            ? m['business_name']
            : m['full_name'];
    return OrderModel(
      producerId: j['producer_id'],
      updatedAt: DateTime.parse(j['updated_at']).toLocal(),
      reviewed: _hasRow(j['review']),
      id: j['id'],
      listingId: j['listing_id'],
      quantity: (j['quantity'] as num).toDouble(),
      unitPrice: (j['unit_price'] as num).toDouble(),
      total: (j['total_amount'] as num).toDouble(),
      status: j['status'],
      note: j['note'],
      createdAt: DateTime.parse(j['created_at']).toLocal(),
      productName: l['product_name'] ?? 'Product',
      unit: l['unit'] ?? '',
      buyerName: nm(b),
      buyerPhone: b['phone'],
      producerName: nm(p),
      producerPhone: p['phone'],
    );
  }
}

class AppNotification {
  final String id;
  final String title;
  final String message;
  final bool isRead;
  final DateTime createdAt;
  AppNotification({
    required this.id,
    required this.title,
    required this.message,
    required this.isRead,
    required this.createdAt,
  });
  factory AppNotification.fromJson(Map<String, dynamic> j) => AppNotification(
        id: j['id'],
        title: j['title'],
        message: j['message'],
        isRead: j['is_read'],
        createdAt: DateTime.parse(j['created_at']).toLocal(),
      );
}

class ListingFilter {
  final String query;
  final int? categoryId;
  final int? municipalityId;
  final double? maxPrice;
  final bool verifiedOnly;
  const ListingFilter({
    this.query = '',
    this.categoryId,
    this.municipalityId,
    this.maxPrice,
    this.verifiedOnly = false,
  });
  ListingFilter copyWith({
    String? query,
    Object? categoryId = _keep,
    Object? municipalityId = _keep,
    Object? maxPrice = _keep,
    bool? verifiedOnly,
  }) =>
      ListingFilter(
        query: query ?? this.query,
        categoryId: identical(categoryId, _keep) ? this.categoryId : categoryId as int?,
        municipalityId:
            identical(municipalityId, _keep) ? this.municipalityId : municipalityId as int?,
        maxPrice: identical(maxPrice, _keep) ? this.maxPrice : maxPrice as double?,
        verifiedOnly: verifiedOnly ?? this.verifiedOnly,
      );
  static const _keep = Object();
}

class MunicipalitySupply {
  final int id;
  final String name;
  final String province;
  final double? lat;
  final double? lng;
  final int listingCount;
  final int producerCount;
  MunicipalitySupply({
    required this.id,
    required this.name,
    required this.province,
    this.lat,
    this.lng,
    required this.listingCount,
    required this.producerCount,
  });
  factory MunicipalitySupply.fromJson(Map<String, dynamic> j) => MunicipalitySupply(
        id: j['id'],
        name: j['name'],
        province: j['province'],
        lat: (j['lat'] as num?)?.toDouble(),
        lng: (j['lng'] as num?)?.toDouble(),
        listingCount: (j['listing_count'] as num).toInt(),
        producerCount: (j['producer_count'] as num).toInt(),
      );
}

class PriceRecord {
  final String commodity;
  final String unit;
  final double price;
  final String source;
  final DateTime recordedAt;
  final String? municipalityName;
  PriceRecord({
    required this.commodity,
    required this.unit,
    required this.price,
    required this.source,
    required this.recordedAt,
    this.municipalityName,
  });
  factory PriceRecord.fromJson(Map<String, dynamic> j) => PriceRecord(
        commodity: j['commodity'],
        unit: j['unit'],
        price: (j['price'] as num).toDouble(),
        source: j['source'],
        recordedAt: DateTime.parse(j['recorded_at']),
        municipalityName: (j['municipality'] as Map?)?['name'],
      );
}

class AdminStats {
  final int producers;
  final int buyers;
  final int activeListings;
  final int totalOrders;
  final int completedOrders;
  final int cancelledOrders;
  final Map<String, int> ordersByMunicipality;
  final Map<String, int> listingsByCommodity;
  AdminStats({
    required this.producers,
    required this.buyers,
    required this.activeListings,
    required this.totalOrders,
    required this.completedOrders,
    required this.cancelledOrders,
    required this.ordersByMunicipality,
    required this.listingsByCommodity,
  });
  /// Completed orders as a share of orders that reached a final state.
  double? get completionRate {
    final closed = completedOrders + cancelledOrders;
    return closed == 0 ? null : completedOrders / closed;
  }
}

bool _hasRow(dynamic v) => v != null && !(v is List && v.isEmpty);

class ChatMessage {
  final String id;
  final String senderId;
  final String body;
  final DateTime createdAt;
  ChatMessage({required this.id, required this.senderId, required this.body, required this.createdAt});
  factory ChatMessage.fromJson(Map<String, dynamic> j) => ChatMessage(
        id: j['id'],
        senderId: j['sender_id'],
        body: j['body'],
        createdAt: DateTime.parse(j['created_at']).toLocal(),
      );
}

class ProducerRating {
  final double average;
  final int count;
  const ProducerRating(this.average, this.count);
}

class AdminReport {
  final String id;
  final String reason;
  final String status;
  final DateTime createdAt;
  final String? listingId;
  final String? listingName;
  final String? reporterName;
  final String? reportedName;
  AdminReport({
    required this.id,
    required this.reason,
    required this.status,
    required this.createdAt,
    this.listingId,
    this.listingName,
    this.reporterName,
    this.reportedName,
  });
  factory AdminReport.fromJson(Map<String, dynamic> j) {
    String? nm(Map? m) => m == null
        ? null
        : ((m['business_name'] as String?)?.isNotEmpty ?? false)
            ? m['business_name'] as String
            : m['full_name'] as String?;
    return AdminReport(
      id: j['id'],
      reason: j['reason'],
      status: j['status'],
      createdAt: DateTime.parse(j['created_at']).toLocal(),
      listingId: j['listing_id'],
      listingName: (j['listing'] as Map?)?['product_name'],
      reporterName: nm(j['reporter'] as Map?),
      reportedName: nm(j['reported'] as Map?),
    );
  }
}

class SupplierSummary {
  final int completedOrders;
  final int reviewCount;
  final double? avgRating;
  final int activeListings;
  const SupplierSummary({
    required this.completedOrders,
    required this.reviewCount,
    this.avgRating,
    required this.activeListings,
  });
  factory SupplierSummary.fromJson(Map<String, dynamic> j) => SupplierSummary(
        completedOrders: (j['completed_orders'] as num).toInt(),
        reviewCount: (j['review_count'] as num).toInt(),
        avgRating: (j['avg_rating'] as num?)?.toDouble(),
        activeListings: (j['active_listings'] as num).toInt(),
      );
}

class ReviewItem {
  final int rating;
  final String? comment;
  final DateTime createdAt;
  final String? reviewerName;
  ReviewItem({required this.rating, this.comment, required this.createdAt, this.reviewerName});
  factory ReviewItem.fromJson(Map<String, dynamic> j) {
    final r = j['reviewer'] as Map?;
    final name = r == null
        ? null
        : ((r['business_name'] as String?)?.isNotEmpty ?? false)
            ? r['business_name'] as String
            : r['full_name'] as String?;
    return ReviewItem(
      rating: j['rating'],
      comment: j['comment'],
      createdAt: DateTime.parse(j['created_at']).toLocal(),
      reviewerName: name,
    );
  }
}
