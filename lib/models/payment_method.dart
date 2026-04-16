class PaymentMethod {
  final String id;
  final String name;
  final String code;
  final String description;
  final bool isActive;
  final double minimumAmount;
  final double maximumAmount;
  final double processingFee;
  final String processingFeeType; // 'percentage' or 'fixed'
  final List<String> supportedNetworks;
  final List<String> supportedCards;
  final List<String> supportedBanks;
  final String instructions;
  final String logoUrl;
  final int sortOrder;
  final DateTime createdAt;
  final DateTime updatedAt;

  PaymentMethod({
    required this.id,
    required this.name,
    required this.code,
    required this.description,
    required this.isActive,
    required this.minimumAmount,
    required this.maximumAmount,
    required this.processingFee,
    required this.processingFeeType,
    this.supportedNetworks = const [],
    this.supportedCards = const [],
    this.supportedBanks = const [],
    required this.instructions,
    required this.logoUrl,
    required this.sortOrder,
    required this.createdAt,
    required this.updatedAt,
  });

  factory PaymentMethod.fromJson(Map<String, dynamic> json) {
    return PaymentMethod(
      id: json['id']?.toString() ?? '',
      name: json['name'] ?? '',
      code: json['code'] ?? '',
      description: json['description'] ?? '',
      isActive: json['is_active'] ?? false,
      minimumAmount: (json['minimum_amount'] ?? 0.0).toDouble(),
      maximumAmount: (json['maximum_amount'] ?? 0.0).toDouble(),
      processingFee: (json['processing_fee'] ?? 0.0).toDouble(),
      processingFeeType: json['processing_fee_type'] ?? 'fixed',
      supportedNetworks: List<String>.from(json['supported_networks'] ?? []),
      supportedCards: List<String>.from(json['supported_cards'] ?? []),
      supportedBanks: List<String>.from(json['supported_banks'] ?? []),
      instructions: json['instructions'] ?? '',
      logoUrl: json['logo_url'] ?? '',
      sortOrder: json['sort_order'] ?? 0,
      createdAt: json['created_at'] != null 
          ? DateTime.parse(json['created_at']) 
          : DateTime.now(),
      updatedAt: json['updated_at'] != null 
          ? DateTime.parse(json['updated_at']) 
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'code': code,
      'description': description,
      'is_active': isActive,
      'minimum_amount': minimumAmount,
      'maximum_amount': maximumAmount,
      'processing_fee': processingFee,
      'processing_fee_type': processingFeeType,
      'supported_networks': supportedNetworks,
      'supported_cards': supportedCards,
      'supported_banks': supportedBanks,
      'instructions': instructions,
      'logo_url': logoUrl,
      'sort_order': sortOrder,
    };
  }

  PaymentMethod copyWith({
    String? id,
    String? name,
    String? code,
    String? description,
    bool? isActive,
    double? minimumAmount,
    double? maximumAmount,
    double? processingFee,
    String? processingFeeType,
    List<String>? supportedNetworks,
    List<String>? supportedCards,
    List<String>? supportedBanks,
    String? instructions,
    String? logoUrl,
    int? sortOrder,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return PaymentMethod(
      id: id ?? this.id,
      name: name ?? this.name,
      code: code ?? this.code,
      description: description ?? this.description,
      isActive: isActive ?? this.isActive,
      minimumAmount: minimumAmount ?? this.minimumAmount,
      maximumAmount: maximumAmount ?? this.maximumAmount,
      processingFee: processingFee ?? this.processingFee,
      processingFeeType: processingFeeType ?? this.processingFeeType,
      supportedNetworks: supportedNetworks ?? this.supportedNetworks,
      supportedCards: supportedCards ?? this.supportedCards,
      supportedBanks: supportedBanks ?? this.supportedBanks,
      instructions: instructions ?? this.instructions,
      logoUrl: logoUrl ?? this.logoUrl,
      sortOrder: sortOrder ?? this.sortOrder,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  // Helper methods
  String getFormattedProcessingFee() {
    if (processingFeeType == 'percentage') {
      return '${processingFee}%';
    } else {
      return 'GHS ${processingFee.toStringAsFixed(2)}';
    }
  }

  bool isAmountWithinLimits(double amount) {
    return amount >= minimumAmount && amount <= maximumAmount;
  }

  String getSupportedNetworksString() {
    if (supportedNetworks.isEmpty) return 'All networks';
    return supportedNetworks.join(', ');
  }

  String getSupportedCardsString() {
    if (supportedCards.isEmpty) return 'All cards';
    return supportedCards.join(', ');
  }
}