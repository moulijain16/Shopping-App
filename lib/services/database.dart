import "package:cloud_firestore/cloud_firestore.dart";

class DatabaseMethods {
  Future addUserDetails(Map<String, dynamic> userInfoMap, String id) async {
    return await FirebaseFirestore.instance
        .collection("users")
        .doc(id)
        .set(userInfoMap);
  }

  Future addAllProducts(Map<String, dynamic> userInfoMap) async {
    return await FirebaseFirestore.instance
        .collection("Products")
        .add(userInfoMap);
  }

  Future addProduct(
    Map<String, dynamic> userInfoMap,
    String categoryname,
  ) async {
    userInfoMap["Category"] = categoryname;
    return await FirebaseFirestore.instance
        .collection(categoryname)
        .add(userInfoMap);
  }

  Stream<QuerySnapshot> getProducts(String category) {
    return FirebaseFirestore.instance.collection(category).snapshots();
  }

  Future<Stream<QuerySnapshot>> getOrders(String email) async {
    return FirebaseFirestore.instance
        .collection("Orders")
        .where("Email", isEqualTo: email)
        .snapshots();
  }

  Stream<QuerySnapshot> getAllOrders() {
    return FirebaseFirestore.instance.collection("Orders").snapshots();
  }

  Future<void> updateOrderStatus(String docId, String status) async {
    await FirebaseFirestore.instance.collection("Orders").doc(docId).update({
      "Status": status,
    });
  }

  Future orderDetails(Map<String, dynamic> userInfoMap) async {
    return await FirebaseFirestore.instance
        .collection("Orders")
        .add(userInfoMap);
  }

  Stream<QuerySnapshot> getAllProductsStream() {
    return FirebaseFirestore.instance.collection("Products").snapshots();
  }

  Future<QuerySnapshot> search(String firstLetter) async {
    return await FirebaseFirestore.instance
        .collection("Products")
        .where(
          "Searchkey",
          isEqualTo: firstLetter.substring(0, 1).toUpperCase(),
        )
        .get();
  }

  Future addOffer(Map<String, dynamic> offerInfoMap) async {
    return await FirebaseFirestore.instance
        .collection("Offers")
        .add(offerInfoMap);
  }

  Stream<QuerySnapshot> getOffersStream() {
    return FirebaseFirestore.instance.collection("Offers").snapshots();
  }

  Future<void> updateUserImage(String id, String imageUrl) async {
    await FirebaseFirestore.instance.collection("users").doc(id).set({
      "Image": imageUrl,
    }, SetOptions(merge: true));
  }

  // ---------- Products in the shop's categories (paged) ----------
  // Firestore allows up to 30 values in whereIn; the shop has 21 categories.
  Stream<QuerySnapshot> getProductsInCategories(
    List<String> categories, {
    int? limit,
  }) {
    Query query = FirebaseFirestore.instance
        .collection("Products")
        .where("Category", whereIn: categories);
    if (limit != null) query = query.limit(limit);
    return query.snapshots();
  }

  // ---------- User lookup (used after login) ----------
  Future<Map<String, dynamic>?> getUserByEmail(String email) async {
    final q = await FirebaseFirestore.instance
        .collection("users")
        .where("Email", isEqualTo: email)
        .limit(1)
        .get();
    return q.docs.isEmpty ? null : q.docs.first.data();
  }

  /// Saves profile edits (Name, Phone, Address, Image...) onto the user's
  /// document, found by email; creates it if the account has none yet.
  Future<void> updateUserByEmail(
    String email,
    Map<String, dynamic> fields,
  ) async {
    final users = FirebaseFirestore.instance.collection("users");
    final q = await users.where("Email", isEqualTo: email).limit(1).get();
    if (q.docs.isNotEmpty) {
      await q.docs.first.reference.set(fields, SetOptions(merge: true));
    } else {
      await users.add({"Email": email, ...fields});
    }
  }

  // ---------- Cart (one doc per user + product, keyed by email like Orders) ----------
  String _cartDocId(
    String email,
    String productName, {
    String? size,
    String? color,
  }) {
    final variant = [
      size,
      color,
    ].whereType<String>().where((value) => value.isNotEmpty).join("_");
    final itemId = variant.isEmpty ? productName : "${productName}_$variant";
    return "${email}_$itemId".replaceAll(RegExp(r"[/\s]+"), "_");
  }

  Future<void> addToCart(String email, Map<String, dynamic> product) async {
    final size = product["Size"]?.toString();
    final color = product["Color"]?.toString();
    final ref = FirebaseFirestore.instance
        .collection("Cart")
        .doc(
          _cartDocId(
            email,
            (product["Name"] ?? "").toString(),
            size: size,
            color: color,
          ),
        );
    final existing = await ref.get();
    if (existing.exists) {
      await ref.update({"Quantity": FieldValue.increment(1)});
    } else {
      await ref.set({
        "Email": email,
        "Name": product["Name"] ?? "",
        "Image": product["Image"] ?? "",
        "Price": (product["Price"] ?? "").toString(),
        "Detail": product["Detail"] ?? "",
        "Category": product["Category"] ?? "",
        if (product["Colors"] is List) "Colors": product["Colors"],
        if (product["Sizes"] is List) "Sizes": product["Sizes"],
        if (product["Images"] is List) "Images": product["Images"],
        if (size != null && size.isNotEmpty) "Size": size,
        if (color != null && color.isNotEmpty) "Color": color,
        "Quantity": 1,
        "AddedAt": FieldValue.serverTimestamp(),
      });
    }
  }

  Stream<QuerySnapshot> getCart(String email) {
    return FirebaseFirestore.instance
        .collection("Cart")
        .where("Email", isEqualTo: email)
        .snapshots();
  }

  Future<void> updateCartQuantity(String docId, int quantity) async {
    final ref = FirebaseFirestore.instance.collection("Cart").doc(docId);
    if (quantity <= 0) {
      await ref.delete();
    } else {
      await ref.update({"Quantity": quantity});
    }
  }

  Future<void> removeFromCart(String docId) async {
    await FirebaseFirestore.instance.collection("Cart").doc(docId).delete();
  }
}
