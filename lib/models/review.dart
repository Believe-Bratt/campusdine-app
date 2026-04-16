class Review {
  final String id;
  final String? orderId;
  final String reviewerId;
  final String reviewerName;
  final String targetId; // vendor or delivery partner ID
  final String targetType; // 'vendor' or 'delivery'
  final double rating;
  final String comment;
  final DateTime createdAt;
  final List<String>? images;

  Review({
    required this.id,
    this.orderId,
    required this.reviewerId,
    required this.reviewerName,
    required this.targetId,
    required this.targetType,
    required this.rating,
    required this.comment,
    required this.createdAt,
    this.images,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'order_id': orderId,
      'reviewer_id': reviewerId,
      'reviewer_name': reviewerName,
      'target_id': targetId,
      'target_type': targetType,
      'rating': rating,
      'comment': comment,
      'created_at': createdAt.toIso8601String(),
      'images': images,
    };
  }

  factory Review.fromJson(Map<String, dynamic> json) {
    double parseDouble(dynamic value, double defaultValue) {
      if (value == null) return defaultValue;
      if (value is num) return value.toDouble();
      if (value is String) return double.tryParse(value) ?? defaultValue;
      return defaultValue;
    }

    return Review(
      id: json['id']?.toString() ?? '',
      orderId: json['order_id']?.toString() ?? json['orderId']?.toString(),
      reviewerId: json['reviewer_id'] ?? json['reviewerId'] ?? '',
      reviewerName: json['reviewer_name'] ?? json['reviewerName'] ?? '',
      targetId: json['target_id'] ?? json['targetId'] ?? '',
      targetType: json['target_type'] ?? json['targetType'] ?? '',
      rating: parseDouble(json['rating'], 0.0),
      comment: json['comment'] ?? '',
      createdAt: json['created_at'] != null 
          ? DateTime.parse(json['created_at']) 
          : (json['createdAt'] != null ? DateTime.parse(json['createdAt']) : DateTime.now()),
      images: json['images'] != null ? List<String>.from(json['images']) : null,
    );
  }
}