import 'package:flutter/material.dart';
import 'package:tiffynz/models/kitchen.dart';
import 'package:tiffynz/services/menu_service.dart';
import 'package:tiffynz/models/menu.dart';

class KitchenMenuPage extends StatefulWidget {
  final Kitchen kitchen;
  const KitchenMenuPage({super.key, required this.kitchen});

  @override
  State<KitchenMenuPage> createState() => _KitchenMenuPageState();
}

class _KitchenMenuPageState extends State<KitchenMenuPage> {
  final _menuService = MenuService();
  List<Menu> _menus = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadMenus();
  }

  Future<void> _loadMenus() async {
    setState(() => _isLoading = true);
    final menus = await _menuService.getTodayMenuForKitchen(widget.kitchen.id);
    if (!mounted) return;
    setState(() {
      _menus = menus;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.kitchen.name),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _menus.isEmpty
              ? Center(child: Text('No menu available for today'))
              : ListView.separated(
                  padding: const EdgeInsets.all(12),
                  itemCount: _menus.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final menu = _menus[index];
                    return Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 6)],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(menu.title, style: const TextStyle(fontWeight: FontWeight.bold)),
                          if (menu.items.isNotEmpty) ...[
                            const SizedBox(height: 6),
                            Text(menu.items.join(', '), maxLines: 2, overflow: TextOverflow.ellipsis),
                          ],
                          const SizedBox(height: 8),
                          Text('₹${menu.price}', style: const TextStyle(color: Colors.green)),
                        ],
                      ),
                    );
                  },
                ),
    );
  }
}
