class University {
  final int id;
  final String name;

  University({required this.id, required this.name});

  factory University.fromJson(Map<String, dynamic> json) {
    return University(
      id: json['id'] is int ? json['id'] : int.parse(json['id'].toString()),
      name: json['name'] ?? '',
    );
  }

  Map<String, dynamic> toJson() => {'id': id, 'name': name};
}

class Campus {
  final int id;
  final int universityId;
  final String name;

  Campus({required this.id, required this.universityId, required this.name});

  factory Campus.fromJson(Map<String, dynamic> json) {
    return Campus(
      id: json['id'] is int ? json['id'] : int.parse(json['id'].toString()),
      universityId: json['university_id'] is int 
          ? json['university_id'] 
          : int.parse(json['university_id'].toString()),
      name: json['name'] ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'university_id': universityId,
    'name': name,
  };
}

class FoodCategory {
  final String id;
  final String name;
  final String? iconName;

  FoodCategory({required this.id, required this.name, this.iconName});

  factory FoodCategory.fromJson(Map<String, dynamic> json) {
    return FoodCategory(
      id: json['id']?.toString() ?? '',
      name: json['name'] ?? '',
      iconName: json['icon_name'] ?? json['icon'],
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'icon_name': iconName,
  };
}
