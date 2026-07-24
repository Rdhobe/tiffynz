class ExtraItemModel {
  final String id;
  final String name;
  final String subtitle;
  final int price;
  final String image;

  ExtraItemModel({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.price,
    required this.image,
  });

  factory ExtraItemModel.fromMap(Map<String, dynamic> map) {
    return ExtraItemModel(
      id: map['id'],
      name: map['name'],
      subtitle: map['subtitle'],
      price: map['price'],
      image: map['image'] ?? "assets/images/paneertikka.png",
    );
  }
}
