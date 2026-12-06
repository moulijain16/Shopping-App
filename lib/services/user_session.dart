import "package:firebase_auth/firebase_auth.dart";
import "package:shoppingapp/services/database.dart";
import "package:shoppingapp/services/shared_pref.dart";

/// Keeps the signed-in user's details in SharedPreferences.
/// Sign-up already saves them; login did not, which left Profile and
/// Orders waiting forever for an email that was never stored.
class UserSession {
  /// Call right after a successful login: loads the user's Firestore
  /// profile (stored by email) and saves it on the device.
  static Future<void> saveAfterLogin(String email) async {
    final prefs = SharedPreferenceHelper();
    await prefs.saveUserEmail(email);
    try {
      final user = await DatabaseMethods().getUserByEmail(email);
      if (user != null) {
        await prefs.saveUserName((user["Name"] ?? "").toString());
        await prefs.saveUserId((user["Id"] ?? "").toString());
        await prefs.saveUserImage((user["Image"] ?? "").toString());
        return;
      }
    } catch (_) {
      // Firestore unavailable: fall through to a name from the email
    }
    await prefs.saveUserName(email.split("@").first);
  }

  /// The signed-in user's email: device copy first, then Firebase Auth.
  static Future<String?> currentEmail() async {
    final saved = await SharedPreferenceHelper().getUserEmail();
    if (saved != null && saved.isNotEmpty) return saved;
    return FirebaseAuth.instance.currentUser?.email;
  }
}
