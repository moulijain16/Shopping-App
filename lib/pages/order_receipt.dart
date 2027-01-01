import 'package:flutter/material.dart';
import 'package:shoppingapp/widget/category_data.dart';

class OrderReceiptPage extends StatelessWidget {
  final String productName;
  final String productDetail;
  final String productImage;
  final String price;
  final String size;
  final String color;
  final String deliveryAddress;
  final String estimatedDelivery;
  final String returnPolicy;

  const OrderReceiptPage({
    super.key,
    required this.productName,
    required this.productDetail,
    required this.productImage,
    required this.price,
    required this.size,
    required this.color,
    required this.deliveryAddress,
    this.estimatedDelivery = '5 to 7 days',
    this.returnPolicy = '7-day easy return',
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.blush,
      appBar: AppBar(
        backgroundColor: AppColors.blush,
        elevation: 0,
        title: const Text(
          'Order Receipt',
          style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
        ),
        iconTheme: const IconThemeData(color: Colors.black),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                children: [
                  const Icon(
                    Icons.check_circle_rounded,
                    color: Colors.green,
                    size: 64,
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Your order is confirmed',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Thank you for shopping with us!',
                    style: TextStyle(color: Colors.black54),
                  ),
                  const Divider(height: 30),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: productImage.isNotEmpty
                            ? Image.network(
                                productImage,
                                width: 72,
                                height: 72,
                                fit: BoxFit.cover,
                                errorBuilder: (c, e, s) => Container(
                                  width: 72,
                                  height: 72,
                                  color: AppColors.blush,
                                  child: const Icon(
                                    Icons.image_not_supported_outlined,
                                  ),
                                ),
                              )
                            : Container(
                                width: 72,
                                height: 72,
                                color: AppColors.blush,
                                child: const Icon(Icons.shopping_bag_outlined),
                              ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              productName,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            if (productDetail.isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Text(
                                productDetail,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.black54,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                            const SizedBox(height: 6),
                            Text(
                              'Size: $size   •   Color: $color',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              '₹$price',
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.bold,
                                color: AppColors.accent,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 30),
                  _infoRow(
                    Icons.location_on_outlined,
                    'Delivery Address',
                    deliveryAddress,
                  ),
                  const SizedBox(height: 14),
                  _infoRow(
                    Icons.schedule_outlined,
                    'Estimated Delivery',
                    estimatedDelivery,
                  ),
                  const SizedBox(height: 14),
                  _infoRow(
                    Icons.assignment_return_outlined,
                    'Return Policy',
                    returnPolicy,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () =>
                    Navigator.of(context).popUntil((route) => route.isFirst),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.accent,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  'Continue Shopping',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _infoRow(IconData icon, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: AppColors.accent),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 12,
                  color: Colors.black54,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
