import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tiffynz/models/cart_item.dart';

class CartNotifier extends Notifier<List<CartItem>> {
  @override
  List<CartItem> build() => [];

  void addItem(CartItem item) {
    final index = state.indexWhere((element) => element.id == item.id);
    if (index != -1) {
      final newState = [...state];
      newState[index].quantity += 1;
      state = newState;
    } else {
      state = [...state, item];
    }
  }

  void removeItem(String id) {
    state = state.where((item) => item.id != id).toList();
  }

  void updateQuantity(String id, int quantity) {
    if (quantity <= 0) {
      removeItem(id);
      return;
    }
    final index = state.indexWhere((element) => element.id == id);
    if (index != -1) {
      final newState = [...state];
      newState[index].quantity = quantity;
      state = newState;
    }
  }

  void clearCart() {
    state = [];
  }

  int get totalAmount {
    return state.fold(0, (sum, item) => sum + (item.price * item.quantity));
  }

  int get itemCount {
    return state.fold(0, (sum, item) => sum + item.quantity);
  }
}

final cartProvider = NotifierProvider<CartNotifier, List<CartItem>>(() {
  return CartNotifier();
});
