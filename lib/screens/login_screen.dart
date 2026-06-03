import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:google_sign_in/google_sign_in.dart';

import '../services/firebase_service.dart';
import '../models/data_models.dart';
import 'main_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  bool _isLoading = false;
  final FirebaseService _firebaseService = FirebaseService();

  Future<void> _signInWithGoogle() async {
    setState(() => _isLoading = true);

    try {
      UserCredential userCredential;

      if (kIsWeb) {
        GoogleAuthProvider authProvider = GoogleAuthProvider();
        userCredential = await FirebaseAuth.instance.signInWithPopup(
          authProvider,
        );
      } else {
        // =================================================================
        // LOGIKA DEWA V7: Aturan Baru Google Sign-In versi 7.2.0!
        // =================================================================
        // 1. Sekarang wajib pake Singleton (.instance) dan wajib di-initialize!
        final googleSignIn = GoogleSignIn.instance;
        await googleSignIn.initialize();

        // 2. Fungsi signIn() udah dihapus Google, diganti jadi authenticate()
        final GoogleSignInAccount? googleUser = await googleSignIn
            .authenticate();

        if (googleUser == null) {
          setState(() => _isLoading = false);
          return;
        }

        final GoogleSignInAuthentication googleAuth =
            await googleUser.authentication;

        // 3. Di V7, accessToken udah dipisah. Firebase Auth cukup butuh idToken aja!
        final AuthCredential credential = GoogleAuthProvider.credential(
          idToken: googleAuth.idToken,
        );

        userCredential = await FirebaseAuth.instance.signInWithCredential(
          credential,
        );
      }

      final User? user = userCredential.user;

      if (user != null) {
        await _checkUserRoleAndRedirect(user);
      } else {
        throw Exception("Gagal mendapatkan data user dari Google.");
      }
    } catch (e) {
      print("Error Login: $e");
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Login Gagal: $e')));
      }
      setState(() => _isLoading = false);
    }
  }

  Future<void> _checkUserRoleAndRedirect(User user) async {
    String role = 'user';
    final email = user.email ?? '';
    final name = user.displayName ?? email;

    final docRef = FirebaseFirestore.instance
        .collection('user_roles')
        .doc(email);
    final docSnap = await docRef.get();

    if (!docSnap.exists) {
      role = (email == 'yessikoyolanda@gmail.com') ? 'admin' : 'user';

      await docRef.set({
        'name': name,
        'role': role,
        'access_rights': {},
        'createdAt': FieldValue.serverTimestamp(),
      });
    } else {
      final data = docSnap.data() as Map<String, dynamic>;
      role = data['role'] ?? 'user';

      if (email == 'yessikoyolanda@gmail.com' && role != 'admin') {
        role = 'admin';
        await docRef.update({'role': 'admin'});
      }
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('is_logged_in', true);
    await prefs.setString('logged_in_user_id', user.uid);
    await prefs.setString('logged_in_user_name', name);
    await prefs.setString('user_role', role);

    if (mounted) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const MainScreen()),
      );
    }
  }

  Widget _buildGoogleButton() {
    return Container(
      height: 50,
      width: 220,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(4),
        boxShadow: const [
          BoxShadow(color: Colors.black12, blurRadius: 4, offset: Offset(0, 2)),
        ],
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: _signInWithGoogle,
          borderRadius: BorderRadius.circular(4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Image.asset('assets/logo_google.png', height: 24),
              const SizedBox(width: 16),
              const Text(
                'Sign in',
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.black54,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Image.asset(
                        'assets/logo_bp.png',
                        height: 100,
                        errorBuilder: (context, error, stackTrace) =>
                            const Icon(
                              Icons.image_not_supported,
                              size: 80,
                              color: Colors.grey,
                            ),
                      ),
                      const SizedBox(height: 40),
                      const Text(
                        'MechaTroIT',
                        style: TextStyle(
                          fontSize: 34,
                          fontWeight: FontWeight.bold,
                          color: Colors.black,
                        ),
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        'Masuk untuk melanjutkan',
                        style: TextStyle(fontSize: 16, color: Colors.grey),
                      ),
                      const SizedBox(height: 50),
                      _isLoading
                          ? const CircularProgressIndicator()
                          : _buildGoogleButton(),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: 20.0),
              child: Text(
                '© MechaTroIT copyleft',
                style: TextStyle(
                  color: Colors.grey.shade400,
                  fontStyle: FontStyle.italic,
                  fontSize: 14,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
