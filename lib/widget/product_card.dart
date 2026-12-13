import "package:flutter/material.dart";
import "package:shoppingapp/pages/product_detail.dart";
import "package:shoppingapp/widget/category_data.dart";

/// Grid card for a product map from Firestore; tapping opens ProductDetail.
class ProductCard extends StatefulWidget {
  final Map<String, dynamic> product;
  const ProductCard({super.key, required this.product});

  @override
  State<ProductCard> createState() => _ProductCardState();
}

class _ProductCardState extends State<ProductCard> {
  bool _imageUnavailable = false;

  String _field(String key) => (product[key] ?? "").toString();

  Map<String, dynamic> get product => widget.product;

  List<Map<String, dynamic>> get _colors {
    final value = product["Colors"];
    if (value is! List) return const [];
    return value
        .whereType<Map>()
        .map((color) => Map<String, dynamic>.from(color))
        .where((color) => (color["name"] ?? "").toString().isNotEmpty)
        .toList();
  }

  void _openProduct({String? initialColor}) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ProductDetail(
          detail: _field("Detail"),
          price: _field("Price"),
          name: _field("Name"),
          image: _field("Image"),
          product: product,
          initialColor: initialColor,
        ),
      ),
    );
  }

  void _hideUnavailableImage() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !_imageUnavailable) {
        setState(() => _imageUnavailable = true);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_imageUnavailable || _field("Image").isEmpty) {
      return const SizedBox.shrink();
    }

    return GestureDetector(
      onTap: () => _openProduct(),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Container(
                width: double.infinity,
                color: AppColors.blush,
                child: Image.network(
                  _field("Image"),
                  fit: BoxFit.cover,
                  errorBuilder: (c, e, s) {
                    _hideUnavailableImage();
                    return const Icon(
                      Icons.image_not_supported_outlined,
                      size: 50,
                      color: AppColors.fashion,
                    );
                  },
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _field("Name"),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (_field("Category").isNotEmpty)
                    Text(
                      _field("Category"),
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.fashion,
                      ),
                    ),
                  if (_colors.isNotEmpty) ...[
                    const SizedBox(height: 7),
                    SizedBox(
                      height: 24,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: _colors.length > 5 ? 5 : _colors.length,
                        separatorBuilder: (context, index) =>
                            const SizedBox(width: 6),
                        itemBuilder: (context, index) {
                          final color = _colors[index];
                          return Tooltip(
                            message: (color["name"] ?? "").toString(),
                            child: GestureDetector(
                              onTap: () => _openProduct(
                                initialColor: (color["name"] ?? "").toString(),
                              ),
                              child: Container(
                                width: 21,
                                height: 21,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: _colorFromHex(color["hex"]),
                                  border: Border.all(color: Colors.black26),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        "₹${_field("Price")}",
                        style: const TextStyle(
                          color: AppColors.accent,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Tooltip(
                        message: "Choose size and color",
                        child: GestureDetector(
                          onTap: () => _openProduct(),
                          child: Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: AppColors.accent,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(
                              Icons.shopping_bag_outlined,
                              color: Colors.white,
                              size: 18,
                            ),
                          ),
                        ),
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
  }

  Color _colorFromHex(dynamic value) {
    final hex = value?.toString().replaceFirst("#", "") ?? "";
    final parsed = int.tryParse(hex, radix: 16);
    return parsed == null ? Colors.grey : Color(0xFF000000 | parsed);
  }
}

/// 2 columns on phones; more columns on wide screens (web/tablet) so cards
/// stay a sensible size instead of stretching across the whole window.
const productGridDelegate = SliverGridDelegateWithMaxCrossAxisExtent(
  maxCrossAxisExtent: 240,
  childAspectRatio: 0.66,
  mainAxisSpacing: 14,
  crossAxisSpacing: 14,
);
