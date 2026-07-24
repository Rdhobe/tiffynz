// lib/providers/address_provider.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/saved_address.dart';

// State class to hold both addresses and selected address
class AddressState {
  final List<SavedAddress> addresses;
  final SavedAddress? selectedAddress;

  const AddressState({
    this.addresses = const [],
    this.selectedAddress,
  });

  String get currentAddressText {
    if (selectedAddress != null) {
      String address = "${selectedAddress!.flatNo}, ${selectedAddress!.buildingName},${selectedAddress!.landmark}, ${selectedAddress!.area}, ${selectedAddress!.city}, ${selectedAddress!.postalCode}";
      return address;
    }
    return addresses.isNotEmpty ? addresses.first.fullAddress : "No address selected";
  }

  AddressState copyWith({
    List<SavedAddress>? addresses,
    SavedAddress? selectedAddress,
  }) {
    return AddressState(
      addresses: addresses ?? this.addresses,
      selectedAddress: selectedAddress ?? this.selectedAddress,
    );
  }
}

class AddressNotifier extends Notifier<AddressState> {
  @override
  AddressState build() => const AddressState();

  void addAddress(SavedAddress address) {
    final newAddresses = [...state.addresses, address];
    state = state.copyWith(
      addresses: newAddresses,
      // Auto-select if this is the first address or marked as default
      selectedAddress: state.selectedAddress ?? 
                      (address.isDefault ? address : null),
    );
  }

  void updateAddress(SavedAddress updatedAddress) {
    final index = state.addresses.indexWhere((address) => address.id == updatedAddress.id);
    if (index != -1) {
      final newAddresses = [...state.addresses];
      newAddresses[index] = updatedAddress;
      state = state.copyWith(
        addresses: newAddresses,
        // Update selected address if it was the one being updated
        selectedAddress: state.selectedAddress?.id == updatedAddress.id 
            ? updatedAddress 
            : state.selectedAddress,
      );
    }
  }

  void deleteAddress(String id) {
    final newAddresses = state.addresses.where((address) => address.id != id).toList();
    state = state.copyWith(
      addresses: newAddresses,
      // Clear selected address if it was deleted
      selectedAddress: state.selectedAddress?.id == id ? null : state.selectedAddress,
    );
  }

  void selectAddress(SavedAddress address) {
    state = state.copyWith(selectedAddress: address);
  }

  void setDefaultAddress(String id) {
  final updatedAddresses =
      state.addresses.map((address) {

    return address.copyWith(
      isDefault: address.id == id,
    );

  }).toList();

  final selected =
      updatedAddresses.firstWhere(
    (address) => address.id == id,
  );

  state = state.copyWith(
    addresses: updatedAddresses,
    selectedAddress: selected,
  );
}

  void setAddresses(
  List<SavedAddress> addresses,
) {

  SavedAddress? selected;

  if (addresses.isNotEmpty) {

    try {
      selected = addresses.firstWhere(
        (addr) => addr.isDefault,
      );
    } catch (_) {
      selected = addresses.first;
    }
  }

  state = AddressState(
    addresses: addresses,
    selectedAddress: selected,
  );
}

  void clearAddresses() {
    state = const AddressState();
  }

  // Helper getters
  SavedAddress? get defaultAddress {
    try {
      return state.addresses.firstWhere((address) => address.isDefault);
    } catch (e) {
      return null;
    }
  }

  List<SavedAddress> get nonDefaultAddresses {
    return state.addresses.where((address) => !address.isDefault).toList();
  }

  int get addressCount {
    return state.addresses.length;
  }

  bool get hasDefaultAddress {
    return state.addresses.any((address) => address.isDefault);
  }
}

final addressProvider = NotifierProvider<AddressNotifier, AddressState>(() {
  return AddressNotifier();
});