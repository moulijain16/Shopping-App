import "package:flutter/material.dart";
import "package:shoppingapp/pages/all_products.dart";
import "package:shoppingapp/pages/category_products.dart";
import "package:shoppingapp/widget/category_data.dart";

/// Portrait photo tile for a category, with the name over a soft dark fade.
/// Missing photos fall back to a pastel icon card, so the row never breaks.
/// Pass width/height for a fixed size (home row) or leave null to fill (grid).
class CategoryTile extends StatelessWidget {
  final ShopCategory category;
  final double? width, height;
  const CategoryTile(
      {super.key, required this.category, this.width, this.height});

  bool get isAll => category.name == "All";

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => isAll
                ? AllProducts()
                : CategoryProduct(category: category.name),
          ),
        );
      },
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
                color: Colors.black12, blurRadius: 6, offset: Offset(0, 3)),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Stack(
            fit: StackFit.expand,
            children: [
              isAll
                  ? _allBackground()
                  : Image.asset(
                      category.imagePath,
                      fit: BoxFit.cover,
                      alignment: Alignment.topCenter,
                      errorBuilder: (c, e, s) => _iconFallback(),
                    ),
              // Bottom fade keeps the white label readable on any photo
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: 60,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                      colors: [Colors.black.withValues(alpha: 0.65), Colors.transparent],
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 6,
                right: 6,
                bottom: 8,
                child: Text(
                  category.name,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    height: 1.15,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _allBackground() {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.accent, AppColors.fashion],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      alignment: Alignment(0, -0.3),
      child: Icon(category.icon, size: 40, color: Colors.white),
    );
  }

  Widget _iconFallback() {
    return Container(
      color: category.tint,
      alignment: Alignment(0, -0.3),
      child: Icon(category.icon, size: 40, color: AppColors.fashion),
    );
  }
}
