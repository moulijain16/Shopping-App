import "dart:async";

import "package:cloud_firestore/cloud_firestore.dart";
import "package:flutter/material.dart";
import "package:shoppingapp/services/database.dart";
import "package:shoppingapp/widget/category_data.dart";

/// Auto-scrolling offer banner. Loads live from the Firestore "Offers"
/// collection and falls back to demo clothing banners when it is empty.
class OfferBanner extends StatefulWidget {
  const OfferBanner({super.key});

  @override
  State<OfferBanner> createState() => _OfferBannerState();
}

class _OfferBannerState extends State<OfferBanner> {
  final PageController _controller = PageController();
  final Stream<QuerySnapshot> _offersStream =
      DatabaseMethods().getOffersStream();
  Timer? _timer;
  int _current = 0;
  int _count = 0;

  static const List<Map<String, dynamic>> demoOffers = [
    {
      "Title": "Festive Edit",
      "Subtitle": "Flat 40% off on sarees, lehengas & anarkalis",
      "Color": 0xFFfd6f3e,
      "Icon": Icons.auto_awesome_rounded,
    },
    {
      "Title": "New Season Dresses",
      "Subtitle": "Fresh florals, maxis & midis just dropped",
      "Color": 0xFF8E4A6B,
      "Icon": Icons.woman_rounded,
    },
    {
      "Title": "Kurti Carnival",
      "Subtitle": "Buy 2, get 1 free on all kurtis & co-ords",
      "Color": 0xFFC2185B,
      "Icon": Icons.local_florist_rounded,
    },
  ];

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (_count < 2 || !_controller.hasClients) return;
      final next = (_current + 1) % _count;
      _controller.animateToPage(next,
          duration: const Duration(milliseconds: 500), curve: Curves.easeInOut);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: _offersStream,
      builder: (context, snapshot) {
        List<Map<String, dynamic>> offers = demoOffers;
        if (snapshot.hasData && snapshot.data!.docs.isNotEmpty) {
          offers = snapshot.data!.docs
              .map((d) => d.data() as Map<String, dynamic>)
              .toList();
        }
        _count = offers.length;
        if (_current >= _count) _current = 0;

        return Column(
          children: [
            SizedBox(
              height: 150,
              child: PageView.builder(
                controller: _controller,
                itemCount: offers.length,
                onPageChanged: (i) => setState(() => _current = i),
                itemBuilder: (context, index) => _OfferCard(offer: offers[index]),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(offers.length, (i) {
                final active = i == _current;
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  height: 8,
                  width: active ? 22 : 8,
                  decoration: BoxDecoration(
                    color: active ? AppColors.accent : Colors.black26,
                    borderRadius: BorderRadius.circular(4),
                  ),
                );
              }),
            ),
          ],
        );
      },
    );
  }
}

class _OfferCard extends StatelessWidget {
  final Map<String, dynamic> offer;
  const _OfferCard({required this.offer});

  @override
  Widget build(BuildContext context) {
    final color = Color(
        (offer["Color"] is int) ? offer["Color"] as int : 0xFFfd6f3e);
    final image = (offer["Image"] ?? "").toString();
    final icon = offer["Icon"] is IconData
        ? offer["Icon"] as IconData
        : Icons.local_offer_rounded;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 2),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: LinearGradient(
          colors: [color, Color.lerp(color, Colors.black, 0.25)!],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Row(
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    (offer["Title"] ?? "").toString(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    (offer["Subtitle"] ?? "").toString(),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white70, fontSize: 14),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text("Shop now",
                        style: TextStyle(
                            color: color,
                            fontSize: 13,
                            fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(
            width: 120,
            height: double.infinity,
            child: image.isNotEmpty
                ? Image.network(image,
                    fit: BoxFit.cover,
                    errorBuilder: (c, e, s) =>
                        Icon(icon, size: 70, color: Colors.white54))
                : Icon(icon, size: 80, color: Colors.white54),
          ),
        ],
      ),
    );
  }
}
