import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';
import 'package:shoppingapp/pages/cart.dart';
import 'package:shoppingapp/pages/order_receipt.dart';
import 'package:shoppingapp/pages/profile.dart';
import 'package:shoppingapp/services/database.dart';
import 'package:shoppingapp/services/payment_service.dart';
import 'package:shoppingapp/services/razorpay_web_service.dart';
import 'package:shoppingapp/services/shared_pref.dart';

class ProductDetail extends StatefulWidget {
  final String name;
  final String image;
  final String price;
  final String detail;
  final Map<String, dynamic>? product;
  final String? initialColor;
  final String? initialSize;

  const ProductDetail({
    super.key,
    required this.detail,
    required this.price,
    required this.name,
    required this.image,
    this.product,
    this.initialColor,
    this.initialSize,
  });

  @override
  State<ProductDetail> createState() => _ProductDetailState();
}

class _ProductDetailState extends State<ProductDetail> {
  static const Color _accent = Color(0xFFfd6f3e);

  String? name, mail, image, userId;
  String? selectedSize, selectedColor;
  String? deliveryAddress;
  int galleryColorIndex = 0;
  int galleryImageIndex = 0;
  final Set<String> _failedImageUrls = {};
  PaymentService? paymentService;

  String get backendUrl => 'https://shopping-app-jdbx.onrender.com';

  Map<String, dynamic> get _product =>
      widget.product ??
      <String, dynamic>{
        'Name': widget.name,
        'Image': widget.image,
        'Price': widget.price,
        'Detail': widget.detail,
      };

  String get _category => (_product['Category'] ?? '').toString();

  List<String> get _allImages {
    final value = _product['Images'];
    if (value is List) {
      final images = value
          .map((image) => image.toString())
          .where((image) => image.isNotEmpty)
          .toList();
      if (images.isNotEmpty) return images;
    }
    return widget.image.isEmpty ? <String>[] : <String>[widget.image];
  }

  List<Map<String, dynamic>> get _colors {
    final value = _product['Colors'];
    final colors = <Map<String, dynamic>>[];
    final indicesByName = <String, int>{};
    if (value is List) {
      for (final entry in value.whereType<Map>()) {
        final color = Map<String, dynamic>.from(entry);
        final name = (color['name'] ?? '').toString().trim();
        if (name.isEmpty) continue;

        final nameKey = name.toLowerCase();
        final images = color['images'] is List
            ? (color['images'] as List)
                  .map((image) => image.toString())
                  .where((image) => image.isNotEmpty)
                  .toSet()
                  .toList()
            : <String>[];
        final existingIndex = indicesByName[nameKey];
        if (existingIndex == null) {
          color['name'] = name;
          color['images'] = images;
          colors.add(color);
          indicesByName[nameKey] = colors.length - 1;
        } else {
          final existingImages = (colors[existingIndex]['images'] as List)
              .cast<String>();
          for (final image in images) {
            if (!existingImages.contains(image)) existingImages.add(image);
          }
        }
      }
    }

    final mainImage = (widget.product?['Image'] ?? widget.image).toString();
    if (mainImage.isNotEmpty &&
        !colors.any((color) => (color['images'] as List).contains(mainImage))) {
      const fallbackName = 'Other';
      final fallbackIndex = indicesByName[fallbackName.toLowerCase()];
      if (fallbackIndex == null) {
        colors.insert(0, {
          'name': fallbackName,
          'hex': '#808080',
          'images': [mainImage],
        });
        for (final entry in indicesByName.entries) {
          indicesByName[entry.key] = entry.value + 1;
        }
        indicesByName[fallbackName.toLowerCase()] = 0;
      } else {
        final fallbackImages = (colors[fallbackIndex]['images'] as List)
            .cast<String>();
        fallbackImages.insert(0, mainImage);
      }
    }

    if (colors.isEmpty && mainImage.isNotEmpty) {
      return [
        {
          'name': 'Other',
          'hex': '#808080',
          'images': [mainImage],
        },
      ];
    }
    return colors;
  }

  List<String> get _sizes {
    final value = _product['Sizes'];
    if (value is List) {
      final sizes = value
          .map((size) => size.toString())
          .where((size) => size.isNotEmpty)
          .toList();
      if (sizes.isNotEmpty) return sizes;
    }
    if (['Jeans', 'Trousers', 'Shorts'].contains(_category)) {
      return ['28', '30', '32', '34', '36'];
    }
    if (_category == 'Sarees') return ['Free Size'];
    return ['S', 'M', 'L', 'XL', 'XXL'];
  }

  List<String> _imagesForColor(int index) {
    if (_colors.isEmpty) return _allImages;
    final value = _colors[index]['images'];
    if (value is List) {
      final images = value
          .map((image) => image.toString())
          .where((image) => image.isNotEmpty)
          .toList();
      if (images.isNotEmpty) return images;
    }
    return widget.image.isEmpty ? _allImages : [widget.image];
  }

  String get _currentImage {
    final images = _imagesForColor(galleryColorIndex);
    if (images.isEmpty) return '';
    final image = images[galleryImageIndex.clamp(0, images.length - 1).toInt()];
    if (!_failedImageUrls.contains(image)) return image;
    if (widget.image.isNotEmpty && !_failedImageUrls.contains(widget.image)) {
      return widget.image;
    }
    return '';
  }

  void _markImageFailed(String imageUrl) {
    if (!mounted || imageUrl.isEmpty || _failedImageUrls.contains(imageUrl)) {
      return;
    }
    setState(() => _failedImageUrls.add(imageUrl));
  }

  Color _colorFromHex(dynamic value, {String? colorName}) {
    final hex = value?.toString().replaceFirst('#', '').trim() ?? '';
    final parsed = hex.length == 6 || hex.length == 8
        ? int.tryParse(hex, radix: 16)
        : null;
    if (parsed != null) {
      return hex.length == 6 ? Color(0xFF000000 | parsed) : Color(parsed);
    }
    const namedColors = <String, Color>{
      'black': Colors.black,
      'white': Colors.white,
      'red': Colors.red,
      'pink': Colors.pink,
      'rose': Color(0xFFE91E63),
      'blue': Colors.blue,
      'navy': Color(0xFF001F3F),
      'sky': Colors.lightBlue,
      'green': Colors.green,
      'olive': Color(0xFF556B2F),
      'mint': Color(0xFF98FF98),
      'yellow': Colors.yellow,
      'mustard': Color(0xFFFFDB58),
      'orange': Colors.orange,
      'peach': Color(0xFFFFDAB9),
      'purple': Colors.purple,
      'lavender': Color(0xFFE6E6FA),
      'brown': Colors.brown,
      'beige': Color(0xFFF5F5DC),
      'cream': Color(0xFFFFFDD0),
      'maroon': Color(0xFF800000),
      'gold': Color(0xFFFFD700),
      'silver': Color(0xFFC0C0C0),
      'grey': Colors.grey,
      'gray': Colors.grey,
    };
    final key = (colorName ?? '').trim().toLowerCase();
    for (final entry in namedColors.entries) {
      if (key.contains(entry.key)) return entry.value;
    }
    return Colors.grey;
  }

  Future<void> getthesharedpref() async {
    name = await SharedPreferenceHelper().getUserName();
    mail = await SharedPreferenceHelper().getUserEmail();
    image = await SharedPreferenceHelper().getUserImage();
    userId = await SharedPreferenceHelper().getUserId();
    if (mounted) setState(() {});
  }

  Future<void> ontheload() async {
    await getthesharedpref();
  }

  @override
  void initState() {
    super.initState();
    selectedSize = widget.initialSize;
    final initialColor = widget.initialColor?.toLowerCase();
    if (initialColor != null) {
      final index = _colors.indexWhere(
        (color) =>
            (color['name'] ?? '').toString().toLowerCase() == initialColor,
      );
      if (index >= 0) {
        galleryColorIndex = index;
        selectedColor = (_colors[index]['name'] ?? '').toString();
      }
    }
    if (selectedColor == null && _colors.isNotEmpty) {
      selectedColor = (_colors[0]['name'] ?? '').toString();
    }
    ontheload();
    if (!kIsWeb) {
      paymentService = PaymentService();
      paymentService!.initialize(
        onSuccess: (PaymentSuccessResponse response) {
          if (response.orderId == null ||
              response.paymentId == null ||
              response.signature == null) {
            return;
          }
          verifyAndSaveOrder(
            orderId: response.orderId!,
            paymentId: response.paymentId!,
            signature: response.signature!,
          );
        },
        onFailure: (PaymentFailureResponse response) {
          if (!mounted) return;
          ScaffoldMessenger.of(context)
              .showSnackBar(const SnackBar(content: Text('Payment Failed!')));
        },
      );
    }
  }

  Future<void> saveOrderDetails({
    required String orderId,
    required String paymentId,
  }) async {
    final orderInfoMap = <String, dynamic>{
      "Product": widget.name,
      "Price": widget.price,
      "Name": name,
      "Email": mail,
      "Image": image,
      "ProductImage": _currentImage.isEmpty ? widget.image : _currentImage,
      "UserId": userId,
      "PaymentStatus": "Paid",
      "RazorpayOrderId": orderId,
      "RazorpayPaymentId": paymentId,
      "OrderDate": FieldValue.serverTimestamp(),
      "Status": "On the way",
      "Size": selectedSize,
      "Color": selectedColor,
      "Address": deliveryAddress ?? '',
      "EstimatedDelivery": "5 to 7 days",
      "ReturnPolicy": "7-day easy return",
    };
    await DatabaseMethods().orderDetails(orderInfoMap);
  }

  Future<void> verifyAndSaveOrder({
    required String orderId,
    required String paymentId,
    required String signature,
  }) async {
    try {
      final result = await http.post(
        Uri.parse('$backendUrl/verify-payment'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'razorpay_order_id': orderId,
          'razorpay_payment_id': paymentId,
          'razorpay_signature': signature,
        }),
      );
      debugPrint('verify-payment: ${result.statusCode} ${result.body}');
      final data = jsonDecode(result.body);
      if (result.statusCode != 200 || data['success'] != true) {
        throw Exception('Payment verification failed');
      }

      try {
        await saveOrderDetails(orderId: orderId, paymentId: paymentId);
        debugPrint('Order saved to Firestore');
      } catch (e) {
        debugPrint('Firestore save error: $e');
        throw Exception('Firestore save failed: $e');
      }

      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => OrderReceiptPage(
            productName: widget.name,
            productDetail: widget.detail,
            productImage: _currentImage.isEmpty ? widget.image : _currentImage,
            price: widget.price,
            size: selectedSize ?? '-',
            color: selectedColor ?? '-',
            deliveryAddress: deliveryAddress ?? 'Not specified',
            estimatedDelivery: '5 to 7 days',
            returnPolicy: '7-day easy return',
          ),
        ),
      );
    } catch (e) {
      debugPrint('Order error: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Order error: $e')));
    }
  }

  Future<void> _confirmAddressAndPay() async {
    final result = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => const Profile(selectForCheckout: true)),
    );
    if (!mounted) return;
    if (result != null && result.trim().isNotEmpty) {
      deliveryAddress = result.trim();
      await startPayment();
    }
  }

  Future<void> startPayment() async {
    try {
      final parsedPrice = double.tryParse(
        widget.price
            .replaceAll(',', '')
            .replaceAll('₹', '')
            .replaceAll('\$', '')
            .trim(),
      );
      if (parsedPrice == null || parsedPrice <= 0) {
        throw Exception('Invalid product price');
      }
      final amountInPaise = (parsedPrice * 100).round();

      if (kIsWeb) {
        await RazorpayWebService().openPayment(
          name: widget.name,
          price: widget.price,
          onSuccess: (orderId, paymentId, signature) => verifyAndSaveOrder(
            orderId: orderId,
            paymentId: paymentId,
            signature: signature,
          ),
          onFailure: (msg) {
            if (!mounted) return;
            ScaffoldMessenger.of(context)
                .showSnackBar(const SnackBar(content: Text('Payment Failed!')));
          },
        );
        return;
      }

      final result = await http.post(
        Uri.parse('$backendUrl/create-order'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'amount': amountInPaise}),
      );
      if (result.statusCode != 200) {
        throw Exception('Unable to create Razorpay order');
      }
      final order = jsonDecode(result.body);
      paymentService!.openCheckout(
        keyId: 'rzp_test_TzK5qVHUAmmNM8',
        amountInPaise: amountInPaise,
        name: 'Shopping App',
        description: widget.name,
        orderId: order['id'],
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Unable to start payment: $e')));
    }
  }

  bool _requireSelections() {
    if (_currentImage.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'This product image is unavailable. Please contact the store.',
          ),
        ),
      );
      return false;
    }
    if (selectedSize != null && selectedColor != null) return true;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          selectedColor == null
              ? 'Please select a color'
              : 'Please select a size',
        ),
      ),
    );
    return false;
  }

  void _addSelectedProductToCart() {
    if (!_requireSelections()) return;
    addProductToCart(context, {
      ..._product,
      'Name': widget.name,
      'Image': _currentImage.isEmpty ? widget.image : _currentImage,
      'Price': widget.price,
      'Detail': widget.detail,
      'Size': selectedSize,
      'Color': selectedColor,
    });
  }

  @override
  void dispose() {
    paymentService?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F4F4),
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('Product Details'),
        actions: const [CartButton()],
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= 850;
            return SingleChildScrollView(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1280),
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      wide ? 24 : 14,
                      14,
                      wide ? 24 : 14,
                      24,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (wide)
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SizedBox(
                                width: constraints.maxWidth * 0.46,
                                child: _gallery(),
                              ),
                              const SizedBox(width: 28),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _productInfo(),
                                    const SizedBox(height: 18),
                                    _productDetails(),
                                  ],
                                ),
                              ),
                            ],
                          )
                        else ...[
                          _gallery(),
                          const SizedBox(height: 18),
                          _productInfo(),
                          const SizedBox(height: 18),
                          _productDetails(),
                        ],
                        const SizedBox(height: 26),
                        _reviewsSection(),
                        const SizedBox(height: 26),
                        _similarProducts(),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
          decoration: BoxDecoration(
            color: Colors.white,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.12),
                blurRadius: 10,
                offset: const Offset(0, -3),
              ),
            ],
          ),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _addSelectedProductToCart,
                  icon: const Icon(Icons.add_shopping_cart_rounded),
                  label: const Text('Add to Cart'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _accent,
                    side: const BorderSide(color: _accent),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () {
                    if (_requireSelections()) _confirmAddressAndPay();
                  },
                  icon: const Icon(Icons.bolt),
                  label: const Text('Buy Now'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _accent,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _gallery() {
    final images = _imagesForColor(galleryColorIndex);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: AspectRatio(
            aspectRatio: 0.82,
            child: Container(
              color: Colors.white,
              width: double.infinity,
              child: _currentImage.isEmpty
                  ? const Icon(
                      Icons.image_not_supported_outlined,
                      size: 60,
                      color: Colors.black38,
                    )
                  : Image.network(
                      _currentImage,
                      key: ValueKey(_currentImage),
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) {
                        _markImageFailed(_currentImage);
                        return const Icon(
                          Icons.image_not_supported_outlined,
                          size: 60,
                          color: Colors.black38,
                        );
                      },
                    ),
            ),
          ),
        ),
        if (images.length > 1) ...[
          const SizedBox(height: 10),
          SizedBox(
            height: 74,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: images.length,
              separatorBuilder: (context, index) => const SizedBox(width: 8),
              itemBuilder: (context, index) => GestureDetector(
                onTap: () => setState(() => galleryImageIndex = index),
                child: Container(
                  width: 66,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: galleryImageIndex == index
                          ? _accent
                          : Colors.black12,
                      width: galleryImageIndex == index ? 2 : 1,
                    ),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Image.network(
                    images[index],
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => const Icon(
                      Icons.image_not_supported_outlined,
                      color: Colors.black38,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _productInfo() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_category.isNotEmpty)
            Text(
              _category.toUpperCase(),
              style: const TextStyle(
                color: _accent,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.8,
              ),
            ),
          const SizedBox(height: 8),
          Text(
            widget.name,
            style: const TextStyle(fontSize: 23, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Text(
            '₹${widget.price}',
            style: const TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.bold,
              color: _accent,
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'Color',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 12,
            runSpacing: 10,
            children: List.generate(_colors.length, (index) {
              final color = _colors[index];
              final colorName = (color['name'] ?? '').toString();
              final swatch = _colorFromHex(color['hex'], colorName: colorName);
              final isSelected = selectedColor == colorName;
              return Tooltip(
                message: (color['name'] ?? 'Color').toString(),
                child: GestureDetector(
                  onTap: () => setState(() {
                    selectedColor = (color['name'] ?? 'Default').toString();
                    galleryColorIndex = index;
                    galleryImageIndex = 0;
                  }),
                  child: Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: isSelected ? _accent : Colors.black12,
                        width: isSelected ? 3 : 1,
                      ),
                    ),
                    padding: const EdgeInsets.all(3),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: swatch,
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),
          if (selectedColor != null) ...[
            const SizedBox(height: 5),
            Text(selectedColor!, style: const TextStyle(color: Colors.black54)),
          ],
          const SizedBox(height: 20),
          const Text(
            'Select Size',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 9,
            runSpacing: 9,
            children: _sizes.map((size) {
              final selected = selectedSize == size;
              return ChoiceChip(
                label: Text(size),
                selected: selected,
                onSelected: (value) =>
                    setState(() => selectedSize = value ? size : null),
                selectedColor: _accent.withValues(alpha: 0.15),
                labelStyle: TextStyle(
                  color: selected ? _accent : Colors.black87,
                  fontWeight: selected ? FontWeight.bold : FontWeight.normal,
                ),
                side: BorderSide(color: selected ? _accent : Colors.black26),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _productDetails() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Product Details',
            style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          Text(
            widget.detail.isEmpty
                ? 'A thoughtfully selected style for your wardrobe.'
                : widget.detail,
            style: const TextStyle(
              fontSize: 15,
              height: 1.5,
              color: Colors.black87,
            ),
          ),
        ],
      ),
    );
  }

  Widget _reviewsSection() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('Reviews')
          .where('productName', isEqualTo: widget.name)
          .snapshots(),
      builder: (context, snapshot) {
        final docs = snapshot.data?.docs ?? [];
        final reviews = docs
            .map((d) => {'id': d.id, ...d.data() as Map<String, dynamic>})
            .toList()
          ..sort((a, b) {
            final ta = a['createdAt'] as Timestamp?;
            final tb = b['createdAt'] as Timestamp?;
            if (ta == null || tb == null) return 0;
            return tb.compareTo(ta);
          });

        double avgRating = 0;
        if (reviews.isNotEmpty) {
          final total = reviews.fold<double>(
            0,
            (sum, r) => sum + ((r['rating'] ?? 0) as num).toDouble(),
          );
          avgRating = total / reviews.length;
        }

        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Ratings & Reviews',
                    style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
                  ),
                  if (mail != null && mail!.isNotEmpty)
                    TextButton.icon(
                      onPressed: _showWriteReviewSheet,
                      icon: const Icon(Icons.rate_review_outlined, size: 18),
                      label: const Text('Write Review'),
                      style: TextButton.styleFrom(foregroundColor: _accent),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Text(
                    reviews.isEmpty ? '0.0' : avgRating.toStringAsFixed(1),
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: List.generate(5, (i) {
                          final filled = avgRating >= i + 1;
                          final half = !filled && avgRating >= i + 0.5;
                          return Icon(
                            filled
                                ? Icons.star_rounded
                                : (half
                                      ? Icons.star_half_rounded
                                      : Icons.star_border_rounded),
                            color: Colors.amber,
                            size: 20,
                          );
                        }),
                      ),
                      Text(
                        '${reviews.length} ${reviews.length == 1 ? 'review' : 'reviews'}',
                        style: const TextStyle(
                          color: Colors.black54,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              if (reviews.isEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  mail != null && mail!.isNotEmpty
                      ? 'No reviews yet. Be the first to review!'
                      : 'No reviews yet. Log in to write a review.',
                  style: const TextStyle(color: Colors.black54),
                ),
              ] else ...[
                const Divider(height: 24),
                ...reviews.map((review) {
                  final docId = (review['id'] ?? '').toString();
                  final rating = ((review['rating'] ?? 0) as num).toInt();
                  final userName = (review['userName'] ?? 'Customer')
                      .toString();
                  final reviewEmail = (review['userEmail'] ?? '').toString();
                  final isOwner =
                      mail != null &&
                      mail!.isNotEmpty &&
                      reviewEmail == mail;
                  final comment = (review['comment'] ?? '').toString();
                  final photos = (review['photos'] is List)
                      ? (review['photos'] as List)
                            .map((e) => e.toString())
                            .where((e) => e.isNotEmpty)
                            .toList()
                      : <String>[];
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              userName,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 15,
                              ),
                            ),
                            Row(
                              children: [
                                ...List.generate(
                                  5,
                                  (i) => Icon(
                                    i < rating
                                        ? Icons.star_rounded
                                        : Icons.star_border_rounded,
                                    color: Colors.amber,
                                    size: 16,
                                  ),
                                ),
                                if (isOwner && docId.isNotEmpty)
                                  IconButton(
                                    tooltip: 'Edit your review',
                                    padding: EdgeInsets.zero,
                                    constraints: const BoxConstraints(),
                                    icon: const Icon(
                                      Icons.edit_outlined,
                                      size: 18,
                                      color: _accent,
                                    ),
                                    onPressed: () => _showWriteReviewSheet(
                                      existingDocId: docId,
                                      initialRating: rating,
                                      initialComment: comment,
                                      initialPhotos: photos,
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                        if (comment.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Text(
                            comment,
                            style: const TextStyle(
                              color: Colors.black87,
                              height: 1.4,
                            ),
                          ),
                        ],
                        if (photos.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          SizedBox(
                            height: 76,
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              itemCount: photos.length,
                              separatorBuilder: (c, i) =>
                                  const SizedBox(width: 8),
                              itemBuilder: (c, i) => ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: Image.network(
                                  photos[i],
                                  width: 76,
                                  height: 76,
                                  fit: BoxFit.cover,
                                  errorBuilder: (c, e, s) => const SizedBox(
                                    width: 76,
                                    height: 76,
                                    child: Icon(Icons.broken_image_outlined),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  );
                }),
              ],
            ],
          ),
        );
      },
    );
  }

  Future<void> _showWriteReviewSheet({
    String? existingDocId,
    int initialRating = 5,
    String initialComment = '',
    List<String> initialPhotos = const [],
  }) async {
    int selectedStars = initialRating;
    final commentController = TextEditingController(text: initialComment);
    final existingUrls = List<String>.from(initialPhotos);
    final pickedBytes = <Uint8List>[];
    bool submitting = false;
    final isEditing = existingDocId != null && existingDocId.isNotEmpty;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                20,
                20,
                MediaQuery.of(context).viewInsets.bottom + 20,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          isEditing ? 'Edit Your Review' : 'Write a Review',
                          style: const TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        if (isEditing)
                          TextButton.icon(
                            onPressed: submitting
                                ? null
                                : () async {
                                    setSheetState(() => submitting = true);
                                    await FirebaseFirestore.instance
                                        .collection('Reviews')
                                        .doc(existingDocId)
                                        .delete();
                                    if (sheetContext.mounted) {
                                      Navigator.pop(sheetContext);
                                    }
                                    if (mounted) {
                                      ScaffoldMessenger.of(this.context)
                                          .showSnackBar(
                                            const SnackBar(
                                              content: Text('Review deleted'),
                                            ),
                                          );
                                    }
                                  },
                            icon: const Icon(
                              Icons.delete_outline,
                              color: Colors.red,
                              size: 18,
                            ),
                            label: const Text(
                              'Delete',
                              style: TextStyle(color: Colors.red),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: List.generate(5, (i) {
                        final star = i + 1;
                        return IconButton(
                          onPressed: () =>
                              setSheetState(() => selectedStars = star),
                          icon: Icon(
                            star <= selectedStars
                                ? Icons.star_rounded
                                : Icons.star_border_rounded,
                            color: Colors.amber,
                            size: 32,
                          ),
                        );
                      }),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: commentController,
                      maxLines: 3,
                      decoration: InputDecoration(
                        hintText: 'Share your thoughts about this product...',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        OutlinedButton.icon(
                          onPressed: submitting
                              ? null
                              : () async {
                                  final picker = ImagePicker();
                                  final files = await picker.pickMultiImage();
                                  if (files.isEmpty) return;
                                  final bytes = await Future.wait(
                                    files.map((f) => f.readAsBytes()),
                                  );
                                  setSheetState(() {
                                    pickedBytes.addAll(bytes);
                                  });
                                },
                          icon: const Icon(Icons.add_a_photo_outlined),
                          label: const Text('Add Photos'),
                        ),
                        const SizedBox(width: 10),
                        if (pickedBytes.isNotEmpty)
                          Text('${pickedBytes.length} selected'),
                      ],
                    ),
                    if (existingUrls.isNotEmpty || pickedBytes.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      SizedBox(
                        height: 76,
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          children: [
                            ...existingUrls.asMap().entries.map((entry) {
                              return Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: Stack(
                                  children: [
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(8),
                                      child: Image.network(
                                        entry.value,
                                        width: 68,
                                        height: 68,
                                        fit: BoxFit.cover,
                                      ),
                                    ),
                                    Positioned(
                                      top: 2,
                                      right: 2,
                                      child: GestureDetector(
                                        onTap: () => setSheetState(
                                          () => existingUrls.removeAt(entry.key),
                                        ),
                                        child: Container(
                                          padding: const EdgeInsets.all(2),
                                          decoration: const BoxDecoration(
                                            color: Colors.black54,
                                            shape: BoxShape.circle,
                                          ),
                                          child: const Icon(
                                            Icons.close,
                                            size: 14,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }),
                            ...pickedBytes.asMap().entries.map((entry) {
                              return Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: Stack(
                                  children: [
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(8),
                                      child: Image.memory(
                                        entry.value,
                                        width: 68,
                                        height: 68,
                                        fit: BoxFit.cover,
                                      ),
                                    ),
                                    Positioned(
                                      top: 2,
                                      right: 2,
                                      child: GestureDetector(
                                        onTap: () => setSheetState(
                                          () => pickedBytes.removeAt(entry.key),
                                        ),
                                        child: Container(
                                          padding: const EdgeInsets.all(2),
                                          decoration: const BoxDecoration(
                                            color: Colors.black54,
                                            shape: BoxShape.circle,
                                          ),
                                          child: const Icon(
                                            Icons.close,
                                            size: 14,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: submitting
                            ? null
                            : () async {
                                setSheetState(() => submitting = true);
                                try {
                                  final uploadedUrls = <String>[];
                                  for (var i = 0; i < pickedBytes.length; i++) {
                                    final ref = FirebaseStorage.instance
                                        .ref()
                                        .child(
                                          'review_images/${DateTime.now().millisecondsSinceEpoch}_$i.jpg',
                                        );
                                    await ref.putData(
                                      pickedBytes[i],
                                      SettableMetadata(
                                        contentType: 'image/jpeg',
                                      ),
                                    );
                                    uploadedUrls.add(
                                      await ref.getDownloadURL(),
                                    );
                                  }
                                  final allPhotos = [
                                    ...existingUrls,
                                    ...uploadedUrls,
                                  ];
                                  if (isEditing) {
                                    await FirebaseFirestore.instance
                                        .collection('Reviews')
                                        .doc(existingDocId)
                                        .update({
                                          'rating': selectedStars,
                                          'comment': commentController.text
                                              .trim(),
                                          'photos': allPhotos,
                                          'updatedAt':
                                              FieldValue.serverTimestamp(),
                                        });
                                  } else {
                                    await FirebaseFirestore.instance
                                        .collection('Reviews')
                                        .add({
                                          'productName': widget.name,
                                          'userName':
                                              (name != null && name!.isNotEmpty)
                                              ? name
                                              : 'Customer',
                                          'userEmail': mail ?? '',
                                          'rating': selectedStars,
                                          'comment': commentController.text
                                              .trim(),
                                          'photos': allPhotos,
                                          'createdAt':
                                              FieldValue.serverTimestamp(),
                                        });
                                  }
                                  if (sheetContext.mounted) {
                                    Navigator.pop(sheetContext);
                                  }
                                  if (mounted) {
                                    ScaffoldMessenger.of(this.context)
                                        .showSnackBar(
                                          const SnackBar(
                                            content: Text(
                                              'Thank you for your review!',
                                            ),
                                          ),
                                        );
                                  }
                                } catch (e) {
                                  setSheetState(() => submitting = false);
                                  if (mounted) {
                                    ScaffoldMessenger.of(this.context)
                                        .showSnackBar(
                                          SnackBar(
                                            content: Text(
                                              'Failed to submit review: $e',
                                            ),
                                          ),
                                        );
                                  }
                                }
                              },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _accent,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        child: submitting
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Text('Submit Review'),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _similarProducts() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Similar Products',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 12),
        StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance
              .collection('Products')
              .limit(30)
              .snapshots(),
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Text('Could not load similar products: ${snapshot.error}');
            }
            if (!snapshot.hasData) {
              return const Center(
                child: CircularProgressIndicator(color: _accent),
              );
            }
            final all = snapshot.data!.docs
                .map((doc) => doc.data() as Map<String, dynamic>)
                .where((p) => (p['Name'] ?? '').toString() != widget.name)
                .toList();
            final sameCategory = all
                .where((p) => (p['Category'] ?? '').toString() == _category)
                .toList();
            final otherCategory = all
                .where((p) => (p['Category'] ?? '').toString() != _category)
                .toList();
            final similar = [...sameCategory, ...otherCategory].take(12).toList();
            if (similar.isEmpty) return const Text('No similar products yet.');
            return SizedBox(
              height: 255,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: similar.length,
                separatorBuilder: (context, index) => const SizedBox(width: 12),
                itemBuilder: (context, index) =>
                    _similarProductCard(similar[index]),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _similarProductCard(Map<String, dynamic> product) {
    final productName = (product['Name'] ?? '').toString();
    final productImage = (product['Image'] ?? '').toString();
    return SizedBox(
      width: 165,
      child: GestureDetector(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => ProductDetail(
              name: productName,
              image: productImage,
              price: (product['Price'] ?? '').toString(),
              detail: (product['Detail'] ?? '').toString(),
              product: product,
            ),
          ),
        ),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: SizedBox(
                  width: double.infinity,
                  child: Image.network(
                    productImage,
                    fit: BoxFit.cover,
                    errorBuilder: (c, e, s) => const Icon(
                      Icons.image_not_supported_outlined,
                      color: Colors.black26,
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(9),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      productName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '₹${product['Price'] ?? ''}',
                      style: const TextStyle(
                        color: _accent,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
