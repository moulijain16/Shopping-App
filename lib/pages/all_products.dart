import "package:cloud_firestore/cloud_firestore.dart";
import "package:flutter/material.dart";
import "package:shoppingapp/services/database.dart";
import "package:shoppingapp/widget/category_data.dart";
import "package:shoppingapp/widget/product_card.dart";
import "package:shoppingapp/widget/support_widget.dart";

class AllProducts extends StatefulWidget {
  const AllProducts({super.key});

  @override
  State<AllProducts> createState() => _AllProductsState();
}

class _AllProductsState extends State<AllProducts> {
  final Stream<QuerySnapshot> productsStream =
      DatabaseMethods().getProductsInCategories(productCategoryNames);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color(0xfff2f2f2),
      appBar: AppBar(
        backgroundColor: Color(0xfff2f2f2),
        centerTitle: true,
        title: Text("All Products", style: AppWidget.semiboldTextFeildStyle()),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: productsStream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text("Error: ${snapshot.error}"));
          }
          if (!snapshot.hasData) {
            return Center(
                child: CircularProgressIndicator(color: AppColors.accent));
          }
          final docs = snapshot.data!.docs;
          if (docs.isEmpty) {
            return Center(child: Text("No products yet"));
          }
          return GridView.builder(
            padding: EdgeInsets.all(20),
            gridDelegate: productGridDelegate,
            itemCount: docs.length,
            itemBuilder: (context, index) {
              return ProductCard(
                  product: docs[index].data() as Map<String, dynamic>);
            },
          );
        },
      ),
    );
  }
}
