import 'package:flutter/material.dart';
import 'package:tiffynz/models/coupon.dart';
import 'package:tiffynz/services/catalog_service.dart';
class CouponsPage extends StatefulWidget {
  const CouponsPage({super.key});

  @override
  State<CouponsPage> createState() => _CouponsPageState();
}

class _CouponsPageState extends State<CouponsPage> {
  final  _service = CatalogService();

  List<CouponModel> coupons = [];
  bool loading = true;
  Color getCouponColor(String color) {
  switch (color.toLowerCase()) {
    case 'orange':
      return Colors.orange;

    case 'blue':
      return Colors.blue;

    case 'red':
      return Colors.red;

    case 'purple':
      return Colors.purple;

    default:
      return Colors.green;
  }
}
String formatExpiry(DateTime? date) {
  if (date == null) return "No Expiry";

  const months = [
    '',
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec'
  ];

  return "Valid till ${date.day} ${months[date.month]}";
}
@override
  void initState() {
    super.initState();
    loadCoupons();
  }
  Future<void> loadCoupons() async {
    final data = await _service.getCoupons();

    setState(() {
      coupons = data;
      loading = false;
    });
  }
  @override
  Widget build(BuildContext context) {
   
    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      appBar: AppBar(
        title: const Text("Coupons & Offers"),
        backgroundColor: Colors.white,
        elevation: 0,
        foregroundColor: Colors.black,
      ),
      body: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: coupons.length,
        separatorBuilder: (context, index) => const SizedBox(height: 16),
        itemBuilder: (context, index) {
          final cp = coupons[index];
          final color = getCouponColor(cp.color);
          return Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: color.withOpacity(0.1),
                  blurRadius: 15,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: Stack(
                children: [
                  /// Side Accent
                  Positioned(
                    left: 0,
                    top: 0,
                    bottom: 0,
                    child: Container(width: 8, color: color),
                  ),
                  
                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                              decoration: BoxDecoration(
                                color: color.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: color.withOpacity(0.3)),
                              ),
                              child: Text(
                                cp.code,
                                style: TextStyle(
                                  color: getCouponColor(cp.color),
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 1.2,
                                ),
                              ),
                            ),
                            TextButton(
                              onPressed: () {},
                              child: const Text("APPLY", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.green)),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          cp.title,
                          style:  TextStyle(fontSize: 16, fontWeight: FontWeight.bold ,color: getCouponColor(cp.color)),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          cp.description,
                          style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Icon(Icons.access_time, size: 14, color: Colors.grey.shade400),
                            const SizedBox(width: 4),
                            Text(
                              formatExpiry(cp.expiryDate),
                              style: TextStyle(color: Colors.grey.shade400, fontSize: 12),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
