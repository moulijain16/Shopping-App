import "package:flutter/material.dart";
import "package:shoppingapp/widget/category_data.dart";
import "package:shoppingapp/widget/category_tile.dart";
import "package:shoppingapp/widget/support_widget.dart";

class AllCategories extends StatelessWidget {
  const AllCategories({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color(0xfff2f2f2),
      appBar: AppBar(
        backgroundColor: Color(0xfff2f2f2),
        centerTitle: true,
        title: Text("Shop by Category", style: AppWidget.semiboldTextFeildStyle()),
      ),
      body: GridView.builder(
        padding: EdgeInsets.all(16),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 0.7,
        ),
        itemCount: shopCategories.length,
        itemBuilder: (context, index) {
          return CategoryTile(category: shopCategories[index]);
        },
      ),
    );
  }
}
