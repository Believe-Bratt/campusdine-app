class Newsletter {
  final String id;
  final String title;
  final String content;
  final String? image;
  final String? imageUrl;
  final DateTime createdAt;

  Newsletter({
    required this.id,
    required this.title,
    required this.content,
    this.image,
    this.imageUrl,
    required this.createdAt,
  });

  factory Newsletter.fromJson(Map<String, dynamic> json) {
    String? rawImage = json['image'] ?? json['image_url'] ?? json['imageUrl'] ?? json['banner'];
    String? imageUrl = rawImage;
    
    // If it's a relative path, prepend the base URL (strip /v1 if needed)
    if (imageUrl != null && !imageUrl.startsWith('http') && !imageUrl.startsWith('assets/')) {
      const String baseUrl = 'https://94bf32eaf7bc.ngrok-free.app'; // Base without /v1
      imageUrl = '$baseUrl/${imageUrl.startsWith('/') ? imageUrl.substring(1) : imageUrl}';
    }

    return Newsletter(
      id: json['id']?.toString() ?? '',
      title: json['title'] ?? '',
      content: json['content'] ?? '',
      image: rawImage,
      imageUrl: imageUrl,
      createdAt: json['created_at'] != null 
          ? DateTime.parse(json['created_at']) 
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'content': content,
      'image': image,
      'image_url': imageUrl,
      'created_at': createdAt.toIso8601String(),
    };
  }
}
