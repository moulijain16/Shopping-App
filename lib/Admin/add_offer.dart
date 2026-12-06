import "dart:convert";
import "dart:typed_data";

import "package:flutter/material.dart";
import "package:http/http.dart" as http;
import "package:image_picker/image_picker.dart";
import "package:random_string/random_string.dart";
import "package:shoppingapp/services/database.dart";
import "package:shoppingapp/widget/support_widget.dart";

/// Admin page: adds a banner to the Firestore "Offers" collection,
/// which the home page offer slider reads live.
class AddOffer extends StatefulWidget {
  const AddOffer({super.key});

  @override
  State<AddOffer> createState() => _AddOfferState();
}

class _AddOfferState extends State<AddOffer> {
  final ImagePicker _picker = ImagePicker();
  final TextEditingController titlecontroller = TextEditingController();
  final TextEditingController subtitlecontroller = TextEditingController();
  Uint8List? selectedImage;
  bool uploading = false;

  final List<int> bannerColors = [
    0xFFfd6f3e, // orange accent
    0xFF8E4A6B, // plum
    0xFF2E8B88, // teal
    0xFFC2185B, // rose
    0xFF3F51B5, // indigo
    0xFF333333, // charcoal
  ];
  int selectedColor = 0xFFfd6f3e;

  Future getImage() async {
    var image = await _picker.pickImage(source: ImageSource.gallery);
    if (image != null) {
      selectedImage = await image.readAsBytes();
      setState(() {});
    }
  }

  // Same Cloudinary upload used by Add Product; image is optional for offers.
  Future<String?> uploadImage() async {
    if (selectedImage == null) return "";
    var request = http.MultipartRequest(
        "POST",
        Uri.parse("https://api.cloudinary.com/v1_1/r6gnz2pv/image/upload"));
    request.fields["upload_preset"] = "shoppingapp_unsigned";
    request.files.add(http.MultipartFile.fromBytes("file", selectedImage!,
        filename: "${randomAlphaNumeric(10)}.jpg"));
    var response = await request.send();
    var responseData = await response.stream.bytesToString();
    if (response.statusCode != 200) {
      debugPrint("Cloudinary Error: $responseData");
      return null;
    }
    return jsonDecode(responseData)["secure_url"];
  }

  Future<void> uploadOffer() async {
    if (titlecontroller.text.trim().isEmpty) {
      showMessage("Please enter an offer title", Colors.redAccent);
      return;
    }
    setState(() => uploading = true);
    final imageUrl = await uploadImage();
    if (imageUrl == null) {
      setState(() => uploading = false);
      showMessage("Image upload failed", Colors.redAccent);
      return;
    }

    await DatabaseMethods().addOffer({
      "Title": titlecontroller.text.trim(),
      "Subtitle": subtitlecontroller.text.trim(),
      "Image": imageUrl,
      "Color": selectedColor,
      "CreatedAt": DateTime.now().millisecondsSinceEpoch,
    });

    if (!mounted) return;
    setState(() {
      uploading = false;
      selectedImage = null;
      titlecontroller.clear();
      subtitlecontroller.clear();
    });
    showMessage("Offer has been added!", Colors.green);
  }

  void showMessage(String text, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        backgroundColor: color,
        content: Text(text, style: TextStyle(fontSize: 18.0))));
  }

  @override
  void dispose() {
    titlecontroller.dispose();
    subtitlecontroller.dispose();
    super.dispose();
  }

  Widget inputBox(TextEditingController controller, String hint) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 20.0),
      decoration: BoxDecoration(
          color: Color(0xFFececf8), borderRadius: BorderRadius.circular(20)),
      child: TextField(
        controller: controller,
        onChanged: (_) => setState(() {}),
        decoration: InputDecoration(border: InputBorder.none, hintText: hint),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final color = Color(selectedColor);
    return Scaffold(
      appBar: AppBar(
        leading: GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Icon(Icons.arrow_back_ios_new_outlined)),
        centerTitle: true,
        title: Text("Add Offer", style: AppWidget.semiboldTextFeildStyle()),
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Live preview of the banner
            Container(
              height: 140,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                gradient: LinearGradient(
                    colors: [color, Color.lerp(color, Colors.black, 0.25)!]),
              ),
              clipBehavior: Clip.antiAlias,
              child: Row(
                children: [
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                              titlecontroller.text.isEmpty
                                  ? "Offer title"
                                  : titlecontroller.text,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 22,
                                  fontWeight: FontWeight.bold)),
                          SizedBox(height: 6),
                          Text(
                              subtitlecontroller.text.isEmpty
                                  ? "Offer subtitle"
                                  : subtitlecontroller.text,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(color: Colors.white70)),
                        ],
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 110,
                    height: double.infinity,
                    child: selectedImage != null
                        ? Image.memory(selectedImage!, fit: BoxFit.cover)
                        : Icon(Icons.local_offer_rounded,
                            size: 60, color: Colors.white54),
                  ),
                ],
              ),
            ),
            SizedBox(height: 25),
            Text("Offer Title", style: AppWidget.lightTextFeildStyle()),
            SizedBox(height: 10),
            inputBox(titlecontroller, "e.g. Festive Edit"),
            SizedBox(height: 20),
            Text("Offer Subtitle", style: AppWidget.lightTextFeildStyle()),
            SizedBox(height: 10),
            inputBox(subtitlecontroller, "e.g. Flat 40% off on sarees & lehengas"),
            SizedBox(height: 20),
            Text("Banner Color", style: AppWidget.lightTextFeildStyle()),
            SizedBox(height: 10),
            Wrap(
              spacing: 12,
              children: bannerColors.map((c) {
                final selected = c == selectedColor;
                return GestureDetector(
                  onTap: () => setState(() => selectedColor = c),
                  child: Container(
                    height: 40,
                    width: 40,
                    decoration: BoxDecoration(
                      color: Color(c),
                      shape: BoxShape.circle,
                      border: Border.all(
                          color: selected ? Colors.black : Colors.transparent,
                          width: 3),
                    ),
                    child: selected
                        ? Icon(Icons.check, color: Colors.white, size: 20)
                        : null,
                  ),
                );
              }).toList(),
            ),
            SizedBox(height: 20),
            Text("Banner Image (optional)",
                style: AppWidget.lightTextFeildStyle()),
            SizedBox(height: 10),
            Row(
              children: [
                OutlinedButton.icon(
                  onPressed: getImage,
                  icon: Icon(Icons.image_outlined),
                  label: Text(
                      selectedImage == null ? "Pick image" : "Change image"),
                ),
                if (selectedImage != null)
                  TextButton(
                    onPressed: () => setState(() => selectedImage = null),
                    child: Text("Remove"),
                  ),
              ],
            ),
            SizedBox(height: 30),
            Center(
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Color(0xFFfd6f3e),
                  foregroundColor: Colors.white,
                  padding: EdgeInsets.symmetric(horizontal: 40, vertical: 14),
                ),
                onPressed: uploading ? null : uploadOffer,
                child: uploading
                    ? SizedBox(
                        height: 22,
                        width: 22,
                        child: CircularProgressIndicator(
                            color: Colors.white, strokeWidth: 2))
                    : Text("Add Offer", style: TextStyle(fontSize: 20.0)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
