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

  OrderModel({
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
