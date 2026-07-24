import 'package:tiffynz/models/menu.dart';
import 'package:tiffynz/models/extra_item.dart';

class CartItem {
  final String id;
  final String name;
  final String subtitle;
  final int price;
  final String image;
  int quantity;
  final dynamic originalObject; // Menu or ExtraItemModel

  CartItem({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.price,
    required this.image,
    this.quantity = 1,
    this.originalObject,
  });

  factory CartItem.fromMenu(Menu menu) {
    return CartItem(
      id: "menu_${menu.title}_${menu.scheduledDate.millisecondsSinceEpoch}",
      name: menu.title,
      subtitle: menu.menutype,
      price: menu.price,
      image: "assets/images/paneer_butter.png", // Use fallback
      originalObject: menu,
    );
  }

  factory CartItem.fromExtraItem(ExtraItemModel extra) {
    return CartItem(
      id: "extra_${extra.id}",
      name: extra.name,
      subtitle: extra.subtitle,
      price: extra.price,
      image: extra.image,
      originalObject: extra,
    );
  }
}
