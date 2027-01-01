import "package:cloud_firestore/cloud_firestore.dart";
import "package:flutter/foundation.dart";
import "package:flutter/material.dart";
import "package:shoppingapp/pages/all_categories.dart";
import "package:shoppingapp/pages/all_products.dart";
import "package:shoppingapp/pages/wishlist.dart";
import "package:shoppingapp/pages/cart.dart";
import "package:shoppingapp/pages/product_detail.dart";
import "package:shoppingapp/services/database.dart";
import "package:shoppingapp/services/shared_pref.dart";
import "package:shoppingapp/widget/category_data.dart";
import "package:shoppingapp/widget/category_tile.dart";
import "package:shoppingapp/widget/offer_banner.dart";
import "package:shoppingapp/widget/product_card.dart";
import "package:shoppingapp/widget/support_widget.dart";

class Home extends StatefulWidget {
  const Home({super.key});

  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  bool search = false;
  final TextEditingController searchController = TextEditingController();
  // All Products loads in pages of 20 and fetches more near the bottom
  static const int pageSize = 20;
  int productLimit = pageSize;
  bool hasMore = true;
  bool loadingMore = false;
  late Stream<QuerySnapshot> productsStream = _productsQuery();
  final ScrollController scrollController = ScrollController();

  Stream<QuerySnapshot> _productsQuery() => DatabaseMethods()
      .getProductsInCategories(productCategoryNames, limit: productLimit);

  void _maybeLoadMore() {
    if (search || !hasMore || loadingMore || !scrollController.hasClients) {
      return;
    }
    final pos = scrollController.position;
    if (pos.pixels >= pos.maxScrollExtent - 400) {
      setState(() {
        loadingMore = true;
        productLimit += pageSize;
        productsStream = _productsQuery();
      });
    }
  }

  var queryResultSet = [];
  var tempSearchStore = [];

  initiateSearch(String value) {
    debugPrint("Searching: $value");

    if (value.isEmpty) {
      setState(() {
        queryResultSet = [];
        tempSearchStore = [];
        search = false;
      });
      return;
    }

    setState(() {
      search = true;
    });

    final query = value.trim().toLowerCase();

    bool matches(dynamic e) {
      if (e is! Map) return false;
      final n = (e['Name'] ?? '').toString().toLowerCase();
      final c = (e['Category'] ?? '').toString().toLowerCase();
      final d = (e['Detail'] ?? '').toString().toLowerCase();
      return n.contains(query) || c.contains(query) || d.contains(query);
    }

    if (queryResultSet.isEmpty) {
      FirebaseFirestore.instance
          .collection("Products")
          .get()
          .then((QuerySnapshot docs) {
        queryResultSet = docs.docs
            .map((d) => d.data() as Map<String, dynamic>)
            .where(isShopProduct)
            .toList();
        if (!mounted) return;
        setState(() {
          tempSearchStore = queryResultSet.where(matches).toList();
        });
      });
    } else {
      setState(() {
        tempSearchStore = queryResultSet.where(matches).toList();
      });
    }
  }

  // Cross button: empty the box, empty both lists, back to the home page
  void clearSearch() {
    searchController.clear();
    FocusScope.of(context).unfocus();
    setState(() {
      search = false;
      queryResultSet = [];
      tempSearchStore = [];
    });
  }

  String? name, image;

  getthesharedpref() async {
    name = await SharedPreferenceHelper().getUserName();
    image = await SharedPreferenceHelper().getUserImage();
    if (mounted) setState(() {});
  }

  ontheload() async {
    await getthesharedpref();
  }

  @override
  void initState() {
    super.initState();
    scrollController.addListener(_maybeLoadMore);
    ontheload();
  }

  @override
  void dispose() {
    searchController.dispose();
    scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color(0xfff2f2f2),
      body: Container(
        margin: EdgeInsets.only(top: 50.0, left: 20.0, right: 20.0),
        child: SingleChildScrollView(
          controller: scrollController,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Greeting + profile image
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Hey, " + (name ?? "Guest"),
                        style: AppWidget.boldTextFeildStyle(),
                      ),
                      // Text(
                      //   "Good Morning",
                      //   style: AppWidget.lightTextFeildStyle(),
                      // ),
                    ],
                  ),
                  Spacer(),
                  IconButton(
                    tooltip: 'Wishlist',
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const WishlistPage()),
                      );
                    },
                    icon: const Icon(
                      Icons.favorite_border_rounded,
                      color: Colors.black87,
                      size: 28,
                    ),
                  ),
                  SizedBox(width: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: (image != null && image!.isNotEmpty)
                        ? (image!.startsWith("assets/")
                            ? Image.asset(image!,
                                height: 70, width: 70, fit: BoxFit.cover)
                            : Image.network(image!,
                                height: 70, width: 70, fit: BoxFit.cover,
                                errorBuilder: (c, e, s) =>
                                    Icon(Icons.person, size: 60)))
                        : Icon(Icons.person, size: 60),
                  ),
                ],
              ),
              SizedBox(height: 30.0),

              // Search box (icon becomes a cross while searching)
              Container(
                decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10)),
                width: MediaQuery.of(context).size.width,
                child: TextField(
                  controller: searchController,
                  onChanged: (value) {
                    initiateSearch(value.trim());
                  },
                  decoration: InputDecoration(
                    border: InputBorder.none,
                    hintText: "Search dresses, kurtis, sarees...",
                    hintStyle: AppWidget.lightTextFeildStyle(),
                    prefixIcon: search
                        ? GestureDetector(
                            onTap: clearSearch,
                            child: Icon(Icons.close, color: Colors.black),
                          )
                        : Icon(Icons.search, color: Colors.black),
                  ),
                ),
              ),
              SizedBox(height: 20.0),

              // Search results OR normal home content
              search
                  ? (tempSearchStore.isEmpty
                      ? Padding(
                          padding: EdgeInsets.only(top: 30),
                          child: Center(child: Text("No products found")),
                        )
                      : ListView(
                          padding: EdgeInsets.zero,
                          primary: false,
                          shrinkWrap: true,
                          children: tempSearchStore.map<Widget>((element) {
                            return Padding(
                              padding: EdgeInsets.only(bottom: 10),
                              child: buildResultCard(element),
                            );
                          }).toList(),
                        ))
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Auto-scrolling offers (live from Firestore "Offers")
                        OfferBanner(),
                        SizedBox(height: 25.0),

                        sectionHeader("Categories", () {
                          Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (context) => AllCategories()));
                        }),
                        SizedBox(height: 15.0),
                        SizedBox(
                          height: 140,
                          child: ListView.builder(
                            padding: EdgeInsets.only(bottom: 6),
                            // "All" + every one of the 21 categories, scrollable
                            itemCount: shopCategories.length,
                            scrollDirection: Axis.horizontal,
                            itemBuilder: (context, index) {
                              return Padding(
                                padding: EdgeInsets.only(right: 12.0),
                                child: CategoryTile(
                                    category: shopCategories[index],
                                    width: 96,
                                    height: 134),
                              );
                            },
                          ),
                        ),
                        SizedBox(height: 25.0),

                        sectionHeader("All Products", () {
                          Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (context) => AllProducts()));
                        }),
                        SizedBox(height: 15.0),

                        // All Products: live 2-column grid from Firestore
                        StreamBuilder<QuerySnapshot>(
                          stream: productsStream,
                          builder: (context, snapshot) {
                            if (snapshot.hasError) {
                              return Center(
                                  child: Text("Error: ${snapshot.error}"));
                            }
                            if (!snapshot.hasData) {
                              return Padding(
                                padding: EdgeInsets.all(30),
                                child: Center(
                                    child: CircularProgressIndicator(
                                        color: AppColors.accent)),
                              );
                            }

                            final docs = snapshot.data!.docs;
                            // While the bigger page loads, the old results are
                            // still shown; only update paging once fresh data lands
                            if (snapshot.connectionState !=
                                ConnectionState.waiting) {
                              // Fewer results than asked for = nothing left
                              hasMore = docs.length >= productLimit;
                              loadingMore = false;
                              // Short page that can't scroll yet: keep filling
                              WidgetsBinding.instance.addPostFrameCallback(
                                  (_) => _maybeLoadMore());
                            }

                            if (docs.isEmpty) {
                              return Padding(
                                padding: EdgeInsets.all(30),
                                child: Center(child: Text("No products yet")),
                              );
                            }

                            return Column(
                              children: [
                                GridView.builder(
                                  padding: EdgeInsets.zero,
                                  primary: false,
                                  shrinkWrap: true,
                                  physics: NeverScrollableScrollPhysics(),
                                  gridDelegate: productGridDelegate,
                                  itemCount: docs.length,
                                  itemBuilder: (context, index) {
                                    return ProductCard(
                                        product: docs[index].data()
                                            as Map<String, dynamic>);
                                  },
                                ),
                                Padding(
                                  padding: EdgeInsets.symmetric(vertical: 20),
                                  child: hasMore
                                      ? SizedBox(
                                          height: 26,
                                          width: 26,
                                          child: CircularProgressIndicator(
                                              strokeWidth: 2.5,
                                              color: AppColors.accent))
                                      : Text("You've seen all products",
                                          style: TextStyle(
                                              color: Colors.black45)),
                                ),
                              ],
                            );
                          },
                        ),
                        SizedBox(height: 30.0),
                      ],
                    ),
            ],
          ),
        ),
      ),
    );
  }

  Widget sectionHeader(String title, VoidCallback onSeeAll) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(title, style: AppWidget.semiboldTextFeildStyle()),
        GestureDetector(
          onTap: onSeeAll,
          child: Text("see all",
              style: TextStyle(
                  color: AppColors.accent,
                  fontSize: 18.0,
                  fontWeight: FontWeight.bold)),
        ),
      ],
    );
  }

  Widget buildResultCard(data) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => ProductDetail(
              detail: (data['Detail'] ?? "").toString(),
              price: (data['Price'] ?? "").toString(),
              name: (data["Name"] ?? "").toString(),
              image: (data['Image'] ?? "").toString(),
              product: Map<String, dynamic>.from(data),
            ),
          ),
        );
      },
      child: Container(
        padding: EdgeInsets.only(left: 20.0),
        width: MediaQuery.of(context).size.width,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          color: Colors.white,
        ),
        height: 100,
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.network((data["Image"] ?? "").toString(),
                  height: 50,
                  width: 50,
                  fit: BoxFit.cover,
                  errorBuilder: (c, e, s) => Icon(Icons.image_not_supported)),
            ),
            SizedBox(width: 20.0),
            Expanded(
              child: Text((data["Name"] ?? "").toString(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppWidget.semiboldTextFeildStyle()),
            ),
          ],
        ),
      ),
    );
  }
}
