import "package:flutter/material.dart";
import "package:shoppingapp/pages/product_detail.dart";
import "package:shoppingapp/services/wishlist_service.dart";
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

  @override
  void initState() {
    super.initState();
    WishlistService.instance.ensureLoaded();
  }

  void _openProduct() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ProductDetail(
          detail: _field("Detail"),
          price: _field("Price"),
          name: _field("Name"),
          image: _field("Image"),
          product: product,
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
              child: Stack(
                children: [
                  Container(
                    width: double.infinity,
                    height: double.infinity,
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
                  Positioned(
                    top: 8,
                    right: 8,
                    child: ValueListenableBuilder<List<Map<String, dynamic>>>(
                      valueListenable: WishlistService.instance.items,
                      builder: (context, _, __) {
                        final saved = WishlistService.instance.isWishlisted(
                          _field("Name"),
                        );
                        return GestureDetector(
                          onTap: () => WishlistService.instance.toggle(product),
                          child: Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.9),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              saved
                                  ? Icons.favorite_rounded
                                  : Icons.favorite_border_rounded,
                              size: 18,
                              color: saved ? Colors.red : Colors.black54,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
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
                              Icons.add_shopping_cart_rounded,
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
}

/// 2 columns on phones; more columns on wide screens (web/tablet) so cards
/// stay a sensible size instead of stretching across the whole window.
const productGridDelegate = SliverGridDelegateWithMaxCrossAxisExtent(
  maxCrossAxisExtent: 240,
  childAspectRatio: 0.66,
  mainAxisSpacing: 14,
  crossAxisSpacing: 14,
);
