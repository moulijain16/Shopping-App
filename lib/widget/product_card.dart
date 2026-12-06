import "package:flutter/material.dart";
import "package:shoppingapp/pages/cart.dart";
import "package:shoppingapp/pages/product_detail.dart";
import "package:shoppingapp/widget/category_data.dart";

/// Grid card for a product map from Firestore; tapping opens ProductDetail.
class ProductCard extends StatelessWidget {
  final Map<String, dynamic> product;
  const ProductCard({super.key, required this.product});

  String _field(String key) => (product[key] ?? "").toString();

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => ProductDetail(
              detail: _field("Detail"),
              price: _field("Price"),
              name: _field("Name"),
              image: _field("Image"),
            ),
          ),
        );
      },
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
                  errorBuilder: (c, e, s) => const Icon(Icons.checkroom_rounded,
                      size: 50, color: AppColors.fashion),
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
                        fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  if (_field("Category").isNotEmpty)
                    Text(
                      _field("Category"),
                      style: const TextStyle(
                          fontSize: 12, color: AppColors.fashion),
                    ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        "\$${_field("Price")}",
                        style: const TextStyle(
                            color: AppColors.accent,
                            fontSize: 18,
                            fontWeight: FontWeight.bold),
                      ),
                      // Quick add to cart (doesn't open the product)
                      Tooltip(
                        message: "Add to cart",
                        child: GestureDetector(
                          onTap: () => addProductToCart(context, product),
                          child: Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                                color: AppColors.accent,
                                borderRadius: BorderRadius.circular(8)),
                            child: const Icon(Icons.add_shopping_cart_rounded,
                                color: Colors.white, size: 18),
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
