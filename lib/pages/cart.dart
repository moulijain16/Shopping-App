import "package:cloud_firestore/cloud_firestore.dart";
import "package:flutter/material.dart";
import "package:shoppingapp/pages/product_detail.dart";
import "package:shoppingapp/services/database.dart";
import "package:shoppingapp/services/user_session.dart";
import "package:shoppingapp/widget/category_data.dart";
import "package:shoppingapp/widget/support_widget.dart";

/// Adds a product map (Name, Image, Price, Detail, Category) to the
/// signed-in user's cart and shows a confirmation.
Future<void> addProductToCart(
  BuildContext context,
  Map<String, dynamic> product,
) async {
  final messenger = ScaffoldMessenger.of(context);
  final email = await UserSession.currentEmail();
  if (email == null) {
    messenger.showSnackBar(
      SnackBar(
        backgroundColor: Colors.redAccent,
        content: Text("Please log in to add items to your cart"),
      ),
    );
    return;
  }
  try {
    await DatabaseMethods().addToCart(email, product);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        backgroundColor: AppColors.fashion,
        duration: Duration(seconds: 2),
        content: Text("${product["Name"]} added to cart"),
      ),
    );
  } catch (e) {
    messenger.showSnackBar(
      SnackBar(
        backgroundColor: Colors.redAccent,
        content: Text("Could not add to cart: $e"),
      ),
    );
  }
}

/// Firestore may return numbers as int or double (on web), so normalise.
int qtyOf(Map<String, dynamic> m) => (m["Quantity"] as num?)?.toInt() ?? 1;

double parsePrice(String price) =>
    double.tryParse(price.replaceAll(RegExp(r"[^0-9.]"), "")) ?? 0;

/// Bag icon with a live item-count badge; opens the cart.
class CartButton extends StatefulWidget {
  const CartButton({super.key});

  @override
  State<CartButton> createState() => _CartButtonState();
}

class _CartButtonState extends State<CartButton> {
  Stream<QuerySnapshot>? cartStream;

  @override
  void initState() {
    super.initState();
    UserSession.currentEmail().then((email) {
      if (email != null && mounted) {
        setState(() => cartStream = DatabaseMethods().getCart(email));
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => CartPage()),
      ),
      child: StreamBuilder<QuerySnapshot>(
        stream: cartStream,
        builder: (context, snapshot) {
          int count = 0;
          for (final d in snapshot.data?.docs ?? []) {
            count += qtyOf(d.data() as Map<String, dynamic>);
          }
          return Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                padding: EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(
                  Icons.shopping_bag_outlined,
                  size: 28,
                  color: Colors.black,
                ),
              ),
              if (count > 0)
                Positioned(
                  right: -4,
                  top: -4,
                  child: Container(
                    padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    constraints: BoxConstraints(minWidth: 20),
                    decoration: BoxDecoration(
                      color: AppColors.accent,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      "$count",
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class CartPage extends StatefulWidget {
  const CartPage({super.key});

  @override
  State<CartPage> createState() => _CartPageState();
}

class _CartPageState extends State<CartPage> {
  Stream<QuerySnapshot>? cartStream;
  bool loading = true;

  @override
  void initState() {
    super.initState();
    UserSession.currentEmail().then((email) {
      if (!mounted) return;
      setState(() {
        if (email != null) cartStream = DatabaseMethods().getCart(email);
        loading = false;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color(0xfff2f2f2),
      appBar: AppBar(
        backgroundColor: Color(0xfff2f2f2),
        centerTitle: true,
        title: Text("My Cart", style: AppWidget.semiboldTextFeildStyle()),
      ),
      body: loading
          ? Center(child: CircularProgressIndicator(color: AppColors.accent))
          : cartStream == null
          ? Center(child: Text("Please log in to see your cart"))
          : StreamBuilder<QuerySnapshot>(
              stream: cartStream,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(child: Text("Error: ${snapshot.error}"));
                }
                if (!snapshot.hasData) {
                  return Center(
                    child: CircularProgressIndicator(color: AppColors.accent),
                  );
                }
                final docs = snapshot.data!.docs;
                if (docs.isEmpty) return _emptyCart();

                double total = 0;
                for (final d in docs) {
                  final m = d.data() as Map<String, dynamic>;
                  total += parsePrice((m["Price"] ?? "").toString()) * qtyOf(m);
                }

                return Column(
                  children: [
                    Expanded(
                      child: ListView.builder(
                        padding: EdgeInsets.all(16),
                        itemCount: docs.length,
                        itemBuilder: (context, i) => _cartItem(docs[i]),
                      ),
                    ),
                    _totalBar(total),
                  ],
                );
              },
            ),
    );
  }

  Widget _emptyCart() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.shopping_bag_outlined, size: 80, color: AppColors.fashion),
          SizedBox(height: 12),
          Text("Your cart is empty", style: AppWidget.semiboldTextFeildStyle()),
          SizedBox(height: 6),
          Text(
            "Add your favourite styles to see them here",
            style: TextStyle(color: Colors.black54),
          ),
        ],
      ),
    );
  }

  Widget _cartItem(QueryDocumentSnapshot doc) {
    final m = doc.data() as Map<String, dynamic>;
    final qty = qtyOf(m);
    final name = (m["Name"] ?? "").toString();
    final price = (m["Price"] ?? "").toString();
    final image = (m["Image"] ?? "").toString();

    return GestureDetector(
      // Open the product to buy it with the existing Buy Now flow
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => ProductDetail(
            detail: (m["Detail"] ?? "").toString(),
            price: price,
            name: name,
            image: image,
            product: m,
            initialColor: (m["Color"] ?? "").toString().isEmpty
                ? null
                : (m["Color"] ?? "").toString(),
            initialSize: (m["Size"] ?? "").toString().isEmpty
                ? null
                : (m["Size"] ?? "").toString(),
          ),
        ),
      ),
      child: Container(
        margin: EdgeInsets.only(bottom: 12),
        padding: EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.network(
                image,
                height: 90,
                width: 75,
                fit: BoxFit.cover,
                errorBuilder: (c, e, s) => Container(
                  height: 90,
                  width: 75,
                  color: AppColors.blush,
                  child: Icon(
                    Icons.checkroom_rounded,
                    color: AppColors.fashion,
                  ),
                ),
              ),
            ),
            SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  SizedBox(height: 4),
                  Text(
                    "\$$price",
                    style: TextStyle(
                      color: AppColors.accent,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if ((m["Color"] ?? "").toString().isNotEmpty ||
                      (m["Size"] ?? "").toString().isNotEmpty) ...[
                    SizedBox(height: 4),
                    Text(
                      [
                        if ((m["Color"] ?? "").toString().isNotEmpty)
                          "Color: ${m["Color"]}",
                        if ((m["Size"] ?? "").toString().isNotEmpty)
                          "Size: ${m["Size"]}",
                      ].join(" · "),
                      style: TextStyle(color: Colors.black54, fontSize: 12),
                    ),
                  ],
                  SizedBox(height: 8),
                  Row(
                    children: [
                      _qtyButton(
                        Icons.remove,
                        () => DatabaseMethods().updateCartQuantity(
                          doc.id,
                          qty - 1,
                        ),
                      ),
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: 12),
                        child: Text(
                          "$qty",
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      _qtyButton(
                        Icons.add,
                        () => DatabaseMethods().updateCartQuantity(
                          doc.id,
                          qty + 1,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: "Remove",
              icon: Icon(Icons.delete_outline, color: Colors.black54),
              onPressed: () => DatabaseMethods().removeFromCart(doc.id),
            ),
          ],
        ),
      ),
    );
  }

  Widget _qtyButton(IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.all(4),
        decoration: BoxDecoration(
          border: Border.all(color: AppColors.fashion),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, size: 18, color: AppColors.fashion),
      ),
    );
  }

  Widget _totalBar(double total) {
    return Container(
      padding: EdgeInsets.fromLTRB(20, 16, 20, 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Row(
        children: [
          Text("Total", style: AppWidget.lightTextFeildStyle()),
          Spacer(),
          Text(
            "\$${total.toStringAsFixed(2)}",
            style: TextStyle(
              color: AppColors.accent,
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}
