import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:shared_preferences/shared_preferences.dart';
// تأكد من وجود ملف home_page.dart لديك
import 'home_page.dart'; 

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  bool _rememberMe = false;
  bool _isPasswordVisible = false;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _loadSavedEmail();
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  // --- 💾 تحميل البريد المحفوظ ---
  Future<void> _loadSavedEmail() async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.containsKey('saved_email')) {
      _emailController.text = prefs.getString('saved_email')!;
      setState(() => _rememberMe = true);
    }
  }

  // ---------------- 🔥 تسجيل الدخول بالبريد/كلمة المرور ----------------
  Future<void> _login() async {
    if (_emailController.text.trim().isEmpty || _passwordController.text.trim().isEmpty) {
       ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("يرجى إدخال البريد الإلكتروني وكلمة المرور.", textAlign: TextAlign.right)),
      );
      return;
    }
    
    setState(() => _loading = true);
    try {
      final credential = await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text.trim(),
      );

      // جلب FCM Token
      String? fcmToken = await FirebaseMessaging.instance.getToken();
      print("Device FCM Token: $fcmToken");

      // حفظ البريد إذا تم تفعيل Remember Me
      final prefs = await SharedPreferences.getInstance();
      if (_rememberMe) {
        prefs.setString('saved_email', _emailController.text.trim());
      } else {
        prefs.remove('saved_email'); // إزالة البريد إذا تم إلغاء التحديد
      }

      if (mounted && credential.user != null) {
        // الانتقال إلى الصفحة الرئيسية
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => HomePage(uid: credential.user!.uid, isGuest: false),
          ),
        );
      }
    } on FirebaseAuthException catch (e) {
      String message = "حدث خطأ غير متوقع 😅";
      switch (e.code) {
        case 'user-not-found':
          message = "المستخدم غير موجود. يرجى التسجيل أولاً.";
          break;
        case 'wrong-password':
          message = "كلمة المرور غير صحيحة.";
          break;
        case 'invalid-email':
          message = "البريد الإلكتروني غير صالح.";
          break;
        case 'too-many-requests':
          message = "تم حظر الحساب مؤقتاً بسبب محاولات متكررة فاشلة. حاول لاحقاً.";
          break;
        default:
          message = "خطأ المصادقة: ${e.code}";
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message, textAlign: TextAlign.right)),
      );
    } finally {
      setState(() => _loading = false);
    }
  }

  // ---------------- 👻 تسجيل الدخول كزائر ----------------
  Future<void> _continueAsGuest() async {
    setState(() => _loading = true);
    try {
      // استخدام المصادقة المجهولة
      final credential = await FirebaseAuth.instance.signInAnonymously();

      // جلب FCM Token (اختياري)
      String? fcmToken = await FirebaseMessaging.instance.getToken();
      print("Guest Device FCM Token: $fcmToken");

      if (mounted && credential.user != null) {
        // الانتقال إلى الصفحة الرئيسية مع isGuest: true
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => HomePage(uid: credential.user!.uid, isGuest: true),
          ),
        );
      }
    } on FirebaseAuthException catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("فشل تسجيل دخول الزائر: ${e.code}", textAlign: TextAlign.right)),
      );
    } finally {
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false, // لإزالة زر الرجوع الافتراضي إذا لم يكن مطلوباً
        // يمكن إضافة سهم الرجوع المخصص هنا في حال الحاجة
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // 👤 أيقونة الملف الشخصي
            const Icon(
              Icons.person_pin,
              size: 80,
              color: Colors.blueAccent,
            ),
            const SizedBox(height: 10),

            // 📝 العناوين
            const Text(
              "Welcome Back",
              style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text(
              "Sign in to access your emergency profile",
              style: TextStyle(color: Colors.black54),
            ),
            const SizedBox(height: 40),

            // ---------------- EMAIL TEXT FIELD ----------------
            TextField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.email_outlined),
                labelText: "Email Address",
                // تم تغيير الحدود لتبدو كالتي في الصورة المرفقة
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: Colors.grey.shade400)),
                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: Colors.grey.shade400)),
                focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: Colors.blue, width: 2)),
                fillColor: Colors.white,
                filled: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 15, horizontal: 10),
              ),
              textAlign: Localizations.localeOf(context).languageCode == 'ar' ? TextAlign.right : TextAlign.left,
            ),
            const SizedBox(height: 16),

            // ---------------- PASSWORD TEXT FIELD ----------------
            TextField(
              controller: _passwordController,
              obscureText: !_isPasswordVisible,
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.lock_outline),
                labelText: "Password",
                suffixIcon: IconButton(
                  icon: Icon(_isPasswordVisible ? Icons.visibility : Icons.visibility_off),
                  onPressed: () => setState(() => _isPasswordVisible = !_isPasswordVisible),
                ),
                 // تم تغيير الحدود لتبدو كالتي في الصورة المرفقة
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: Colors.grey.shade400)),
                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: Colors.grey.shade400)),
                focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: Colors.blue, width: 2)),
                fillColor: Colors.white,
                filled: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 15, horizontal: 10),
              ),
              textAlign: Localizations.localeOf(context).languageCode == 'ar' ? TextAlign.right : TextAlign.left,
            ),
            const SizedBox(height: 10),

            // ---------------- REMEMBER ME & FORGOT PASSWORD ----------------
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Checkbox(
                      value: _rememberMe,
                      onChanged: (v) => setState(() => _rememberMe = v ?? false),
                    ),
                    const Text("Remember me"),
                  ],
                ),
                TextButton(
                  onPressed: () {
                    // TODO: إضافة منطق نسيت كلمة المرور هنا
                  },
                  child: const Text("Forgot Password?", style: TextStyle(color: Colors.blueAccent)),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // ---------------- SIGN IN BUTTON ----------------
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue, // لون الزر الأزرق
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  elevation: 0,
                ),
                onPressed: _loading ? null : _login,
                child: _loading
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text("Sign In", style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
              ),
            ),
            const SizedBox(height: 20),
            
             // ---------------- CREATE ACCOUNT / SIGN UP ----------------
             TextButton(
              onPressed: () {
                // TODO: الانتقال إلى صفحة إنشاء حساب
              },
              child: const Text("Create Account", style: TextStyle(color: Colors.blueAccent, fontSize: 16)),
            ),
            const SizedBox(height: 30),


            // ---------------- GUEST BUTTON (تسجيل الدخول كزائر) ----------------
            // يمكنك استخدام هذا الزر لتسجيل الدخول كزائر، أو استخدام النص مباشرة
            
            // TextButton بديل لزر الزائر
            TextButton(
              onPressed: _loading ? null : _continueAsGuest,
              child: const Text("Continue as Guest", style: TextStyle(fontSize: 16, color: Colors.black54)),
            ),
            
            /*
            // OutlinedButton بديل لزر الزائر
             SizedBox(
              width: double.infinity,
              height: 50,
              child: OutlinedButton.icon(
                icon: const Icon(Icons.person_outline, color: Colors.black54),
                label: const Text("Continue as Guest", style: TextStyle(fontSize: 16)),
                onPressed: _loading ? null : _continueAsGuest,
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Colors.grey),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
              ),
            ),
            */
          ],
        ),
      ),
    );
  }
}