import "dart:convert";
import "dart:typed_data";

import "package:flutter/material.dart";
import "package:http/http.dart" as http;
import "package:image_picker/image_picker.dart";
import "package:image/image.dart" as img;
import "package:random_string/random_string.dart";
import "package:shoppingapp/services/database.dart";
import "package:shoppingapp/widget/category_data.dart";
import "package:shoppingapp/widget/support_widget.dart";

class AddProduct extends StatefulWidget {
  const AddProduct({super.key});

  @override
  State<AddProduct> createState() => _AddProductState();
}

class _AddProductState extends State<AddProduct> {
  static const List<String> _availableSizes = [
    "S",
    "M",
    "L",
    "XL",
    "XXL",
    "Free Size",
    "28",
    "30",
    "32",
    "34",
    "36",
  ];

  static const List<_ColorChoice> _colorPalette = [
    _ColorChoice("Black", Color(0xFF111111)),
    _ColorChoice("White", Color(0xFFFFFFFF)),
    _ColorChoice("Red", Color(0xFFC0392B)),
    _ColorChoice("Maroon", Color(0xFF800000)),
    _ColorChoice("Pink", Color(0xFFE8A6B7)),
    _ColorChoice("Blue", Color(0xFF1F3A93)),
    _ColorChoice("Light Blue", Color(0xFF87CEEB)),
    _ColorChoice("Green", Color(0xFF0B6623)),
    _ColorChoice("Olive", Color(0xFF808000)),
    _ColorChoice("Beige", Color(0xFFE1C699)),
    _ColorChoice("Grey", Color(0xFF808080)),
    _ColorChoice("Brown", Color(0xFF8B4513)),
    _ColorChoice("Lavender", Color(0xFFC3B1E1)),
    _ColorChoice("Yellow", Color(0xFFF1C40F)),
    _ColorChoice("Navy", Color(0xFF000080)),
  ];

  final ImagePicker _picker = ImagePicker();
  final TextEditingController namecontroller = TextEditingController();
  final TextEditingController pricecontroller = TextEditingController();
  final TextEditingController detailcontroller = TextEditingController();
  final Set<String> _selectedSizes = {};
  final List<_ProductColorDraft> _selectedColors = [];
  final List<_ColorPhoto> _mainImagePhotos = [];

  Uint8List? selectedImage;
  _ColorChoice? _selectedMainImageColor;
  String? value;
  bool _isUploading = false;

  final List<String> categoryitem = productCategoryNames;

  @override
  void dispose() {
    namecontroller.dispose();
    pricecontroller.dispose();
    detailcontroller.dispose();
    super.dispose();
  }

  Future<void> getImage() async {
    try {
      final files = await _picker.pickMultiImage();
      if (files.isEmpty) return;

      final mainImage = await files.first.readAsBytes();
      final thumbnailPhotos = <_ColorPhoto>[];
      for (final file in files.skip(1)) {
        thumbnailPhotos.add(_ColorPhoto(file.name, await file.readAsBytes()));
      }
      if (!mounted) return;
      setState(() {
        selectedImage = mainImage;
        _mainImagePhotos
          ..clear()
          ..addAll(thumbnailPhotos);
        _selectedMainImageColor = null;
      });
    } catch (error) {
      _showMessage(
        "Could not select the main image and thumbnails: $error",
        isError: true,
      );
    }
  }

  Future<void> _pickColorPhotos(_ProductColorDraft color) async {
    try {
      final files = await _picker.pickMultiImage();
      if (files.isEmpty) return;
      final photos = <_ColorPhoto>[];
      for (final file in files) {
        photos.add(_ColorPhoto(file.name, await file.readAsBytes()));
      }
      if (!mounted) return;
      setState(() => color.photos.addAll(photos));
    } catch (error) {
      _showMessage("Could not select color photos: $error", isError: true);
    }
  }

  void _addColor(_ColorChoice choice) {
    if (_selectedColors.any(
      (color) => color.name.toLowerCase() == choice.name.toLowerCase(),
    )) {
      return;
    }
    setState(() {
      _selectedColors.add(
        _ProductColorDraft(
          name: choice.name,
          hex:
              "#${choice.color.toARGB32().toRadixString(16).substring(2).toUpperCase()}",
          color: choice.color,
        ),
      );
    });
  }

  Future<String> _uploadImage(Uint8List bytes, String originalName) async {
    final request = http.MultipartRequest(
      "POST",
      Uri.parse("https://api.cloudinary.com/v1_1/r6gnz2pv/image/upload"),
    );
    request.fields["upload_preset"] = "shoppingapp_unsigned";
    request.files.add(
      http.MultipartFile.fromBytes(
        "file",
        bytes,
        filename: "${randomAlphaNumeric(12)}_$originalName",
      ),
    );

    final response = await request.send();
    final responseBody = await response.stream.bytesToString();
    final Map<String, dynamic> data;
    try {
      data = jsonDecode(responseBody) as Map<String, dynamic>;
    } catch (error) {
      throw Exception("Cloudinary returned an invalid response: $error");
    }
    if (response.statusCode != 200 || data["secure_url"] == null) {
      throw Exception(
        "Cloudinary upload failed (${response.statusCode}): "
        "${data["error"]?["message"] ?? responseBody}",
      );
    }
    return data["secure_url"].toString();
  }

  Future<void> uploadItem() async {
    final productName = namecontroller.text.trim();
    final price = pricecontroller.text.trim();
    final detail = detailcontroller.text.trim();

    if (productName.isEmpty ||
        price.isEmpty ||
        value == null ||
        selectedImage == null ||
        _selectedMainImageColor == null) {
      _showMessage(
        "Name, price, category, main image, and its color are required.",
        isError: true,
      );
      return;
    }

    setState(() => _isUploading = true);
    try {
      final mainImageUrl = await _uploadImage(
        selectedImage!,
        "main_${randomAlphaNumeric(8)}.jpg",
      );
      final uploadedColors = <Map<String, dynamic>>[];
      final allImageUrls = <String>[mainImageUrl];

      final mainColorName = _selectedMainImageColor!.name;
      final mainColorIndex = _selectedColors.indexWhere(
        (color) => color.name.toLowerCase() == mainColorName.toLowerCase(),
      );
      final mainColorDraft = mainColorIndex >= 0
          ? _selectedColors[mainColorIndex]
          : _ProductColorDraft(
              name: mainColorName,
              hex:
                  "#${_selectedMainImageColor!.color.toARGB32().toRadixString(16).substring(2).toUpperCase()}",
              color: _selectedMainImageColor!.color,
            );
      final orderedColors = [
        mainColorDraft,
        ..._selectedColors.where((color) => color != mainColorDraft),
      ];
      if (orderedColors.isEmpty) {
        throw StateError("The main image must belong to a color.");
      }
      for (final color in orderedColors) {
        final colorImages = <String>[];
        if (color == mainColorDraft) {
          colorImages.add(mainImageUrl);
          for (var index = 0; index < _mainImagePhotos.length; index++) {
            final photo = _mainImagePhotos[index];
            final imageUrl = await _uploadImage(
              photo.bytes,
              "main_color_${index + 1}_${photo.name}",
            );
            colorImages.add(imageUrl);
            allImageUrls.add(imageUrl);
          }
        }
        for (var index = 0; index < color.photos.length; index++) {
          final photo = color.photos[index];
          final imageUrl = await _uploadImage(
            photo.bytes,
            "${color.name.toLowerCase().replaceAll(" ", "_")}_${index + 1}_${photo.name}",
          );
          colorImages.add(imageUrl);
          allImageUrls.add(imageUrl);
        }
        uploadedColors.add({
          "name": color.name,
          "hex": color.hex,
          "images": colorImages,
        });
      }

      final firstLetter = productName.substring(0, 1).toUpperCase();
      final productData = <String, dynamic>{
        "Name": productName,
        "Image": mainImageUrl,
        "Searchkey": firstLetter,
        "UpdatedName": productName.toUpperCase(),
        "Price": price,
        if (detail.isNotEmpty) "Detail": detail,
        if (_selectedSizes.isNotEmpty)
          "Sizes": _availableSizes.where(_selectedSizes.contains).toList(),
        "Colors": uploadedColors,
        "Images": allImageUrls,
      };

      await DatabaseMethods().addProduct(productData, value!);
      await DatabaseMethods().addAllProducts(productData);

      if (!mounted) return;
      setState(() {
        selectedImage = null;
        _mainImagePhotos.clear();
        namecontroller.clear();
        pricecontroller.clear();
        detailcontroller.clear();
        value = null;
        _selectedMainImageColor = null;
        _selectedSizes.clear();
        _selectedColors.clear();
      });
      _showMessage("Product has been uploaded successfully.");
    } catch (error) {
      _showMessage("Could not upload product: $error", isError: true);
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  void _showMessage(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: isError ? Colors.redAccent : Colors.green,
        content: Text(message),
      ),
    );
  }

  void _detectMainImageColor() {
    if (selectedImage == null) {
      _showMessage(
        "Choose the main image before auto-detecting its color.",
        isError: true,
      );
      return;
    }
    try {
      final decoded = img.decodeImage(selectedImage!);
      if (decoded == null) throw Exception("Image could not be decoded");

      final left = (decoded.width * 0.25).round();
      final right = (decoded.width * 0.75).round();
      final top = (decoded.height * 0.20).round();
      final bottom = (decoded.height * 0.80).round();
      final stepX = ((right - left) / 100)
          .ceil()
          .clamp(1, decoded.width)
          .toInt();
      final stepY = ((bottom - top) / 120)
          .ceil()
          .clamp(1, decoded.height)
          .toInt();
      final colorCounts = <String, int>{};
      final neutralCounts = <String, int>{};

      for (var y = top; y < bottom; y += stepY) {
        for (var x = left; x < right; x += stepX) {
          final pixel = decoded.getPixel(x, y);
          final red = pixel.r.toInt();
          final green = pixel.g.toInt();
          final blue = pixel.b.toInt();
          final highest = [red, green, blue].reduce((a, b) => a > b ? a : b);
          final lowest = [red, green, blue].reduce((a, b) => a < b ? a : b);
          final isBackgroundNeutral = highest - lowest < 18 && highest > 175;
          final closest = _nearestPaletteColor(red, green, blue);
          final bucket = isBackgroundNeutral ? neutralCounts : colorCounts;
          bucket.update(
            closest.name,
            (colorCount) => colorCount + 1,
            ifAbsent: () => 1,
          );
        }
      }

      final selectedCounts = colorCounts.isNotEmpty
          ? colorCounts
          : neutralCounts;
      if (selectedCounts.isEmpty) {
        throw Exception("No garment color could be detected");
      }
      final dominantName = selectedCounts.entries
          .reduce((a, b) => a.value >= b.value ? a : b)
          .key;
      final detectedColor = _colorPalette.firstWhere(
        (color) => color.name == dominantName,
      );
      setState(() => _selectedMainImageColor = detectedColor);
    } catch (error) {
      _showMessage(
        "Could not detect the main image color: $error",
        isError: true,
      );
    }
  }

  _ColorChoice _nearestPaletteColor(int red, int green, int blue) {
    var closest = _colorPalette.first;
    var closestDistance = double.infinity;
    for (final choice in _colorPalette) {
      final colorRed = (choice.color.toARGB32() >> 16) & 0xFF;
      final colorGreen = (choice.color.toARGB32() >> 8) & 0xFF;
      final colorBlue = choice.color.toARGB32() & 0xFF;
      final redMean = (red + colorRed) / 2;
      final deltaRed = red - colorRed;
      final deltaGreen = green - colorGreen;
      final deltaBlue = blue - colorBlue;
      final distance =
          (2 + redMean / 256) * deltaRed * deltaRed +
          4 * deltaGreen * deltaGreen +
          (2 + (255 - redMean) / 256) * deltaBlue * deltaBlue;
      if (distance < closestDistance) {
        closestDistance = distance;
        closest = choice;
      }
    }
    return closest;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.arrow_back_ios_new_outlined),
        ),
        title: Text("Add Product", style: AppWidget.semiboldTextFeildStyle()),
        centerTitle: true,
      ),
      body: AbsorbPointer(
        absorbing: _isUploading,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "Main Image & Thumbnails (required)",
                style: AppWidget.lightTextFeildStyle(),
              ),
              const SizedBox(height: 4),
              const Text(
                "Select multiple photos: the first is the main image, "
                "and the rest become thumbnails for its selected color.",
                style: TextStyle(color: Colors.black54, fontSize: 12),
              ),
              const SizedBox(height: 14),
              Center(
                child: GestureDetector(
                  onTap: getImage,
                  child: Container(
                    height: 160,
                    width: 160,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      border: Border.all(color: Colors.black54, width: 1.5),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: selectedImage == null
                        ? const Icon(Icons.camera_alt_outlined, size: 42)
                        : Image.memory(selectedImage!, fit: BoxFit.cover),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: getImage,
                icon: const Icon(Icons.add_photo_alternate_outlined),
                label: Text(
                  selectedImage == null
                      ? "Select main image and thumbnails"
                      : "Replace main image and thumbnails",
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      "Main image color (required)",
                      style: AppWidget.lightTextFeildStyle(),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: selectedImage == null
                        ? null
                        : _detectMainImageColor,
                    icon: const Icon(Icons.auto_awesome),
                    label: const Text("Auto-detect"),
                  ),
                ],
              ),
              _paletteChips(
                isSelected: (choice) =>
                    _selectedMainImageColor?.name == choice.name,
                onSelected: (choice) =>
                    setState(() => _selectedMainImageColor = choice),
              ),
              if (selectedImage != null) ...[
                const SizedBox(height: 8),
                if (_mainImagePhotos.isNotEmpty) ...[
                  Text(
                    "Thumbnails (${_mainImagePhotos.length})",
                    style: AppWidget.lightTextFeildStyle(),
                  ),
                  const SizedBox(height: 6),
                  _photoPreviewList(
                    _mainImagePhotos,
                    onRemove: (index) =>
                        setState(() => _mainImagePhotos.removeAt(index)),
                  ),
                ],
              ],
              const SizedBox(height: 22),
              _textField(label: "Product Name", controller: namecontroller),
              const SizedBox(height: 18),
              _textField(
                label: "Product Price",
                controller: pricecontroller,
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 18),
              _textField(
                label: "Product Detail (optional)",
                controller: detailcontroller,
                maxLines: 4,
              ),
              const SizedBox(height: 20),
              Text(
                "Product Category (required)",
                style: AppWidget.lightTextFeildStyle(),
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: const Color(0xFFececf8),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    isExpanded: true,
                    value: value,
                    hint: const Text("Select Category"),
                    items: categoryitem.map((item) {
                      final category = shopCategories.firstWhere(
                        (entry) => entry.name == item,
                      );
                      return DropdownMenuItem<String>(
                        value: item,
                        child: Row(
                          children: [
                            Icon(category.icon, color: AppColors.fashion),
                            const SizedBox(width: 10),
                            Text(item),
                          ],
                        ),
                      );
                    }).toList(),
                    onChanged: (newValue) => setState(() => value = newValue),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Text("Sizes (optional)", style: AppWidget.lightTextFeildStyle()),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: _availableSizes.map((size) {
                  return FilterChip(
                    label: Text(size),
                    selected: _selectedSizes.contains(size),
                    selectedColor: AppColors.accent.withValues(alpha: 0.18),
                    checkmarkColor: AppColors.accent,
                    onSelected: (selected) {
                      setState(() {
                        if (selected) {
                          _selectedSizes.add(size);
                        } else {
                          _selectedSizes.remove(size);
                        }
                      });
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 24),
              Text("Colors (optional)", style: AppWidget.lightTextFeildStyle()),
              const SizedBox(height: 8),
              _paletteChips(
                isSelected: (choice) => _selectedColors.any(
                  (color) =>
                      color.name.toLowerCase() == choice.name.toLowerCase(),
                ),
                onSelected: _addColor,
              ),
              if (_selectedColors.isNotEmpty) ...[
                const SizedBox(height: 14),
                ..._selectedColors.map(_colorCard),
              ],
              const SizedBox(height: 28),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isUploading ? null : uploadItem,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.accent,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  child: _isUploading
                      ? const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            ),
                            SizedBox(width: 12),
                            Text("Uploading..."),
                          ],
                        )
                      : const Text(
                          "Add Product",
                          style: TextStyle(fontSize: 18),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _paletteChips({
    required bool Function(_ColorChoice choice) isSelected,
    required ValueChanged<_ColorChoice> onSelected,
  }) {
    return Wrap(
      spacing: 8,
      runSpacing: 4,
      children: _colorPalette.map((choice) {
        return ChoiceChip(
          avatar: CircleAvatar(backgroundColor: choice.color, radius: 9),
          label: Text(choice.name),
          selected: isSelected(choice),
          selectedColor: AppColors.accent.withValues(alpha: 0.18),
          onSelected: (selected) {
            if (selected) onSelected(choice);
          },
        );
      }).toList(),
    );
  }

  Widget _textField({
    required String label,
    required TextEditingController controller,
    int maxLines = 1,
    TextInputType? keyboardType,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppWidget.lightTextFeildStyle()),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: const Color(0xFFececf8),
            borderRadius: BorderRadius.circular(14),
          ),
          child: TextField(
            controller: controller,
            maxLines: maxLines,
            keyboardType: keyboardType,
            decoration: const InputDecoration(border: InputBorder.none),
          ),
        ),
      ],
    );
  }

  Widget _photoPreviewList(
    List<_ColorPhoto> photos, {
    required ValueChanged<int> onRemove,
  }) {
    return SizedBox(
      height: 104,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: photos.length,
        separatorBuilder: (context, index) => const SizedBox(width: 10),
        itemBuilder: (context, index) => SizedBox(
          width: 82,
          child: Stack(
            children: [
              Positioned.fill(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.memory(photos[index].bytes, fit: BoxFit.cover),
                ),
              ),
              Positioned(
                top: 2,
                right: 2,
                child: InkWell(
                  onTap: () => onRemove(index),
                  child: Container(
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                    padding: const EdgeInsets.all(3),
                    child: const Icon(Icons.close, size: 16),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _colorCard(_ProductColorDraft color) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(backgroundColor: color.color, radius: 12),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    color.name,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
                TextButton.icon(
                  onPressed: () =>
                      setState(() => _selectedColors.remove(color)),
                  icon: const Icon(Icons.delete_outline),
                  label: const Text("Remove color"),
                ),
              ],
            ),
            const SizedBox(height: 4),
            OutlinedButton.icon(
              onPressed: () => _pickColorPhotos(color),
              icon: const Icon(Icons.add_photo_alternate_outlined),
              label: const Text("Add photos"),
            ),
            if (color.photos.isNotEmpty) ...[
              const SizedBox(height: 8),
              _photoPreviewList(
                color.photos,
                onRemove: (index) =>
                    setState(() => color.photos.removeAt(index)),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ColorChoice {
  final String name;
  final Color color;

  const _ColorChoice(this.name, this.color);
}

class _ProductColorDraft {
  final String name;
  final String hex;
  final Color color;
  final List<_ColorPhoto> photos = [];

  _ProductColorDraft({
    required this.name,
    required this.hex,
    required this.color,
  });
}

class _ColorPhoto {
  final String name;
  final Uint8List bytes;

  const _ColorPhoto(this.name, this.bytes);
}
