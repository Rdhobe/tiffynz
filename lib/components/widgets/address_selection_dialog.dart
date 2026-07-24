// Alternative version that fetches addresses from provider
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tiffynz/components/pages/address_page.dart';
import 'package:tiffynz/models/saved_address.dart';
import 'package:tiffynz/providers/address_provider.dart';

class AddressSelectionDialog extends ConsumerWidget {
  final Function(SavedAddress) onAddressSelected;

  const AddressSelectionDialog({
    super.key,
    required this.onAddressSelected,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final addressState = ref.watch(addressProvider);
    final addresses = addressState.addresses;
    final selectedAddress = addressState.selectedAddress;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Container(
        padding: const EdgeInsets.all(20),
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.7,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Select Delivery Address',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            
            if (addresses.isEmpty)
              const Padding(
                padding: EdgeInsets.all(20),
                child: Column(
                  children: [
                    Icon(Icons.location_off, size: 48, color: Colors.grey),
                    SizedBox(height: 8),
                    Text('No saved addresses'),
                    SizedBox(height: 8),
                    Text(
                      'Please add an address to continue',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                  ],
                ),
              )
            else
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: addresses.length,
                  itemBuilder: (context, index) {
                    final address = addresses[index];
                    return ListTile(
                      leading: Icon(
                        address.label == 'Home' ? Icons.home : 
                        address.label == 'Work' ? Icons.work : 
                        Icons.location_on,
                        color: Colors.green,
                      ),
                      title: Text(
                        address.label,
                        style: const TextStyle(fontWeight: FontWeight.w500),
                      ),
                      subtitle: Text(
                        address.fullAddress,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: address.isDefault 
                          ? const Icon(Icons.star, color: Colors.orange) 
                          : null,
                      tileColor: selectedAddress?.id == address.id 
                          ? Colors.green.shade50 
                          : null,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      onTap: () {
                        onAddressSelected(address);
                      },
                    );
                  },
                ),
              ),
            
            const SizedBox(height: 16),
            
            Row(
              children: [
                Expanded(
                  child: TextButton.icon(
                    onPressed: () {
                      Navigator.of(context).pop();
                      Future.microtask(() {
                        Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const AddressPage()),
                        );
                      });
                    },
                    icon: const Icon(Icons.add, color: Colors.green),
                    label: const Text('Add New Address'),
                    style: TextButton.styleFrom(
                      foregroundColor: Colors.green,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
                Expanded(
                  child: TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Cancel'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}