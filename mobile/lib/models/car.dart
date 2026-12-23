class Car {
  final String id;
  final String brand;
  final String model;
  final int year;
  final double pricePerDay;
  final String imageUrl;
  final String description;
  final bool isAvailable;
  final Map<String, dynamic> specifications;

  Car({
    required this.id,
    required this.brand,
    required this.model,
    required this.year,
    required this.pricePerDay,
    required this.imageUrl,
    required this.description,
    this.isAvailable = true,
    required this.specifications,
  });

  factory Car.fromJson(Map<String, dynamic> json) {
    return Car(
      id: json['id'],
      brand: json['brand'],
      model: json['model'],
      year: json['year'],
      pricePerDay: json['pricePerDay'].toDouble(),
      imageUrl: json['imageUrl'],
      description: json['description'],
      isAvailable: json['isAvailable'] ?? true,
      specifications: json['specifications'] ?? {},
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'brand': brand,
      'model': model,
      'year': year,
      'pricePerDay': pricePerDay,
      'imageUrl': imageUrl,
      'description': description,
      'isAvailable': isAvailable,
      'specifications': specifications,
    };
  }
}
