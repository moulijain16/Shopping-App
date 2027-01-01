import "dart:convert";
import "dart:typed_data";

import "package:flutter/material.dart";
import "package:http/http.dart" as http;
import "package:image_picker/image_picker.dart";
import "package:shoppingapp/pages/cart.dart";
import "package:shoppingapp/pages/onboarding.dart";
import "package:shoppingapp/services/auth.dart";
import "package:shoppingapp/services/database.dart";
import "package:shoppingapp/services/shared_pref.dart";
import "package:shoppingapp/services/user_session.dart";
import "package:shoppingapp/widget/category_data.dart";

class Profile extends StatefulWidget {
  final bool selectForCheckout;
  const Profile({super.key, this.selectForCheckout = false});

  @override
  State<Profile> createState() => _ProfileState();
}

class _ProfileState extends State<Profile> {
  final ImagePicker _picker = ImagePicker();
  Uint8List? selectedImage;
  String? name, email, image, phone, address;
  bool loading = true;
  bool uploading = false;

  @override
  void initState() {
    super.initState();
    loadProfile();
  }

  // Device copy first (fast), then Firestore for phone/address and fresh values
  Future<void> loadProfile() async {
    final prefs = SharedPreferenceHelper();
    image = await prefs.getUserImage();
    name = await prefs.getUserName();
    email = await UserSession.currentEmail();

    if (email != null) {
      try {
        final user = await DatabaseMethods().getUserByEmail(email!);
        if (user != null) {
          name = _nonEmpty(user["Name"]) ?? name;
          image = _nonEmpty(user["Image"]) ?? image;
          phone = _nonEmpty(user["Phone"]);
          address = _nonEmpty(user["Address"]);
        }
      } catch (e) {
        debugPrint("Profile load error: $e");
      }
    }
    if ((name == null || name!.isEmpty) && email != null) {
      name = email!.split("@").first;
    }
    if (!mounted) return;
    setState(() => loading = false);
  }

  String? _nonEmpty(dynamic v) {
    final s = (v ?? "").toString().trim();
    return s.isEmpty ? null : s;
  }

  // Pick a photo, upload it to Cloudinary, save the link everywhere
  Future<void> uploadItem() async {
    final XFile? pickedFile = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 80,
    );
    if (pickedFile == null) return;

    selectedImage = await pickedFile.readAsBytes();
    setState(() => uploading = true);

    try {
      final request = http.MultipartRequest(
        "POST",
        Uri.parse("https://api.cloudinary.com/v1_1/r6gnz2pv/image/upload"),
      )
        ..fields["upload_preset"] = "shoppingapp_unsigned"
        ..fields["public_id"] =
            "profile_${DateTime.now().millisecondsSinceEpoch}" // always a new link
        ..files.add(http.MultipartFile.fromBytes(
          "file",
          selectedImage!,
          filename: pickedFile.name,
        ));

      final response = await request.send();
      final body = await response.stream.bytesToString();
      if (response.statusCode != 200) {
        throw Exception("Upload failed: $body");
      }

      final url = jsonDecode(body)["secure_url"] as String;
      await SharedPreferenceHelper().saveUserImage(url);
      if (email != null) {
        await DatabaseMethods().updateUserByEmail(email!, {"Image": url});
      }

      image = url;
      if (!mounted) return;
      setState(() => uploading = false);
      _toast("Profile photo updated");
    } catch (e) {
      debugPrint("Profile image error: $e");
      if (!mounted) return;
      setState(() {
        uploading = false;
        selectedImage = null;
      });
      _toast("Photo not saved: $e", error: true);
    }
  }

  void _toast(String text, {bool error = false}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      backgroundColor: error ? Colors.redAccent : AppColors.fashion,
      content: Text(text),
    ));
  }

  // ---------- Edit details sheet ----------
  Future<void> openEditSheet() async {
    final nameCtrl = TextEditingController(text: name ?? "");
    final phoneCtrl = TextEditingController(text: phone ?? "");
    final addressCtrl = TextEditingController(text: address ?? "");
    final formKey = GlobalKey<FormState>();
    bool saving = false;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (sheetContext) {
        return StatefulBuilder(builder: (sheetContext, setSheet) {
          Future<void> save() async {
            if (!formKey.currentState!.validate() || email == null) return;
            setSheet(() => saving = true);
            final newName = nameCtrl.text.trim();
            final newPhone = phoneCtrl.text.trim();
            final newAddress = addressCtrl.text.trim();
            try {
              await DatabaseMethods().updateUserByEmail(email!, {
                "Name": newName,
                "Phone": newPhone,
                "Address": newAddress,
              });
              await SharedPreferenceHelper().saveUserName(newName);
              if (!mounted) return;
              setState(() {
                name = newName;
                phone = newPhone.isEmpty ? null : newPhone;
                address = newAddress.isEmpty ? null : newAddress;
              });
              if (sheetContext.mounted) Navigator.pop(sheetContext);
              _toast("Profile updated");
            } catch (e) {
              setSheet(() => saving = false);
              _toast("Could not save: $e", error: true);
            }
          }

          return Padding(
            padding: EdgeInsets.fromLTRB(
                24, 12, 24, MediaQuery.of(sheetContext).viewInsets.bottom + 24),
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      height: 5,
                      width: 44,
                      decoration: BoxDecoration(
                          color: Colors.black12,
                          borderRadius: BorderRadius.circular(3)),
                    ),
                  ),
                  SizedBox(height: 18),
                  Text("Edit Profile",
                      style:
                          TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                  SizedBox(height: 18),
                  _field(nameCtrl, "Full name", Icons.person_outline,
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? "Please enter your name"
                          : null),
                  SizedBox(height: 14),
                  _field(phoneCtrl, "Phone number", Icons.phone_outlined,
                      keyboard: TextInputType.phone,
                      validator: (v) {
                    final digits = (v ?? "").replaceAll(RegExp(r"\D"), "");
                    if (digits.isEmpty) return null; // optional
                    return digits.length < 10 ? "Enter a valid phone number" : null;
                  }),
                  SizedBox(height: 14),
                  _field(addressCtrl, "Delivery address", Icons.home_outlined,
                      maxLines: 3),
                  SizedBox(height: 10),
                  Text("Email can't be changed here",
                      style: TextStyle(color: Colors.black45, fontSize: 12)),
                  SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: saving ? null : save,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.accent,
                        foregroundColor: Colors.white,
                        padding: EdgeInsets.symmetric(vertical: 15),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                      child: saving
                          ? SizedBox(
                              height: 22,
                              width: 22,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: Colors.white))
                          : Text("Save Changes",
                              style: TextStyle(
                                  fontSize: 17, fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            ),
          );
        });
      },
    );
  }

  Widget _field(TextEditingController c, String label, IconData icon,
      {int maxLines = 1,
      TextInputType? keyboard,
      String? Function(String?)? validator}) {
    return TextFormField(
      controller: c,
      maxLines: maxLines,
      keyboardType: keyboard,
      validator: validator,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: AppColors.fashion),
        filled: true,
        fillColor: Color(0xFFF7F3F0),
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none),
        focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: AppColors.accent, width: 1.5)),
      ),
    );
  }

  // ---------- Account actions ----------
  Future<void> logout() async {
    await AuthMethods().SignOut();
    if (!mounted) return;
    Navigator.pushReplacement(
        context, MaterialPageRoute(builder: (context) => Onboarding()));
  }

  Future<void> confirmDelete() async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text("Delete account?"),
        content: Text(
            "This permanently deletes your account. This can't be undone."),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c, false), child: Text("Cancel")),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: Text("Delete", style: TextStyle(color: Colors.redAccent)),
          ),
        ],
      ),
    );
    if (yes != true) return;
    await AuthMethods().deleteuser();
    if (!mounted) return;
    Navigator.pushReplacement(
        context, MaterialPageRoute(builder: (context) => Onboarding()));
  }

  // ---------- UI ----------
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color(0xfff2f2f2),
      bottomNavigationBar: widget.selectForCheckout
          ? SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 14),
                child: ElevatedButton(
                  onPressed: () {
                    if (phone == null ||
                        phone!.trim().isEmpty ||
                        address == null ||
                        address!.trim().isEmpty) {
                      _toast(
                        "Please add your phone number and delivery address",
                        error: true,
                      );
                      openEditSheet();
                      return;
                    }
                    final fullAddress = [
                      if (name != null && name!.isNotEmpty) name!,
                      phone!,
                      address!,
                    ].join('\n');
                    Navigator.pop(context, fullAddress);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.accent,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    'Confirm & Continue to Pay',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            )
          : null,
      body: loading
          ? Center(child: CircularProgressIndicator(color: AppColors.accent))
          : SingleChildScrollView(
              child: Center(
                child: ConstrainedBox(
                  // Keeps the page phone-shaped on wide web windows
                  constraints: BoxConstraints(maxWidth: 600),
                  child: Column(
                    children: [
                      _header(),
                      SizedBox(height: 28),
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: 20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _sectionTitle("Personal details",
                                trailing: TextButton.icon(
                                  onPressed: openEditSheet,
                                  icon: Icon(Icons.edit_outlined,
                                      size: 18, color: AppColors.accent),
                                  label: Text("Edit",
                                      style: TextStyle(
                                          color: AppColors.accent,
                                          fontWeight: FontWeight.bold)),
                                )),
                            _card([
                              _infoRow(Icons.person_outline, "Name",
                                  name ?? "", onTap: openEditSheet),
                              _divider(),
                              _infoRow(Icons.mail_outline, "Email",
                                  email ?? ""),
                              _divider(),
                              _infoRow(Icons.phone_outlined, "Phone",
                                  phone ?? "Add phone number",
                                  placeholder: phone == null,
                                  onTap: openEditSheet),
                              _divider(),
                              _infoRow(Icons.home_outlined, "Delivery address",
                                  address ?? "Add delivery address",
                                  placeholder: address == null,
                                  onTap: openEditSheet),
                            ]),
                            SizedBox(height: 24),
                            _sectionTitle("Account"),
                            _card([
                              _actionRow(Icons.shopping_bag_outlined, "My Cart",
                                  () {
                                Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                        builder: (context) => CartPage()));
                              }),
                              _divider(),
                              _actionRow(Icons.photo_camera_outlined,
                                  "Change profile photo", uploadItem),
                              _divider(),
                              _actionRow(
                                  Icons.logout_rounded, "Logout", logout),
                              _divider(),
                              _actionRow(Icons.delete_outline, "Delete Account",
                                  confirmDelete,
                                  danger: true),
                            ]),
                            SizedBox(height: 30),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
    );
  }

  Widget _header() {
    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.topCenter,
      children: [
        // Gradient banner
        Container(
          height: 170,
          width: double.infinity,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [AppColors.accent, AppColors.fashion],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
          ),
          child: SafeArea(
            child: Padding(
              padding: EdgeInsets.only(top: 18),
              child: Text("My Profile",
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.bold)),
            ),
          ),
        ),
        // Avatar overlapping the banner, with a camera badge
        Padding(
          padding: EdgeInsets.only(top: 105),
          child: Column(
            children: [
              GestureDetector(
                onTap: uploading ? null : uploadItem,
                child: Stack(
                  children: [
                    Container(
                      padding: EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                              color: Colors.black26,
                              blurRadius: 12,
                              offset: Offset(0, 4)),
                        ],
                      ),
                      child: ClipOval(
                        child: SizedBox(
                            height: 120, width: 120, child: _avatarImage()),
                      ),
                    ),
                    if (uploading)
                      Positioned.fill(
                        child: Container(
                          margin: EdgeInsets.all(4),
                          decoration: BoxDecoration(
                              color: Colors.black38, shape: BoxShape.circle),
                          child: Center(
                              child: CircularProgressIndicator(
                                  color: Colors.white)),
                        ),
                      ),
                    Positioned(
                      right: 4,
                      bottom: 4,
                      child: Container(
                        padding: EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppColors.accent,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 3),
                        ),
                        child: Icon(Icons.camera_alt_rounded,
                            size: 18, color: Colors.white),
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: 12),
              Text(name ?? "Guest",
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
              SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: openEditSheet,
                icon: Icon(Icons.edit_outlined, size: 18),
                label: Text("Edit Profile"),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.fashion,
                  side: BorderSide(color: AppColors.fashion),
                  shape: StadiumBorder(),
                  padding: EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _avatarImage() {
    Widget placeholder() => Container(
          color: AppColors.blush,
          child: Icon(Icons.person, size: 70, color: AppColors.fashion),
        );
    if (selectedImage != null) {
      return Image.memory(selectedImage!, fit: BoxFit.cover);
    }
    if (image == null || image!.isEmpty) return placeholder();
    // Sign-up stores a bundled asset path; uploads store a web URL
    return image!.startsWith("assets/")
        ? Image.asset(image!,
            fit: BoxFit.cover, errorBuilder: (c, e, s) => placeholder())
        : Image.network(image!,
            fit: BoxFit.cover, errorBuilder: (c, e, s) => placeholder());
  }

  Widget _sectionTitle(String title, {Widget? trailing}) {
    return Padding(
      padding: EdgeInsets.only(left: 4, bottom: 8),
      child: Row(
        children: [
          Text(title,
              style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87)),
          Spacer(),
          if (trailing != null) trailing,
        ],
      ),
    );
  }

  Widget _card(List<Widget> children) {
    return Container(
      decoration: BoxDecoration(
          color: Colors.white, borderRadius: BorderRadius.circular(16)),
      child: Column(children: children),
    );
  }

  Widget _divider() =>
      Divider(height: 1, indent: 64, endIndent: 16, color: Colors.black12);

  Widget _infoRow(IconData icon, String label, String value,
      {bool placeholder = false, VoidCallback? onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Icon(icon, color: AppColors.fashion),
            SizedBox(width: 18),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label,
                      style: TextStyle(fontSize: 13, color: Colors.black45)),
                  SizedBox(height: 2),
                  Text(value,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight:
                            placeholder ? FontWeight.normal : FontWeight.w600,
                        color: placeholder ? AppColors.accent : Colors.black87,
                      )),
                ],
              ),
            ),
            if (onTap != null)
              Icon(Icons.chevron_right_rounded, color: Colors.black26),
          ],
        ),
      ),
    );
  }

  Widget _actionRow(IconData icon, String label, VoidCallback onTap,
      {bool danger = false}) {
    final color = danger ? Colors.redAccent : Colors.black87;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        child: Row(
          children: [
            Icon(icon, color: danger ? Colors.redAccent : AppColors.fashion),
            SizedBox(width: 18),
            Expanded(
                child: Text(label,
                    style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: color))),
            Icon(Icons.chevron_right_rounded, color: Colors.black26),
          ],
        ),
      ),
    );
  }
}
