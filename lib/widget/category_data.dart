import "package:flutter/material.dart";

/// Brand colors: orange stays the main accent, plum adds a soft fashion touch.
class AppColors {
  static const Color accent = Color(0xFFfd6f3e);
  static const Color fashion = Color(0xFF8E4A6B); // muted plum
  static const Color blush = Color(0xFFFCEDE8); // soft peach-blush background
}

class ShopCategory {
  final String name;
  final IconData icon;
  final Color tint;
  
  const ShopCategory(this.name, this.icon, this.tint);

  /// File name used for files and paths, e.g. "Co-ord Sets" -> "co-ord-sets".
  String get slug => name
      .toLowerCase()
      .replaceAll(RegExp(r"[^a-z0-9]+"), "-")
      .replaceAll(RegExp(r"^-+|-+$"), "");

  /// Category photo: `assets/images/<slug>.jpeg` (e.g. dresses.jpeg).
  String get imagePath => "assets/images/$slug.jpeg";
}

// Soft pastel tile backgrounds, reused across categories.
const Color _peach = Color(0xFFFFE3D8);
const Color _rose = Color(0xFFF7E1EC);
const Color _lilac = Color(0xFFEDE5F7);
const Color _mint = Color(0xFFE2F3EC);
const Color _butter = Color(0xFFFFF3D6);
const Color _sky = Color(0xFFE3ECF7);

/// "All" opens every product; the rest map to a Firestore collection of the same name.
const List<ShopCategory> shopCategories = [
  ShopCategory("All", Icons.grid_view_rounded, _peach),
  ShopCategory("Dresses", Icons.woman_rounded, _rose),
  ShopCategory("Skirts", Icons.change_history_rounded, _lilac),
  ShopCategory("Shorts", Icons.beach_access_rounded, _mint),
  ShopCategory("Tops", Icons.checkroom_rounded, _butter),
  ShopCategory("T-shirts", Icons.dry_cleaning_rounded, _sky),
  ShopCategory("Shirts", Icons.work_outline_rounded, _peach),
  ShopCategory("Jeans", Icons.straighten_rounded, _rose),
  ShopCategory("Trousers", Icons.height_rounded, _lilac),
  ShopCategory("Co-ord Sets", Icons.style_rounded, _mint),
  ShopCategory("Jumpsuits", Icons.accessibility_new_rounded, _butter),
  ShopCategory("Rompers", Icons.wb_sunny_rounded, _sky),
  ShopCategory("Sarees", Icons.auto_awesome_rounded, _peach),
  ShopCategory("Suits", Icons.local_mall_rounded, _rose),
  ShopCategory("Salwar", Icons.spa_rounded, _lilac),
  ShopCategory("Anarkali Dresses", Icons.celebration_rounded, _mint),
  ShopCategory("Kurtis", Icons.local_florist_rounded, _butter),
  ShopCategory("Lehengas", Icons.diamond_rounded, _sky),
  ShopCategory("Indo-Western Wear", Icons.palette_rounded, _peach),
  ShopCategory("Dupattas", Icons.waves_rounded, _rose),
  ShopCategory("Winter Wear", Icons.ac_unit_rounded, _lilac),
  ShopCategory("Nightwear", Icons.bedtime_rounded, _mint),
];

/// Categories an admin can assign to a product (everything except "All").
List<String> get productCategoryNames =>
    shopCategories.where((c) => c.name != "All").map((c) => c.name).toList();

/// True only for products in one of the women's categories. Hides the old
/// electronics items (Watch, Laptop, TV...) still stored in Firestore.
bool isShopProduct(Map<String, dynamic> product) =>
    productCategoryNames.contains((product["Category"] ?? "").toString());
