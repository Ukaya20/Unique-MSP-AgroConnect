import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:convert';
import 'dart:io';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import 'package:file_saver/file_saver.dart';
import 'package:video_player/video_player.dart';
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'dart:typed_data';
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  runApp(const AgroConnectApp());
}

const forest = Color(0xFF14532D);
const orange = Color(0xFFF28C28);
const purple = Color(0xFF800080);

class AgroConnectApp extends StatelessWidget {
  const AgroConnectApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Unique MSP AgroConnect',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(
            seedColor: forest,
            primary: forest,
            secondary: orange,
          ).copyWith(tertiary: purple),
          scaffoldBackgroundColor: const Color(0xFFF6F8F5),
          useMaterial3: true,
          appBarTheme: const AppBarTheme(
            backgroundColor: forest,
            foregroundColor: Colors.white,
          ),
          inputDecorationTheme: const InputDecorationTheme(
            border: OutlineInputBorder(),
            focusedBorder: OutlineInputBorder(
              borderSide: BorderSide(color: forest, width: 2),
            ),
          ),
        ),
        home: const AuthGate(),
      );
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator(color: forest)),
          );
        }
        if (snapshot.hasData) {
  return FutureBuilder<DocumentSnapshot>(
    future: FirebaseFirestore.instance
        .collection('admins')
        .doc(snapshot.data!.uid)
        .get(),
    builder: (context, adminSnapshot) {
      if (adminSnapshot.connectionState == ConnectionState.waiting) {
        return const Scaffold(
          body: Center(child: CircularProgressIndicator()),
        );
      }

      if (adminSnapshot.hasData && adminSnapshot.data!.exists) {
        return const AdminDashboard();
      }

      return const MainScreen();
    },
  );
        }
        return const AuthScreen();
      },
    );
  }
}

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  bool isRegister = false;
  bool acceptedTerms = false;
  bool busy = false;
  bool showPassword = false;
  String accountType = 'Farmer';
  final name = TextEditingController();
  final email = TextEditingController();
  final phone = TextEditingController();
  final password = TextEditingController();

  @override
  void dispose() {
    name.dispose();
    email.dispose();
    phone.dispose();
    password.dispose();
    super.dispose();
  }

  void message(String text) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(text)),
      );
    }
  }

  Future<void> submit() async {
        if (isRegister && !acceptedTerms) {
      message('Please accept the Terms & Conditions and Privacy Policy before registering.');
      return;
        }
    if (email.text.trim().isEmpty || password.text.length < 6) {
      message('Enter your email and a password of at least 6 characters.');
      return;
    }
    if (isRegister && (name.text.trim().isEmpty || phone.text.trim().isEmpty)) {
      message('Please enter your full name and phone number.');
      return;
    }

    setState(() => busy = true);
    try {
      if (isRegister) {
        final credential = await FirebaseAuth.instance
            .createUserWithEmailAndPassword(
          email: email.text.trim(),
          password: password.text,
        );
        await credential.user?.updateDisplayName(name.text.trim());
        await FirebaseFirestore.instance
    .collection('users')
    .doc(credential.user!.uid)
    .set({
  'fullName': name.text.trim(),
  'phone': phone.text.trim(),
  'email': email.text.trim(),
  'accountType': accountType,
  'status': accountType == 'Farmer' ? 'approved' : 'pending',
  'createdAt': FieldValue.serverTimestamp(),
  'acceptedTerms': true,
  'acceptedTermsAt': FieldValue.serverTimestamp(),
});
        message('Account created successfully.');
      } else {
        await FirebaseAuth.instance.signInWithEmailAndPassword(
          email: email.text.trim(),
          password: password.text,
        );
      }
    } on FirebaseAuthException catch (e) {
      message(authError(e.code));
    } catch (_) {
      message('Something went wrong. Check your internet connection and try again.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  String authError(String code) {
    switch (code) {
      case 'email-already-in-use':
        return 'This email already has an account. Please sign in.';
      case 'invalid-email':
        return 'Please enter a valid email address.';
      case 'weak-password':
        return 'Choose a stronger password with at least 6 characters.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Email or password is incorrect.';
      case 'network-request-failed':
        return 'Network problem. Please check your internet connection.';
      default:
        return 'Account action failed ($code). Please try again.';
    }
  }

  Future<void> resetPassword() async {
    if (email.text.trim().isEmpty) {
      message('Enter your email address first.');
      return;
    }
    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(
        email: email.text.trim(),
      );
      message('Password reset email sent. Check your inbox and spam folder.');
    } on FirebaseAuthException catch (e) {
      message(authError(e.code));
    } catch (_) {
      message('Could not send reset email. Please try again.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
  backgroundColor: const Color(0xFFF1F8E9),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(22),
          children: [
            const SizedBox(height: 22),
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: forest,
                borderRadius: BorderRadius.circular(22),
              ),
              child: const Column(
                children: [
                  Icon(Icons.agriculture, size: 58, color: orange),
                  SizedBox(height: 12),
                  Text(
                    'Unique MSP AgroConnect',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 23,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Smart Farming, Better Harvest',
                    style: TextStyle(color: Colors.white70),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Text(
              isRegister ? 'Create your account' : 'Welcome back',
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(isRegister
                ? 'Register to connect with Unique MSP Cooperative.'
                : 'Sign in to access AgroConnect.'),
            const SizedBox(height: 20),
            if (isRegister) ...[
              TextField(
  controller: name,
  textCapitalization: TextCapitalization.words,
  decoration: InputDecoration(
    labelText: 'Full name',
    prefixIcon: const Icon(Icons.person, color: forest),
    filled: true,
    fillColor: Colors.white,
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
    ),
  ),
),
              const SizedBox(height: 12),
              TextField(
  controller: phone,
  keyboardType: TextInputType.phone,
  decoration: InputDecoration(
    labelText: 'Phone number',
    prefixIcon: const Icon(Icons.phone, color: forest),
    filled: true,
    fillColor: Colors.white,
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
    ),
  ),
),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
  value: accountType,
  decoration: InputDecoration(
  labelText: 'Select account type',
  prefixIcon: const Icon(Icons.agriculture, color: forest),
  filled: true,
  fillColor: Colors.white,
  border: OutlineInputBorder(
    borderRadius: BorderRadius.circular(14),
  ),
),
  items: const [
    DropdownMenuItem(
      value: 'Farmer',
      child: Text('Farmer'),
    ),
    DropdownMenuItem(
      value: 'Cooperative Member',
      child: Text('Cooperative Member'),
    ),
  ],
  onChanged: (value) {
    if (value != null) {
      setState(() => accountType = value);
    }
  },
),
const SizedBox(height: 10),
const Text(
  'Cooperative Members must wait for administrator approval. Administrator accounts are created separately for security.',
  style: TextStyle(color: purple, fontSize: 12),
),
const SizedBox(height: 12),
            ],
            TextField(
  controller: email,
  keyboardType: TextInputType.emailAddress,
  decoration: InputDecoration(
    labelText: 'Email address',
    prefixIcon: const Icon(Icons.email, color: forest),
    filled: true,
    fillColor: Colors.white,
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
    ),
  ),
),
            const SizedBox(height: 12),
            TextField(
  controller: password,
  obscureText: !showPassword,
  decoration: InputDecoration(
    labelText: 'Password (at least 6 characters)',
    prefixIcon: const Icon(Icons.lock, color: forest),
    suffixIcon: IconButton(
      onPressed: () => setState(() => showPassword = !showPassword),
      icon: Icon(
        showPassword ? Icons.visibility_off : Icons.visibility,
        color: forest,
      ),
    ),
    filled: true,
    fillColor: Colors.white,
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
    ),
  ),
),
            if (isRegister)
  TextButton(
    onPressed: () {
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Terms & Conditions'),
          content: const SingleChildScrollView(
            child: Text(
              'Welcome to Unique MSP AgroConnect.\n\n'
              '1. AgroConnect connects farmers and cooperative members with farming support, mechanisation services and agricultural learning.\n\n'
              '2. Users must provide accurate registration and profile information.\n\n'
              '3. Cooperative Member accounts require administrator approval.\n\n'
              '4. Users must not post false, abusive or unlawful content or misuse the platform.\n\n'
              '5. Farmers should use good judgement when applying farming advice. AgroConnect does not guarantee specific farming results.\n\n'
              '6. Access may be restricted for misuse or violation of these terms.\n\n'
              '7. By creating an account, you agree to these Terms & Conditions.',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close'),
            ),
          ],
        ),
      );
    },
    child: const Text('Read Terms & Conditions'),
  ),
            if (isRegister)
  TextButton(
    onPressed: () {
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Privacy Policy'),
          content: const SingleChildScrollView(
            child: Text(
              'Unique MSP AgroConnect respects the privacy of its users.\n\n'
              '1. We collect information such as name, phone number, email address and profile details to provide our services.\n\n'
              '2. Information is used for account management, farmer support, cooperative services and agricultural learning.\n\n'
              '3. Profile information and farming requests may be accessible to authorized administrators and approved cooperative members where necessary to provide support.\n\n'
              '4. We do not ask users to share their passwords with anyone.\n\n'
              '5. Users should keep their login details secure and provide accurate information.\n\n'
              '6. We take reasonable steps to protect user information, but no online system can guarantee absolute security.\n\n'
              '7. By registering, you acknowledge this Privacy Policy.',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close'),
            ),
          ],
        ),
      );
    },
    child: const Text('Read Privacy Policy'),
  ),
            if (isRegister)
  CheckboxListTile(
    value: acceptedTerms,
    onChanged: busy
        ? null
        : (value) {
            setState(() {
              acceptedTerms = value ?? false;
            });
          },
    controlAffinity: ListTileControlAffinity.leading,
    activeColor: forest,
    title: const Text(
      'I agree to the Terms & Conditions and Privacy Policy.',
      style: TextStyle(fontSize: 13),
    ),
  ),
const SizedBox(height: 18),
            SizedBox(
  width: double.infinity,
  height: 54,
  child: FilledButton(
    style: FilledButton.styleFrom(
      backgroundColor: forest,
      foregroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
      ),
    ),
    onPressed: busy || (isRegister && !acceptedTerms) ? null : submit,
    child: busy
        ? const CircularProgressIndicator(color: Colors.white)
        : Text(
            isRegister ? 'Create Account' : 'Sign In',
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
  ),
),
const SizedBox(height: 12),
TextButton(
  onPressed: busy ? null : () => setState(() => isRegister = !isRegister),
  child: Text(
    isRegister
        ? 'Already registered? Sign in'
        : 'New to AgroConnect? Create an account',
  ),
),
if (!isRegister)
  TextButton(
    onPressed: resetPassword,
    child: const Text(
      'Forgot password? Reset it',
      style: TextStyle(color: purple),
    ),
  ),
const SizedBox(height: 14),
const Text(
  'Cooperative support: 08089104414',
  textAlign: TextAlign.center,
  style: TextStyle(
    color: forest,
    fontWeight: FontWeight.w600,
  ),
),
],
),
),
);
}
}


class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int tab = 0;

  final nameController = TextEditingController();
  final phoneController = TextEditingController();
  final questionController = TextEditingController();

  final List<Map<String, String>> requests = [];

  File? selectedRequestImage;
  File? selectedRequestVideo;

  // PICK REQUEST VIDEO
  Future<void> pickRequestVideo() async {
    final picked = await ImagePicker().pickVideo(
      source: ImageSource.gallery,
      maxDuration: const Duration(minutes: 5),
    );

    if (picked == null || !mounted) return;

    setState(() {
      selectedRequestVideo = File(picked.path);
    });
  }

  // PICK REQUEST IMAGE
  Future<void> pickRequestImage() async {
    final picker = ImagePicker();

    final picked = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 70,
      maxWidth: 1200,
    );

    if (picked == null || !mounted) return;

    setState(() {
      selectedRequestImage = File(picked.path);
    });
  }

  @override
  void dispose() {
    nameController.dispose();
    phoneController.dispose();
    questionController.dispose();
    super.dispose();
  }

  // CALL COOPERATIVE SUPPORT
  Future<void> callSupport() async {
    final uri = Uri(
      scheme: 'tel',
      path: '08089104414',
    );

    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please call 08089104414.'),
        ),
      );
    }
  }

  // UPLOAD REQUEST VIDEO TO CLOUDINARY
  Future<String?> uploadRequestVideo(File videoFile) async {
    final uri = Uri.parse(
      'https://api.cloudinary.com/v1_1/p58wssh2/video/upload',
    );

    final request = http.MultipartRequest('POST', uri)
      ..fields['upload_preset'] = 'agroconnect_farmer_images'
      ..files.add(
        await http.MultipartFile.fromPath(
          'file',
          videoFile.path,
        ),
      );

    final response = await request.send();
    final responseData = await response.stream.bytesToString();
    final result = jsonDecode(responseData);

    if (response.statusCode == 200) {
      final secureUrl = result['secure_url'];

      if (secureUrl is String && secureUrl.isNotEmpty) {
        return secureUrl;
      }

      throw Exception(
        'Cloudinary did not return a valid video URL.',
      );
    }

    throw Exception(
      'Cloudinary video upload failed: $responseData',
    );
  }

  // UPLOAD REQUEST IMAGE TO CLOUDINARY
  Future<String?> uploadRequestImage(File imageFile) async {
    final uri = Uri.parse(
      'https://api.cloudinary.com/v1_1/p58wssh2/image/upload',
    );

    final request = http.MultipartRequest('POST', uri)
      ..fields['upload_preset'] = 'agroconnect_farmer_images'
      ..files.add(
        await http.MultipartFile.fromPath(
          'file',
          imageFile.path,
        ),
      );

    final response = await request.send();
    final responseData = await response.stream.bytesToString();
    final result = jsonDecode(responseData);

    if (response.statusCode == 200) {
      final secureUrl = result['secure_url'];

      if (secureUrl is String && secureUrl.isNotEmpty) {
        return secureUrl;
      }

      throw Exception(
        'Cloudinary did not return a valid image URL.',
      );
    }

    throw Exception(
      'Cloudinary image upload failed: $responseData',
    );
  }

  // SUBMIT FARMER REQUEST
  Future<void> submitRequest() async {
    if (nameController.text.trim().isEmpty ||
        phoneController.text.trim().isEmpty ||
        questionController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Please enter your name, phone number and question.',
          ),
        ),
      );
      return;
    }

    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Please sign in again before submitting your request.',
          ),
        ),
      );
      return;
    }

    try {
      String imageUrl = '';
      String videoUrl = '';

      if (selectedRequestVideo != null) {
        final uploadedVideoUrl =
            await uploadRequestVideo(selectedRequestVideo!);

        if (uploadedVideoUrl == null ||
            uploadedVideoUrl.isEmpty) {
          throw Exception(
            'Video upload did not return a valid URL.',
          );
        }

        videoUrl = uploadedVideoUrl;
      }

      if (selectedRequestImage != null) {
        final uploadedImageUrl =
            await uploadRequestImage(selectedRequestImage!);

        if (uploadedImageUrl == null ||
            uploadedImageUrl.isEmpty) {
          throw Exception(
            'Image upload did not return a valid URL.',
          );
        }

        imageUrl = uploadedImageUrl;
      }

      await FirebaseFirestore.instance
          .collection('farmer_requests')
          .add({
        'userId': user.uid,
        'name': nameController.text.trim(),
        'phone': phoneController.text.trim(),
        'question': questionController.text.trim(),
        'imageUrl': imageUrl,
        'videoUrl': videoUrl,
        'status': 'Pending',
        'createdAt': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;

      setState(() {
        requests.insert(0, {
          'videoUrl': videoUrl,
          'name': nameController.text.trim(),
          'phone': phoneController.text.trim(),
          'question': questionController.text.trim(),
          'imageUrl': imageUrl,
        });

        selectedRequestImage = null;
        selectedRequestVideo = null;
        tab = 2;
      });

      nameController.clear();
      phoneController.clear();
      questionController.clear();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Your request has been submitted successfully.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Request submission failed: $e'),
        ),
      );
    }
  }

  // SIGN OUT
  Future<void> signOut() async {
    await FirebaseAuth.instance.signOut();
  }

  // OPEN PROFILE
  void openProfile() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ProfileScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      _home(),
      _ask(),
      _requests(),
      _learning(),
      _profile(),
    ];

    return Scaffold(
      appBar: AppBar(
        backgroundColor: forest,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
        leading: Padding(
          padding: const EdgeInsets.all(8),
          child: StreamBuilder<DocumentSnapshot>(
            stream: FirebaseFirestore.instance
                .collection('users')
                .doc(FirebaseAuth.instance.currentUser!.uid)
                .snapshots(),
            builder: (context, snapshot) {
              final data =
                  snapshot.data?.data() as Map<String, dynamic>?;

              final photo = data?['profileImage'] as String?;

              return GestureDetector(
                onTap: openProfile,
                child: CircleAvatar(
                  backgroundColor: Colors.white,
                  backgroundImage:
                      photo != null && photo.isNotEmpty
                          ? MemoryImage(base64Decode(photo))
                          : null,
                  child: photo == null || photo.isEmpty
                      ? const Icon(
                          Icons.person,
                          color: forest,
                        )
                      : null,
                ),
              );
            },
          ),
        ),
        title: const Text(
          'Unique MSP AgroConnect',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        actions: [
          IconButton(
            onPressed: callSupport,
            icon: const Icon(Icons.call),
          ),
          IconButton(
            onPressed: signOut,
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFFF1F8E9),
              Color(0xFFF6F8F5),
            ],
          ),
        ),
        child: pages[tab],
      ),
      bottomNavigationBar: NavigationBar(
        backgroundColor: Colors.white,
        indicatorColor: const Color(0xFFDCEED8),
        elevation: 3,
        height: 70,
        selectedIndex: tab,
        onDestinationSelected: (v) {
          setState(() => tab = v);
        },
        labelBehavior:
            NavigationDestinationLabelBehavior.alwaysShow,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(
              Icons.home,
              color: forest,
            ),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.support_agent_outlined),
            selectedIcon: Icon(
              Icons.support_agent,
              color: forest,
            ),
            label: 'Ask for Help',
          ),
          NavigationDestination(
            icon: Icon(Icons.assignment_outlined),
            selectedIcon: Icon(
              Icons.assignment,
              color: forest,
            ),
            label: 'My Requests',
          ),
          NavigationDestination(
            icon: Icon(Icons.school_outlined),
            selectedIcon: Icon(
              Icons.school,
              color: forest,
            ),
            label: 'Learn',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(
              Icons.person,
              color: forest,
            ),
            label: 'Profile',
          ),
        ],
      ),
    );
  }

  // HOME DASHBOARD
  Widget _home() => ListView(
        padding: const EdgeInsets.all(18),
        children: [
          // USER WELCOME HEADER
          StreamBuilder<DocumentSnapshot>(
            stream: FirebaseFirestore.instance
                .collection('users')
                .doc(FirebaseAuth.instance.currentUser!.uid)
                .snapshots(),
            builder: (context, snapshot) {
              final data =
                  snapshot.data?.data() as Map<String, dynamic>?;

              final userName = data?['fullName'] ?? 'Farmer';
              final photo = data?['profileImage'] as String?;

              return Row(
                children: [
                  GestureDetector(
                    onTap: openProfile,
                    child: CircleAvatar(
                      radius: 27,
                      backgroundColor: const Color(0xFFE8F5E9),
                      backgroundImage:
                          photo != null && photo.isNotEmpty
                              ? MemoryImage(base64Decode(photo))
                              : null,
                      child: photo == null || photo.isEmpty
                          ? const Icon(
                              Icons.person,
                              color: forest,
                              size: 30,
                            )
                          : null,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Welcome back 👋',
                          style: TextStyle(
                            color: Colors.black54,
                            fontSize: 13,
                          ),
                        ),
                        Text(
                          userName.toString(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.bold,
                            color: forest,
                          ),
                        ),
                        const Text(
                          'Smart Farming, Better Harvest',
                          style: TextStyle(fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.notifications_none,
                    color: forest,
                    size: 27,
                  ),
                ],
              );
            },
          ),

          const SizedBox(height: 22),

          // MAIN DASHBOARD BANNER
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [
                  forest,
                  Color(0xFF267344),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(24),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(
                      Icons.agriculture,
                      color: orange,
                      size: 42,
                    ),
                    Spacer(),
                    Icon(
                      Icons.eco,
                      color: Colors.white24,
                      size: 45,
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                const Text(
                  'Welcome to AgroConnect',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 23,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Your Farming. Our Support. Better Harvests.',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 18),
                ElevatedButton.icon(
                  onPressed: () {
                    setState(() => tab = 1);
                  },
                  icon: const Icon(Icons.support_agent),
                  label: const Text('Get Farming Support'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: orange,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 13,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // SEARCH
          TextField(
            decoration: InputDecoration(
              hintText: 'Search help, services, lessons...',
              prefixIcon: const Icon(
                Icons.search,
                color: forest,
              ),
              filled: true,
              fillColor: Colors.white,
              contentPadding: const EdgeInsets.all(15),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide.none,
              ),
            ),
            onSubmitted: (value) {
              final query = value.toLowerCase();

              if (query.contains('learn') ||
                  query.contains('lesson') ||
                  query.contains('training')) {
                setState(() => tab = 3);
              } else if (query.contains('request') ||
                  query.contains('help') ||
                  query.contains('question') ||
                  query.contains('mechanisation') ||
                  query.contains('service')) {
                setState(() => tab = 1);
              } else if (query.contains('profile')) {
                setState(() => tab = 4);
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Try searching help, mechanisation, lessons or profile.',
                    ),
                  ),
                );
              }
            },
          ),

          const SizedBox(height: 22),

          // WEATHER PANEL
          Card(
            elevation: 0,
            color: const Color(0xFFE8F5E9),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Padding(
              padding: EdgeInsets.all(16),
              child: Row(
                children: [
                  Icon(
                    Icons.cloud_outlined,
                    size: 42,
                    color: forest,
                  ),
                  SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Weather & Climate',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: forest,
                          ),
                        ),
                        SizedBox(height: 5),
                        Text(
                          'Local temperature and weather updates coming soon.',
                          style: TextStyle(fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 22),

          // QUICK SERVICES
          const Text(
            'Our Farming Services',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: forest,
            ),
          ),

          const SizedBox(height: 14),

          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 0.95,
            children: [
              _homeServiceCard(
                Icons.question_answer,
                'Ask for Help',
                'Get farming guidance',
                forest,
                () => setState(() => tab = 1),
              ),
              _homeServiceCard(
                Icons.agriculture,
                'Mechanisation',
                'Request farm services',
                orange,
                () => setState(() => tab = 1),
              ),
              _homeServiceCard(
                Icons.school,
                'Learning Centre',
                'Explore farming lessons',
                purple,
                () => setState(() => tab = 3),
              ),
              _homeServiceCard(
                Icons.phone_in_talk,
                'Call Support',
                '08089104414',
                forest,
                callSupport,
              ),
            ],
          ),

          const SizedBox(height: 22),

          // MARKETPLACE PREVIEW
          Card(
            elevation: 0,
            color: const Color(0xFFFFF3E0),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Padding(
              padding: EdgeInsets.all(16),
              child: Row(
                children: [
                  Icon(
                    Icons.storefront,
                    color: orange,
                    size: 38,
                  ),
                  SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Agro Marketplace',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: 5),
                        Text(
                          'Agricultural products and cooperative services.',
                          style: TextStyle(fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 22),

          // COOPERATIVE ANNOUNCEMENTS
          const Text(
            'Cooperative Announcements',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: forest,
            ),
          ),

          const SizedBox(height: 12),

          StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: FirebaseFirestore.instance
                .collection('announcements')
                .orderBy('createdAt', descending: true)
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState ==
                  ConnectionState.waiting) {
                return const Center(
                  child: CircularProgressIndicator(),
                );
              }

              if (snapshot.hasError) {
                return const Text(
                  'Unable to load announcements right now.',
                );
              }

              final announcements =
                  snapshot.data?.docs ?? [];

              if (announcements.isEmpty) {
                return const Card(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Text(
                      'There are no new announcements yet.',
                    ),
                  ),
                );
              }

              return Column(
                children: announcements.map((announcement) {
                  final data = announcement.data();

                  return Card(
                    elevation: 1,
                    margin: const EdgeInsets.only(bottom: 10),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: ListTile(
                      leading: const CircleAvatar(
                        backgroundColor: Color(0xFFE8F5E9),
                        child: Icon(
                          Icons.campaign,
                          color: forest,
                        ),
                      ),
                      title: Text(
                        data['title'] ?? 'Announcement',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      subtitle: Text(
                        data['message'] ?? '',
                      ),
                    ),
                  );
                }).toList(),
              );
            },
          ),

          const SizedBox(height: 16),

          // FARM MARKETPLACE
          Card(
            elevation: 3,
            color: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 18,
                vertical: 12,
              ),
              leading: Container(
                width: 55,
                height: 55,
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF3E0),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: const Icon(
                  Icons.storefront,
                  color: Color(0xFFF28C28),
                  size: 32,
                ),
              ),
              title: const Text(
                'Farm Marketplace',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 17,
                  color: forest,
                ),
              ),
              subtitle: const Text(
                'Explore farm products, seeds, fertilizers and equipment.',
              ),
              trailing: const Icon(
                Icons.arrow_forward_ios,
                size: 16,
                color: Color(0xFFF28C28),
              ),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) =>
                        const FarmerMarketplaceScreen(),
                  ),
                );
              },
            ),
          ),

          const SizedBox(height: 16),

          // APPROVED COOPERATIVE MEMBER REQUEST ACCESS
          StreamBuilder<DocumentSnapshot>(
            stream: FirebaseFirestore.instance
                .collection('users')
                .doc(FirebaseAuth.instance.currentUser!.uid)
                .snapshots(),
            builder: (context, snapshot) {
              if (!snapshot.hasData ||
                  !snapshot.data!.exists) {
                return const SizedBox.shrink();
              }

              final userData =
                  snapshot.data!.data() as Map<String, dynamic>;

              if (userData['accountType'] !=
                      'Cooperative Member' ||
                  userData['status'] != 'approved') {
                return const SizedBox.shrink();
              }

              return Card(
                color: const Color(0xFFE8F5E9),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
                child: ListTile(
                  leading: const Icon(
                    Icons.people,
                    color: forest,
                    size: 30,
                  ),
                  title: const Text(
                    'Farmer Requests',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  subtitle: const Text(
                    'View farmers’ questions and provide assistance.',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) =>
                            const FarmerRequestsScreen(),
                      ),
                    );
                  },
                ),
              );
            },
          ),

          const SizedBox(height: 22),

          // FOOTER
          const Center(
            child: Column(
              children: [
                Icon(
                  Icons.eco,
                  color: forest,
                  size: 28,
                ),
                SizedBox(height: 6),
                Text(
                  'Unique MSP Cooperative Society – Wamba',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.black54,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                SizedBox(height: 5),
                Text(
                  'Smart Farming, Better Harvest',
                  style: TextStyle(
                    color: forest,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),
        ],
      );

  // HOME SERVICE CARD
  Widget _homeServiceCard(
    IconData icon,
    String title,
    String subtitle,
    Color color,
    VoidCallback action,
  ) =>
      Card(
        elevation: 2,
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: action,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                CircleAvatar(
                  radius: 25,
                  backgroundColor: color.withOpacity(0.12),
                  child: Icon(
                    icon,
                    color: color,
                    size: 28,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: forest,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Colors.black54,
                  ),
                ),
              ],
            ),
          ),
        ),
      );

  // ACTION CARD
  Widget _actionCard(
    IconData icon,
    String title,
    String subtitle,
    VoidCallback action,
  ) =>
      Card(
        elevation: 0,
        margin: const EdgeInsets.only(bottom: 10),
        child: ListTile(
          leading: CircleAvatar(
            backgroundColor: const Color(0xFFFFE8D1),
            child: Icon(
              icon,
              color: purple,
            ),
          ),
          title: Text(
            title,
            style: const TextStyle(
              fontWeight: FontWeight.w600,
            ),
          ),
          subtitle: Text(subtitle),
          trailing: const Icon(
            Icons.chevron_right,
            color: orange,
          ),
          onTap: action,
        ),
      );

  // ASK FOR HELP
  Widget _ask() => ListView(
        padding: const EdgeInsets.all(18),
        children: [
          const Text(
            'Send us your farming question',
            style: TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Describe your crop, livestock, equipment or farm problem.',
          ),
          const SizedBox(height: 18),

          TextField(
            controller: nameController,
            decoration: const InputDecoration(
              labelText: 'Your full name',
            ),
          ),

          const SizedBox(height: 12),

          TextField(
            controller: phoneController,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(
              labelText: 'Phone number',
            ),
          ),

          const SizedBox(height: 12),

          TextField(
            controller: questionController,
            minLines: 5,
            maxLines: 8,
            decoration: const InputDecoration(
              labelText: 'Describe your question or problem',
              alignLabelWithHint: true,
            ),
          ),

          const SizedBox(height: 12),

          OutlinedButton.icon(
            onPressed: pickRequestImage,
            icon: const Icon(Icons.add_a_photo),
            label: const Text('Attach Problem Picture'),
          ),

          const SizedBox(height: 8),

          OutlinedButton.icon(
            onPressed: pickRequestVideo,
            icon: const Icon(Icons.video_library),
            label: const Text(
              'Attach Short Video (up to 5 minutes)',
            ),
          ),

          if (selectedRequestVideo != null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                children: [
                  const Icon(
                    Icons.video_file,
                    color: purple,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Video selected: ${selectedRequestVideo!.path.split('/').last}',
                    ),
                  ),
                  IconButton(
                    onPressed: () {
                      setState(() {
                        selectedRequestVideo = null;
                      });
                    },
                    icon: const Icon(Icons.close),
                    tooltip: 'Remove video',
                  ),
                ],
              ),
            ),

          if (selectedRequestImage != null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Image.file(
                selectedRequestImage!,
                height: 180,
                fit: BoxFit.contain,
              ),
            ),

          const SizedBox(height: 18),

          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: orange,
              foregroundColor: Colors.black,
            ),
            onPressed: submitRequest,
            icon: const Icon(Icons.send),
            label: const Text('Submit request'),
          ),

          const SizedBox(height: 10),

          const Text(
            'Your request will be shared with the cooperative. You can track its status and view responses under My Requests.',
            style: TextStyle(
              color: Colors.black54,
              fontSize: 12,
            ),
          ),
        ],
      );

  // MY REQUESTS
  Widget _requests() {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return const Center(
        child: Text('Please sign in to view your requests.'),
      );
    }

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('farmer_requests')
          .where('userId', isEqualTo: user.uid)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState ==
            ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }

        if (snapshot.hasError) {
          return Center(
            child: Text(
              'Unable to load your requests: ${snapshot.error}',
            ),
          );
        }

        final userRequests =
            (snapshot.data?.docs ?? []).toList();

        userRequests.sort((a, b) {
          final aTime = a.data()['createdAt'];
          final bTime = b.data()['createdAt'];

          if (aTime == null || bTime == null) {
            return 0;
          }

          return bTime.compareTo(aTime);
        });

        if (userRequests.isEmpty) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(20),
              child: Text(
                'You have not submitted any requests yet.',
              ),
            ),
          );
        }

        return ListView(
          padding: const EdgeInsets.all(18),
          children: [
            const Text(
              'My requests',
              style: TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 12),

            ...userRequests.map((request) {
              final data = request.data();
              final status = data['status'] ?? 'Pending';
              final response = data['response'] ?? '';

              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,
                    children: [
                      Text(
                        data['question'] ?? '',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),

                      const SizedBox(height: 8),

                      Text(
                        'Phone: ${data['phone'] ?? ''}',
                      ),

                      const SizedBox(height: 6),

                      Text(
                        'Status: $status',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: forest,
                        ),
                      ),

                      if ((data['imageUrl'] ?? '')
                          .toString()
                          .isNotEmpty) ...[
                        const SizedBox(height: 10),
                        Image.network(
                          data['imageUrl'],
                          height: 160,
                          fit: BoxFit.contain,
                          errorBuilder: (
                            context,
                            error,
                            stackTrace,
                          ) {
                            return const Text(
                              'Unable to display attached picture.',
                            );
                          },
                        ),
                      ],

                      if ((data['videoUrl'] ?? '')
                          .toString()
                          .isNotEmpty) ...[
                        const SizedBox(height: 10),
                        const Row(
                          children: [
                            Icon(
                              Icons.video_file,
                              color: forest,
                            ),
                            SizedBox(width: 6),
                            Text('Video attached to this request'),
                          ],
                        ),
                      ],

                      if (response.toString().isNotEmpty) ...[
                        const Divider(height: 20),
                        const Text(
                          'Cooperative response:',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: forest,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(response.toString()),
                      ],
                    ],
                  ),
                ),
              );
            }),
          ],
        );
      },
    );
  }

  // FARMER LEARNING CENTRE
  Widget _learning() {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('learning_lessons')
          .orderBy('createdAt', descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Center(
            child: Text(
              'Unable to load lessons. Please try again.',
            ),
          );
        }

        if (snapshot.connectionState ==
            ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }

        final lessons = snapshot.data?.docs ?? [];

        return ListView(
          padding: const EdgeInsets.all(18),
          children: [
            const Text(
              'Farmer Learning Centre',
              style: TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 8),

            const Text(
              'Practical farming guides and demonstrations from Unique MSP Cooperative Society.',
            ),

            const SizedBox(height: 16),

            if (lessons.isEmpty)
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(18),
                  child: Text(
                    'No lessons have been published yet. Please check again later.',
                  ),
                ),
              ),

            ...lessons.map((lesson) {
              final data = lesson.data();

              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: ListTile(
                  leading: const Icon(
                    Icons.play_circle_outline,
                    color: forest,
                    size: 35,
                  ),
                  title: Text(
                    (data['title'] ?? 'Farming Lesson')
                        .toString(),
                  ),
                  subtitle: Text(
                    (data['description'] ?? '').toString(),
                  ),
                  trailing: const Icon(
                    Icons.chevron_right,
                  ),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) =>
                            LessonViewerScreen(
  title: data['title'] ?? 'Lesson',
  description: data['description'] ?? '',
  mediaUrl: data['mediaUrl'] ?? '',
  mediaType: data['mediaType'] ?? '',
),
                      ),
                    );
                  },
                ),
              );
            }),
          ],
        );
      },
    );
  }

  // PROFILE TAB
  Widget _profile() {
    return ProfileScreen();
  }

  // INFORMATION MESSAGE
  void _info(String text) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(text),
      ),
    );
  }
}

class MarketplaceManagementScreen extends StatefulWidget {
  const MarketplaceManagementScreen({super.key});

  @override
  State<MarketplaceManagementScreen> createState() =>
      _MarketplaceManagementScreenState();
}

class _MarketplaceManagementScreenState
    extends State<MarketplaceManagementScreen> {
  final nameController = TextEditingController();
  final descriptionController = TextEditingController();
  final priceController = TextEditingController();
  final categoryController = TextEditingController();
  final bankController = TextEditingController();
  final accountNameController = TextEditingController();
  final accountNumberController = TextEditingController();

  File? selectedMedia;
  String mediaType = '';
  bool publishing = false;

  Future<void> pickProductImage() async {
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      imageQuality: 75,
      maxWidth: 1200,
    );

    if (picked == null || !mounted) return;

    setState(() {
      selectedMedia = File(picked.path);
      mediaType = 'image';
    });
  }

  Future<void> pickProductVideo() async {
    final picked = await ImagePicker().pickVideo(
      source: ImageSource.gallery,
      maxDuration: const Duration(minutes: 5),
    );

    if (picked == null || !mounted) return;

    setState(() {
      selectedMedia = File(picked.path);
      mediaType = 'video';
    });
  }

  Future<String> uploadProductMedia(File file) async {
    final resourceType = mediaType == 'video' ? 'video' : 'image';

    final uri = Uri.parse(
      'https://api.cloudinary.com/v1_1/p58wssh2/$resourceType/upload',
    );

    final request = http.MultipartRequest('POST', uri)
      ..fields['upload_preset'] = 'agroconnect_farmer_images'
      ..fields['folder'] = 'unique_msp_agroconnect/marketplace'
      ..files.add(
        await http.MultipartFile.fromPath('file', file.path),
      );

    final response = await request.send();
    final responseData = await response.stream.bytesToString();
    final result = jsonDecode(responseData);

    if (response.statusCode == 200 &&
        result['secure_url'] is String) {
      return result['secure_url'];
    }

    throw Exception('Product media upload failed.');
  }

  Future<void> publishProduct() async {
    if (nameController.text.trim().isEmpty ||
        descriptionController.text.trim().isEmpty ||
        priceController.text.trim().isEmpty ||
        categoryController.text.trim().isEmpty ||
        bankController.text.trim().isEmpty ||
        accountNameController.text.trim().isEmpty ||
        accountNumberController.text.trim().isEmpty ||
        selectedMedia == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Complete all product, payment and media fields.',
          ),
        ),
      );
      return;
    }

    final price = double.tryParse(priceController.text.trim());

    if (price == null || price <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Enter a valid product price.'),
        ),
      );
      return;
    }

    setState(() {
      publishing = true;
    });

    try {
      final mediaUrl = await uploadProductMedia(selectedMedia!);

      await FirebaseFirestore.instance
          .collection('marketplace_products')
          .add({
        'name': nameController.text.trim(),
        'description': descriptionController.text.trim(),
        'price': price,
        'category': categoryController.text.trim(),
        'mediaUrl': mediaUrl,
        'mediaType': mediaType,
        'bankName': bankController.text.trim(),
        'accountName': accountNameController.text.trim(),
        'accountNumber': accountNumberController.text.trim(),
        'available': true,
        'createdAt': FieldValue.serverTimestamp(),
        'createdBy': FirebaseAuth.instance.currentUser?.uid ?? '',
      });

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Product published successfully!'),
        ),
      );

      nameController.clear();
      descriptionController.clear();
      priceController.clear();
      categoryController.clear();
      bankController.clear();
      accountNameController.clear();
      accountNumberController.clear();

      setState(() {
        selectedMedia = null;
        mediaType = '';
      });
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Publishing failed: $e'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          publishing = false;
        });
      }
    }
  }

  @override
  void dispose() {
    nameController.dispose();
    descriptionController.dispose();
    priceController.dispose();
    categoryController.dispose();
    bankController.dispose();
    accountNameController.dispose();
    accountNumberController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Manage Marketplace'),
        backgroundColor: forest,
        foregroundColor: Colors.white,
      ),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          const Text(
            'Publish a Product',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: forest,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Add cooperative products for farmers to view and order.',
          ),
          const SizedBox(height: 20),

          TextField(
            controller: nameController,
            decoration: const InputDecoration(
              labelText: 'Product Name',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),

          TextField(
            controller: descriptionController,
            minLines: 3,
            maxLines: 5,
            decoration: const InputDecoration(
              labelText: 'Product Description',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),

          TextField(
            controller: priceController,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Price in Naira (₦)',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),

          TextField(
            controller: categoryController,
            decoration: const InputDecoration(
              labelText: 'Category (e.g. Seeds, Fertilizer, Feed)',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 18),

          OutlinedButton.icon(
            onPressed: pickProductImage,
            icon: const Icon(Icons.add_a_photo),
            label: const Text('Select Product Picture'),
          ),

          OutlinedButton.icon(
            onPressed: pickProductVideo,
            icon: const Icon(Icons.video_library),
            label: const Text('Select Product Video (up to 5 minutes)'),
          ),

          if (selectedMedia != null) ...[
            const SizedBox(height: 12),
            Text(
              'Selected ${mediaType == 'image' ? 'picture' : 'video'}: '
              '${selectedMedia!.path.split('/').last}',
            ),
            if (mediaType == 'image')
              Image.file(
                selectedMedia!,
                height: 180,
                fit: BoxFit.contain,
              ),
            TextButton.icon(
              onPressed: () {
                setState(() {
                  selectedMedia = null;
                  mediaType = '';
                });
              },
              icon: const Icon(Icons.close),
              label: const Text('Remove selected media'),
            ),
          ],

          const SizedBox(height: 24),

          const Text(
            'Payment Account Details',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: forest,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Farmers will see these details when placing an order.',
          ),
          const SizedBox(height: 12),

          TextField(
            controller: bankController,
            decoration: const InputDecoration(
              labelText: 'Bank Name',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),

          TextField(
            controller: accountNameController,
            decoration: const InputDecoration(
              labelText: 'Account Name',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),

          TextField(
            controller: accountNumberController,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Account Number',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 24),

          ElevatedButton.icon(
            onPressed: publishing ? null : publishProduct,
            icon: const Icon(Icons.publish),
            label: Text(
              publishing ? 'Publishing Product...' : 'Publish Product',
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: forest,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.all(16),
            ),
          ),
        ],
      ),
    );
  }
}
class FarmerMarketplaceScreen extends StatefulWidget {
  const FarmerMarketplaceScreen({super.key});

  @override
  State<FarmerMarketplaceScreen> createState() =>
      _FarmerMarketplaceScreenState();
}

class _FarmerMarketplaceScreenState
    extends State<FarmerMarketplaceScreen> {
  final TextEditingController searchController =
      TextEditingController();

  String searchText = '';

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  void showProductDetails(Map<String, dynamic> product) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(25),
        ),
      ),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.all(20),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if ((product['mediaUrl'] ?? '').toString().isNotEmpty)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: Image.network(
                      product['mediaUrl'],
                      height: 230,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stack) =>
                          Container(
                        height: 230,
                        color: Colors.green.shade50,
                        child: const Icon(
                          Icons.agriculture,
                          size: 70,
                          color: Colors.green,
                        ),
                      ),
                    ),
                  ),
                const SizedBox(height: 20),

                Text(
                  product['name'] ?? 'Farm Product',
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF14532D),
                  ),
                ),

                const SizedBox(height: 10),

                Text(
                  '₦${product['price'] ?? 0}',
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFFF28C28),
                  ),
                ),

                const SizedBox(height: 15),

                Text(
                  product['description'] ?? '',
                  style: const TextStyle(
                    fontSize: 16,
                    height: 1.5,
                  ),
                ),

                const SizedBox(height: 15),

                Text(
                  'Category: ${product['category'] ?? 'General'}',
                ),

                const SizedBox(height: 10),

                Row(
                  children: [
                    const Icon(
                      Icons.check_circle,
                      color: Colors.green,
                    ),
                    const SizedBox(width: 8),
                    const Text('Available for order'),
                  ],
                ),

                const SizedBox(height: 25),

                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () {
  Navigator.pop(context);

  Navigator.push(
    this.context,
    MaterialPageRoute(
      builder: (context) =>
          FarmerProductOrderScreen(
        product: product,
      ),
    ),
  );
},
                    icon: const Icon(Icons.shopping_cart),
                    label: const Text('ORDER NOW'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF14532D),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.all(16),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F8F5),

      appBar: AppBar(
        backgroundColor: const Color(0xFF14532D),
        foregroundColor: Colors.white,
        title: const Text(
          'Farm Marketplace',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: 16),
            child: Icon(Icons.shopping_bag_outlined),
          ),
        ],
      ),

      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: const BoxDecoration(
              color: Color(0xFF14532D),
              borderRadius: BorderRadius.vertical(
                bottom: Radius.circular(25),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Everything Your Farm Needs 🌱',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 8),

                const Text(
                  'Quality agricultural products at your fingertips.',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 14,
                  ),
                ),

                const SizedBox(height: 20),

                TextField(
                  controller: searchController,
                  onChanged: (value) {
                    setState(() {
                      searchText = value.toLowerCase();
                    });
                  },
                  decoration: InputDecoration(
                    hintText: 'Search seeds, fertilizers...',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        searchController.clear();
                        setState(() {
                          searchText = '';
                        });
                      },
                    ),
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(15),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ],
            ),
          ),

          const Padding(
            padding: EdgeInsets.fromLTRB(18, 20, 18, 12),
            child: Row(
              children: [
                Text(
                  'Available Products',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF14532D),
                  ),
                ),
                Spacer(),
                Icon(
                  Icons.storefront,
                  color: Color(0xFFF28C28),
                ),
              ],
            ),
          ),

          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('marketplace_products')
                  .where('available', isEqualTo: true)
                  .snapshots(),
builder: (context, snapshot) {
  if (snapshot.connectionState ==
      ConnectionState.waiting) {
    return const Center(
      child: CircularProgressIndicator(),
    );
  }

  
if (snapshot.hasError) {
  return const Center(
    child: Text('Unable to load products.'),
  );
}

final products = snapshot.data?.docs ?? [];

final filteredProducts = products.where((doc) {
  final Map<String, dynamic> product =
      doc.data() as Map<String, dynamic>;

  final name =
      (product['name'] ?? '').toString().toLowerCase();

  final category =
      (product['category'] ?? '').toString().toLowerCase();

  return name.contains(searchText) ||
      category.contains(searchText);
}).toList();

if (filteredProducts.isEmpty) {
  return const Center(
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          Icons.storefront_outlined,
          size: 65,
          color: Colors.grey,
        ),
        SizedBox(height: 15),
        Text(
          'No products available yet.',
          style: TextStyle(fontSize: 16),
        ),
      ],
    ),
  );
}

                return GridView.builder(
                  padding: const EdgeInsets.all(15),
                  gridDelegate:
                      const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 14,
                    mainAxisSpacing: 14,
                    childAspectRatio: 0.68,
                  ),
                  itemCount: filteredProducts.length,

                  itemBuilder: (context, index) {
                    final product =
                        filteredProducts[index].data()
                            as Map<String, dynamic>;

                    return GestureDetector(
                      onTap: () => showProductDetails(product),

                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(18),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.05),
                              blurRadius: 8,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),

                        child: Column(
                          crossAxisAlignment:
                              CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: ClipRRect(
                                borderRadius:
                                    const BorderRadius.vertical(
                                  top: Radius.circular(18),
                                ),
                                child: (product['mediaUrl'] ?? '')
                                        .toString()
                                        .isNotEmpty
                                    ? Image.network(
                                        product['mediaUrl'],
                                        width: double.infinity,
                                        fit: BoxFit.cover,
                                        errorBuilder:
                                            (context, error, stack) =>
                                                Container(
                                          color: Colors.green.shade50,
                                          child: const Icon(
                                            Icons.agriculture,
                                            size: 55,
                                            color: Colors.green,
                                          ),
                                        ),
                                      )
                                    : Container(
                                        color: Colors.green.shade50,
                                        child: const Center(
                                          child: Icon(
                                            Icons.agriculture,
                                            size: 55,
                                            color: Colors.green,
                                          ),
                                        ),
                                      ),
                              ),
                            ),

                            Padding(
                              padding: const EdgeInsets.all(12),
                              child: Column(
                                crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    product['name'] ?? 'Product',
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 15,
                                    ),
                                  ),

                                  const SizedBox(height: 8),

                                  Text(
                                    '₦${product['price'] ?? 0}',
                                    style: const TextStyle(
                                      color: Color(0xFFF28C28),
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),

                                  const SizedBox(height: 8),

                                  Container(
                                    padding: const EdgeInsets
                                        .symmetric(
                                      horizontal: 10,
                                      vertical: 5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.green.shade50,
                                      borderRadius:
                                          BorderRadius.circular(20),
                                    ),
                                    child: const Text(
                                      'Available',
                                      style: TextStyle(
                                        color: Color(0xFF14532D),
                                        fontSize: 11,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
class FarmerProductOrderScreen extends StatefulWidget {
  final Map<String, dynamic> product;

  const FarmerProductOrderScreen({
    super.key,
    required this.product,
  });

  @override
  State<FarmerProductOrderScreen> createState() =>
      _FarmerProductOrderScreenState();
}

class _FarmerProductOrderScreenState
    extends State<FarmerProductOrderScreen> {
  int quantity = 1;
  DateTime orderDate = DateTime.now();
  DateTime deliveryDate =
      DateTime.now().add(const Duration(days: 7));

  final addressController = TextEditingController();
  final phoneController = TextEditingController();

  bool submitting = false;

  final Color forest = const Color(0xFF14532D);
  final Color orange = const Color(0xFFF28C28);

  double get unitPrice {
    return double.tryParse(
          widget.product['price'].toString(),
        ) ??
        0;
  }

  double get totalPrice => unitPrice * quantity;

  String formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }

  Future<void> selectDate(bool isDelivery) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: isDelivery ? deliveryDate : orderDate,
      firstDate: isDelivery ? orderDate : DateTime.now(),
      lastDate: DateTime.now().add(
        const Duration(days: 365),
      ),
    );

    if (picked != null) {
      setState(() {
        if (isDelivery) {
          deliveryDate = picked;
        } else {
          orderDate = picked;

          if (deliveryDate.isBefore(orderDate)) {
            deliveryDate =
                orderDate.add(const Duration(days: 1));
          }
        }
      });
    }
  }

  Future<void> submitOrder() async {
    if (addressController.text.trim().isEmpty ||
        phoneController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Please enter your delivery address and phone number.',
          ),
        ),
      );
      return;
    }

    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please login before placing an order.'),
        ),
      );
      return;
    }

    setState(() {
      submitting = true;
    });

    try {
      final userSnapshot = await FirebaseFirestore.instance
    .collection('users')
    .doc(user.uid)
    .get();

final userData = userSnapshot.data() ?? {};

final customerName =
    userData['fullName'] ?? user.displayName ?? 'Customer';

final customerEmail = user.email ?? '';
      final order = {
        'productId': widget.product['id'] ?? '',
        'productName': widget.product['name'] ?? '',
        'productImage': widget.product['mediaUrl'] ?? '',
        'unitPrice': unitPrice,
        'quantity': quantity,
        'totalPrice': totalPrice,
        'orderDate': Timestamp.fromDate(orderDate),
        'expectedDeliveryDate':
            Timestamp.fromDate(deliveryDate),
        'deliveryAddress': addressController.text.trim(),
        'phone': phoneController.text.trim(),
        'buyerId': user.uid,
        'sellerBankName': widget.product['bankName'] ?? '',
        'sellerAccountName':
            widget.product['accountName'] ?? '',
        'sellerAccountNumber':
            widget.product['accountNumber'] ?? '',
                'status': 'Pending Payment',
        'paymentStatus': 'Pending',
        'customerName': customerName,
        'customerEmail': customerEmail,
        'createdAt': FieldValue.serverTimestamp(),
      };

      await FirebaseFirestore.instance
          .collection('marketplace_orders')
          .add(order);

      if (!mounted) return;

      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) {
          return AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            title: const Row(
              children: [
                Icon(
                  Icons.check_circle,
                  color: Colors.green,
                  size: 30,
                ),
                SizedBox(width: 10),
                Text('Order Submitted'),
              ],
            ),
            content: const Text(
              'Your order has been submitted successfully. '
              'Please proceed to payment. Your order is '
              'currently Pending Payment.',
            ),
            actions: [
              ElevatedButton(
                onPressed: () {
                  Navigator.pop(dialogContext);
                  Navigator.pop(context);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: forest,
                  foregroundColor: Colors.white,
                ),
                child: const Text('Done'),
              ),
            ],
          );
        },
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Order submission failed: $e'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          submitting = false;
        });
      }
    }
  }

  @override
  void dispose() {
    addressController.dispose();
    phoneController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F8F5),
      appBar: AppBar(
        backgroundColor: forest,
        foregroundColor: Colors.white,
        title: const Text('Place Your Order'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
              child: Padding(
                padding: const EdgeInsets.all(15),
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.network(
                        widget.product['mediaUrl'] ?? '',
                        width: 90,
                        height: 90,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stack) =>
                            Container(
                          width: 90,
                          height: 90,
                          color: Colors.green.shade50,
                          child: Icon(
                            Icons.agriculture,
                            size: 40,
                            color: forest,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 15),
                    Expanded(
                      child: Column(
                        crossAxisAlignment:
                            CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.product['name'] ?? 'Product',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            '₦${unitPrice.toStringAsFixed(2)}',
                            style: TextStyle(
                              color: orange,
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const Text('Price per unit'),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 22),

            const Text(
              'Order Quantity',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 17,
              ),
            ),

            const SizedBox(height: 12),

            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  mainAxisAlignment:
                      MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(
                      onPressed: quantity > 1
                          ? () {
                              setState(() {
                                quantity--;
                              });
                            }
                          : null,
                      icon: const Icon(Icons.remove_circle),
                      color: forest,
                    ),
                    Text(
                      '$quantity',
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    IconButton(
                      onPressed: () {
                        setState(() {
                          quantity++;
                        });
                      },
                      icon: const Icon(Icons.add_circle),
                      color: orange,
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 22),

            const Text(
              'Order Schedule',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 17,
              ),
            ),

            const SizedBox(height: 12),

            Card(
              child: ListTile(
                leading: Icon(Icons.calendar_today, color: forest),
                title: const Text('Order Date'),
                subtitle: Text(formatDate(orderDate)),
                trailing: const Icon(Icons.edit_calendar),
                onTap: () => selectDate(false),
              ),
            ),

            Card(
              child: ListTile(
                leading: Icon(Icons.local_shipping, color: orange),
                title: const Text('Expected Delivery Date'),
                subtitle: Text(formatDate(deliveryDate)),
                trailing: const Icon(Icons.edit_calendar),
                onTap: () => selectDate(true),
              ),
            ),

            const SizedBox(height: 22),

            const Text(
              'Delivery Information',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 17,
              ),
            ),

            const SizedBox(height: 12),

            TextField(
              controller: phoneController,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'Contact Phone Number',
                prefixIcon: Icon(Icons.phone),
                border: OutlineInputBorder(),
                filled: true,
                fillColor: Colors.white,
              ),
            ),

            const SizedBox(height: 15),

            TextField(
              controller: addressController,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Delivery Address',
                hintText: 'Enter your village, community and address',
                prefixIcon: Icon(Icons.location_on),
                border: OutlineInputBorder(),
                filled: true,
                fillColor: Colors.white,
              ),
            ),

            const SizedBox(height: 25),

            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: forest,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Order Summary',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    '$quantity × ₦${unitPrice.toStringAsFixed(2)}',
                    style: const TextStyle(
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Divider(color: Colors.white30),
                  const Text(
                    'TOTAL AMOUNT',
                    style: TextStyle(
                      color: Colors.white70,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '₦${totalPrice.toStringAsFixed(2)}',
                    style: TextStyle(
                      color: orange,
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 25),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: submitting ? null : submitOrder,
                icon: const Icon(Icons.shopping_cart_checkout),
                label: Text(
                  submitting ? 'Submitting Order...' : 'SUBMIT ORDER',
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: orange,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.all(18),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(15),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 15),

            const Center(
              child: Text(
                'Payment will be verified by Unique MSP Admin.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.black54),
              ),
            ),

            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
} 



class MyMarketplaceOrdersScreen extends StatelessWidget {
  const MyMarketplaceOrdersScreen({super.key});

  Future<String> uploadPaymentEvidence(File imageFile) async {
    final uri = Uri.parse(
      'https://api.cloudinary.com/v1_1/p58wssh2/image/upload',
    );

    final request = http.MultipartRequest('POST', uri);

    request.fields['upload_preset'] =
        'agroconnect_farmer_images';

    request.files.add(
      await http.MultipartFile.fromPath(
        'file',
        imageFile.path,
      ),
    );

    final response = await request.send();
    final responseBody = await response.stream.bytesToString();

    if (response.statusCode != 200) {
      throw Exception('Cloudinary upload failed: $responseBody');
    }

    final result = jsonDecode(responseBody);

    final imageUrl = result['secure_url'];

    if (imageUrl == null) {
      throw Exception('Cloudinary did not return an image URL.');
    }

    return imageUrl.toString();
  }

  Future<void> submitPaymentReference(
    BuildContext context,
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
  ) async {
    final controller = TextEditingController();
    File? selectedEvidence;

    await showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            return AlertDialog(
              title: const Text('Submit Payment'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: controller,
                      decoration: const InputDecoration(
                        labelText: 'Payment Reference',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 15),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        icon: const Icon(Icons.upload_file),
                        label: Text(
                          selectedEvidence == null
                              ? 'Upload Payment Evidence'
                              : 'Evidence Image Selected',
                        ),
                        onPressed: () async {
                          final picker = ImagePicker();

                          final pickedFile = await picker.pickImage(
                            source: ImageSource.gallery,
                            imageQuality: 70,
                            maxWidth: 1200,
                          );

                          if (pickedFile != null) {
                            setDialogState(() {
                              selectedEvidence =
                                  File(pickedFile.path);
                            });
                          }
                        },
                      ),
                    ),
                    if (selectedEvidence != null)
                      const Text(
                        'Payment evidence is ready for upload.',
                        style: TextStyle(color: Colors.green),
                      ),
                    const SizedBox(height: 8),
                    const Text(
                      'Please upload your bank transfer receipt '
                      'or payment screenshot.',
                      style: TextStyle(fontSize: 12),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(dialogContext);
                  },
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: forest,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () async {
                    final reference = controller.text.trim();

                    if (reference.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Please enter your payment reference.',
                          ),
                        ),
                      );
                      return;
                    }

                    if (selectedEvidence == null) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Please upload payment evidence.',
                          ),
                        ),
                      );
                      return;
                    }

                    try {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Uploading payment evidence...',
                          ),
                        ),
                      );

                      final evidenceUrl =
                          await uploadPaymentEvidence(
                        selectedEvidence!,
                      );

                      await FirebaseFirestore.instance
                          .collection('marketplace_orders')
                          .doc(doc.id)
                          .update({
                        'paymentEvidenceUrl': evidenceUrl,
                        'paymentReference': reference,
                        'paymentStatus':
                            'Submitted for Verification',
                        'paymentSubmittedAt':
                            FieldValue.serverTimestamp(),
                      });

                      if (!context.mounted) return;

                      Navigator.pop(dialogContext);

                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Payment reference and evidence submitted successfully.',
                          ),
                        ),
                      );
                    } catch (e) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            'Payment submission failed: $e',
                          ),
                        ),
                      );
                    }
                  },
                  child: const Text('Submit Payment'),
                ),
              ],
            );
          },
        );
      },
    );

    controller.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return const Scaffold(
        body: Center(
          child: Text('Please login to view your orders.'),
        ),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF6F8F5),
      appBar: AppBar(
        title: const Text('My Marketplace Orders'),
        backgroundColor: forest,
        foregroundColor: Colors.white,
      ),
      body: StreamBuilder<
          DocumentSnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('app_settings')
            .doc('marketplace_payment')
            .snapshots(),
        builder: (context, walletSnapshot) {
          final wallet =
              walletSnapshot.data?.data() ?? {};

          final bankName =
              wallet['bankName'] ?? '';
          final accountName =
              wallet['accountName'] ?? '';
          final accountNumber =
              wallet['accountNumber'] ?? '';

          return StreamBuilder<
              QuerySnapshot<Map<String, dynamic>>>(
            stream: FirebaseFirestore.instance
                .collection('marketplace_orders')
                .where('buyerId', isEqualTo: user.uid)
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState ==
                  ConnectionState.waiting) {
                return const Center(
                  child: CircularProgressIndicator(),
                );
              }

              if (snapshot.hasError) {
                return Center(
                  child: Text(
                    'Error loading orders: ${snapshot.error}',
                  ),
                );
              }

              final orders = snapshot.data?.docs ?? [];

              orders.sort((a, b) {
                final dateA = a.data()['createdAt'];
                final dateB = b.data()['createdAt'];

                if (dateA is Timestamp &&
                    dateB is Timestamp) {
                  return dateB.compareTo(dateA);
                }

                return 0;
              });

              if (orders.isEmpty) {
                return const Center(
                  child: Text(
                    'You have not placed any marketplace orders yet.',
                  ),
                );
              }

              return ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: orders.length,
                itemBuilder: (context, index) {
                  final doc = orders[index];
                  final order = doc.data();

                  final productName =
                      order['productName'] ?? 'Product';
                  final quantity =
                      order['quantity'] ?? 1;
                  final total =
                      (order['totalPrice'] ?? 0).toString();

                  final paymentStatus =
                      order['paymentStatus'] ?? 'Pending';
                  final orderStatus =
                      order['status'] ?? 'Pending Payment';

                  return Card(
                    elevation: 2,
                    margin: const EdgeInsets.only(
                      bottom: 16,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment:
                            CrossAxisAlignment.start,
                        children: [
                          Text(
                            productName.toString(),
                            style: const TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.bold,
                              color: forest,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text('Order ID: ${doc.id}'),
                          Text('Quantity: $quantity'),
                          Text('Total Amount: ₦$total'),
                          const Divider(height: 25),

                          Text(
                            'Payment Status: $paymentStatus',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text('Order Status: $orderStatus'),
                          const SizedBox(height: 15),

                          if (paymentStatus == 'Pending' ||
                              paymentStatus == 'Rejected') ...[
                            const Text(
                              'Unique MSP Cooperative Wallet',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                                color: forest,
                              ),
                            ),
                            const SizedBox(height: 8),

                            if (walletSnapshot.hasError)
                              const Text(
                                'Unable to load cooperative bank details.',
                              )
                            else if (bankName.toString().isEmpty ||
                                accountNumber.toString().isEmpty)
                              const Text(
                                'Cooperative bank details have not '
                                'been added by the administrator yet.',
                              )
                            else ...[
                              Text('Bank: $bankName'),
                              Text('Account Name: $accountName'),
                              Text('Account Number: $accountNumber'),

                              const SizedBox(height: 10),

                              SizedBox(
                                width: double.infinity,
                                child: OutlinedButton.icon(
                                  onPressed: () async {
                                    await Clipboard.setData(
                                      ClipboardData(
                                        text: accountNumber.toString(),
                                      ),
                                    );

                                    if (!context.mounted) return;

                                    ScaffoldMessenger.of(context)
                                        .showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                          'Account number copied.',
                                        ),
                                      ),
                                    );
                                  },
                                  icon: const Icon(Icons.copy),
                                  label: const Text(
                                    'Copy Account Number',
                                  ),
                                ),
                              ),
                            ],

                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: forest,
                                  foregroundColor: Colors.white,
                                ),
                                onPressed: () =>
                                    submitPaymentReference(
                                  context,
                                  doc,
                                ),
                                child: const Text(
                                  'I HAVE PAID - SUBMIT EVIDENCE',
                                ),
                              ),
                            ),
                          ],

                          if (paymentStatus ==
                              'Submitted for Verification') ...[
                            const Text(
                              'Your payment is awaiting admin verification.',
                              style: TextStyle(
                                color: Colors.orange,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            if (order['paymentReference'] != null)
                              Text(
                                'Payment Reference: '
                                '${order['paymentReference']}',
                              ),
                            if (order['paymentEvidenceUrl'] != null)
                              TextButton.icon(
                                onPressed: () async {
                                  final url = Uri.parse(
                                    order['paymentEvidenceUrl']
                                        .toString(),
                                  );

                                  await launchUrl(
                                    url,
                                    mode: LaunchMode.externalApplication,
                                  );
                                },
                                icon: const Icon(Icons.receipt_long),
                                label: const Text(
                                  'View Submitted Payment Evidence',
                                ),
                              ),
                          ],

                          if (paymentStatus == 'Rejected') ...[
                            const Text(
                              'Your payment was rejected. '
                              'Please check your payment details '
                              'and submit again.',
                              style: TextStyle(color: Colors.red),
                            ),
                          ],

                          const SizedBox(height: 10),

                          if (paymentStatus == 'Approved') ...[
                            const Text(
                              'Payment confirmed. Your order is being processed.',
                              style: TextStyle(
                                color: Colors.green,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 12),

                            Row(
                              children: [
                                Expanded(
                                  child: ElevatedButton.icon(
                                    onPressed: () {
                                      downloadMarketplaceReceiptPdf(
                                        context,
                                        order,
                                        doc.id,
                                      );
                                    },
                                    icon: const Icon(
                                      Icons.picture_as_pdf,
                                    ),
                                    label: const Text(
                                      'Download PDF',
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: ElevatedButton.icon(
                                    onPressed: () {
                                      downloadMarketplaceReceiptImage(
                                        context,
                                        order,
                                        doc.id,
                                      );
                                    },
                                    icon: const Icon(Icons.image),
                                    label: const Text(
                                      'Download Image',
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}


class AdminMarketplaceOrdersScreen extends StatelessWidget {
  const AdminMarketplaceOrdersScreen({super.key});

  Future<void> approvePayment(
    BuildContext context,
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) async {
    final order = doc.data();

    if (order == null ||
        order['paymentStatus'] != 'Submitted for Verification') {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'This order has no submitted payment to verify.',
          ),
        ),
      );
      return;
    }

    if ((order['paymentEvidenceUrl'] ?? '')
        .toString()
        .isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Payment evidence is missing. Please verify the payment first.',
          ),
        ),
      );
      return;
    }

    try {
      await doc.reference.update({
        'paymentStatus': 'Approved',
        'status': 'Order Confirmed',
        'paymentApprovedAt': FieldValue.serverTimestamp(),
        'paymentApprovedBy':
            FirebaseAuth.instance.currentUser?.uid,
      });

      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Payment approved successfully. Farmer can now download receipt.',
          ),
        ),
      );
    } catch (e) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to approve payment: $e'),
        ),
      );
    }
  }

  Future<void> rejectPayment(
    BuildContext context,
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) async {
    final order = doc.data();

    if (order == null ||
        order['paymentStatus'] != 'Submitted for Verification') {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Only submitted payments can be rejected.',
          ),
        ),
      );
      return;
    }

    try {
      await doc.reference.update({
        'paymentStatus': 'Rejected',
        'status': 'Payment Rejected',
        'paymentRejectedAt': FieldValue.serverTimestamp(),
        'paymentRejectedBy':
            FirebaseAuth.instance.currentUser?.uid,
      });

      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Payment rejected. Farmer can submit again.',
          ),
        ),
      );
    } catch (e) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to reject payment: $e'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F8F5),
      appBar: AppBar(
        title: const Text('Marketplace Orders & Payments'),
        backgroundColor: forest,
        foregroundColor: Colors.white,
      ),
      body: StreamBuilder<
          QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('marketplace_orders')
            .orderBy('createdAt', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState ==
              ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          if (snapshot.hasError) {
            return Center(
              child: Text(
                'Error loading orders: ${snapshot.error}',
              ),
            );
          }

          if (!snapshot.hasData ||
              snapshot.data!.docs.isEmpty) {
            return const Center(
              child: Text('No marketplace orders yet.'),
            );
          }

          final orders = snapshot.data!.docs;

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: orders.length,
            itemBuilder: (context, index) {
              final doc = orders[index];
              final order = doc.data();

              final productName =
                  order['productName'] ?? 'Product';
              final customerName =
                  order['customerName'] ?? 'Customer';
              final customerPhone =
                  order['phone'] ?? 'Not provided';
              final total =
                  (order['totalPrice'] ?? 0).toString();
              final quantity =
                  order['quantity'] ?? 1;
              final paymentStatus =
                  order['paymentStatus'] ?? 'Pending';
              final orderStatus =
                  order['status'] ?? 'Pending Payment';
              final paymentReference =
                  order['paymentReference'] ?? '';
              final evidenceUrl =
                  order['paymentEvidenceUrl'] ?? '';

              final submitted =
                  paymentStatus ==
                    'Submitted for Verification';

              return Card(
                elevation: 2,
                margin: const EdgeInsets.only(
                  bottom: 14,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,
                    children: [
                      Text(
                        productName.toString(),
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: forest,
                        ),
                      ),
                      const SizedBox(height: 8),

                      Text('Customer: $customerName'),
                      Text('Phone: $customerPhone'),
                      Text('Order ID: ${doc.id}'),
                      Text('Quantity: $quantity'),
                      Text('Amount: ₦$total'),
                      Text('Order Status: $orderStatus'),

                      const Divider(height: 25),

                      Text(
                        'Payment Status: $paymentStatus',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: paymentStatus == 'Approved'
                              ? Colors.green
                              : paymentStatus == 'Rejected'
                                  ? Colors.red
                                  : Colors.orange,
                        ),
                      ),

                      const SizedBox(height: 12),

                      if (paymentReference
                          .toString()
                          .isNotEmpty) ...[
                        const Text(
                          'Payment Reference:',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SelectableText(
                          paymentReference.toString(),
                        ),
                        const SizedBox(height: 10),
                      ],

                      if (evidenceUrl
                          .toString()
                          .isNotEmpty) ...[
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            icon: const Icon(
                              Icons.receipt_long,
                            ),
                            label: const Text(
                              'View Payment Evidence',
                            ),
                            onPressed: () async {
                              final uri = Uri.tryParse(
                                evidenceUrl.toString(),
                              );

                              if (uri == null ||
                                  !uri.hasScheme) {
                                ScaffoldMessenger.of(context)
                                    .showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Invalid payment evidence URL.',
                                    ),
                                  ),
                                );
                                return;
                              }

                              await launchUrl(
                                uri,
                                mode: LaunchMode.externalApplication,
                              );
                            },
                          ),
                        ),
                      ] else ...[
                        const Text(
                          'No payment evidence uploaded yet.',
                          style: TextStyle(
                            color: Colors.black54,
                          ),
                        ),
                      ],

                      const SizedBox(height: 12),

                      if (submitted) ...[
                        const Text(
                          'Payment submitted. Please verify the reference and evidence before making a decision.',
                          style: TextStyle(
                            color: Colors.orange,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 12),

                        Row(
                          children: [
                            Expanded(
                              child: ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: forest,
                                  foregroundColor: Colors.white,
                                ),
                                onPressed: () =>
                                    approvePayment(
                                  context,
                                  doc,
                                ),
                                child: const Text(
                                  'Approve Payment',
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: OutlinedButton(
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: Colors.red,
                                ),
                                onPressed: () =>
                                    rejectPayment(
                                  context,
                                  doc,
                                ),
                                child: const Text(
                                  'Reject Payment',
                                ),
                              ),
                            ),
                          ],
                        ),
                      ] else if (paymentStatus == 'Approved') ...[
                        const Text(
                          'Payment approved.',
                          style: TextStyle(
                            color: Colors.green,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ] else if (paymentStatus == 'Rejected') ...[
                        const Text(
                          'Payment rejected. Awaiting farmer resubmission.',
                          style: TextStyle(
                            color: Colors.red,
                          ),
                        ),
                      ] else ...[
                        const Text(
                          'Awaiting farmer payment submission. Approval is disabled until evidence is submitted.',
                          style: TextStyle(
                            color: Colors.black54,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final name = TextEditingController();
  final state = TextEditingController();
  final lga = TextEditingController();
  final ward = TextEditingController();
  final community = TextEditingController();
  final address = TextEditingController();
  final phone = TextEditingController();
  String country = 'Nigeria';
  String? profileImageBase64;
  bool loading = true;
  bool saving = false;
  bool pickingImage = false;

  @override
  void initState() {
    super.initState();
    loadProfile();
  }

  @override
  void dispose() {
    name.dispose();
    state.dispose();
    lga.dispose();
    ward.dispose();
    community.dispose();
    address.dispose();
    phone.dispose();
    super.dispose();
  }

  Future<void> loadProfile() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;

      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();

      final data = doc.data();

      if (data != null) {
        name.text = data['fullName'] ?? user.displayName ?? '';
        country = data['country'] ?? 'Nigeria';
        state.text = data['state'] ?? '';
        lga.text = data['lga'] ?? '';
        ward.text = data['ward'] ?? '';
        community.text = data['community'] ?? '';
        address.text = data['address'] ?? '';
        phone.text = data['phone'] ?? '';
        profileImageBase64 = data['profileImage'];
      } else {
        name.text = user.displayName ?? '';
        phone.text = user.phoneNumber ?? '';
      }
      
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not load profile: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> pickProfilePicture() async {
    try {
      setState(() => pickingImage = true);

      final picker = ImagePicker();
      final pickedFile = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 400,
        maxHeight: 400,
        imageQuality: 50,
      );

      if (pickedFile == null) return;

      final bytes = await pickedFile.readAsBytes();

      if (bytes.length > 180 * 1024) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Picture is too large. Please choose another picture.'),
            ),
          );
        }
        return;
      }

      if (mounted) {
        setState(() {
          profileImageBase64 = base64Encode(bytes);
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not select picture: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => pickingImage = false);
    }
  }

  Future<void> saveProfile() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    setState(() => saving = true);

    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .set({
        'fullName': name.text.trim(),
        'country': country,
        'state': state.text.trim(),
        'lga': lga.text.trim(),
        'ward': ward.text.trim(),
        'community': community.text.trim(),
        'address': address.text.trim(),
        'phone': phone.text.trim(),
        'profileImage': profileImageBase64,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profile saved successfully')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Profile save failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Widget field(String label, TextEditingController controller) {
  return Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: TextField(
      controller: controller,
      decoration: InputDecoration(
        labelText: label,
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 18,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: forest, width: 2),
        ),
      ),
    ),
  );
  }

  @override
  Widget build(BuildContext context) {
    ImageProvider? picture;

    if (profileImageBase64 != null &&
        profileImageBase64!.isNotEmpty) {
      try {
        picture = MemoryImage(base64Decode(profileImageBase64!));
      } catch (_) {
        picture = null;
      }
    }

    return Scaffold(
      appBar: AppBar(
  title: const Text('My Profile'),
  backgroundColor: forest,
  foregroundColor: Colors.white,
  elevation: 0,
),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : Container(
    decoration: const BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color(0xFFF1F8E9),
          Color(0xFFF6F8F5),
        ],
      ),
    ),
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Card(
  color: Colors.white,
  elevation: 3,
  shape: RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(20),
  ),
  child: Padding(
    padding: const EdgeInsets.all(20),
    child: Column(
      children: [
        Center(
                  child: GestureDetector(
  onTap: () {
    if (picture != null) {
      showDialog(
        context: context,
        builder: (context) => Dialog(
          backgroundColor: Colors.transparent,
          child: GestureDetector(
            onTap: () => Navigator.pop(context),
            child: InteractiveViewer(
              child: CircleAvatar(
                radius: 150,
                backgroundImage: picture,
              ),
            ),
          ),
        ),
      );
    }
  },
    child: CircleAvatar(
    radius: 55,
    backgroundImage: picture,
    child: picture == null
        ? const Icon(Icons.person, size: 55)
        : null,
  ),
),
),
Text(
  name.text,
  style: const TextStyle(
    fontSize: 20,
    fontWeight: FontWeight.bold,
    color: forest,
  ),
),
const SizedBox(height: 5),
          const Text(
  'Unique MSP Cooperative Member',
  style: TextStyle(
    color: Colors.grey,
    fontSize: 13,
  ),
),
                const SizedBox(height: 12),
                Center(
                  child: OutlinedButton.icon(
                    onPressed: pickingImage ? null : pickProfilePicture,
                    icon: const Icon(Icons.photo_library),
                    label: Text(
                      pickingImage ? 'Selecting picture...' : 'Choose Profile Picture',
                    ),
                  ),
                ),
                ],
    ),
  ),
),
                const SizedBox(height: 20),
                field('Full Name', name),
                DropdownButtonFormField<String>(
  value: country,
  decoration: InputDecoration(
  labelText: 'Country',
  filled: true,
  fillColor: Colors.white,
  contentPadding: const EdgeInsets.symmetric(
    horizontal: 16,
    vertical: 18,
  ),
  border: OutlineInputBorder(
    borderRadius: BorderRadius.circular(14),
    borderSide: BorderSide(color: Colors.grey.shade300),
  ),
  enabledBorder: OutlineInputBorder(
    borderRadius: BorderRadius.circular(14),
    borderSide: BorderSide(color: Colors.grey.shade300),
  ),
  focusedBorder: OutlineInputBorder(
    borderRadius: BorderRadius.circular(14),
    borderSide: const BorderSide(color: forest, width: 2),
  ),
),
  items: const [
    DropdownMenuItem(value: 'Nigeria', child: Text('Nigeria')),
    DropdownMenuItem(value: 'Ghana', child: Text('Ghana')),
    DropdownMenuItem(value: 'Cameroon', child: Text('Cameroon')),
    DropdownMenuItem(value: 'Niger', child: Text('Niger')),
    DropdownMenuItem(value: 'Chad', child: Text('Chad')),
    DropdownMenuItem(value: 'Other', child: Text('Other')),
  ],
  onChanged: (value) {
    if (value != null) {
      setState(() {
        country = value;
      });
    }
  },
),
                const SizedBox(height: 14),
                field('State', state),
                field('Local Government Area (LGA)', lga),
                field('Ward', ward),
                field('Community / Village', community),
                field('Residential Address', address),
                field('Phone Number', phone),
                const SizedBox(height: 10),
                SizedBox(
  width: double.infinity,
  height: 52,
  child: ElevatedButton.icon(
    style: ElevatedButton.styleFrom(
      backgroundColor: forest,
      foregroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
      ),
    ),
    onPressed: saving ? null : saveProfile,
    icon: const Icon(Icons.save),
    label: Text(saving ? 'Saving...' : 'Save Profile'),
  ),
),
                  const SizedBox(height: 20),
        Card(
  color: Colors.white,
  elevation: 3,
  shape: RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(18),
  ),
  child: Padding(
    padding: const EdgeInsets.all(18),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Social & Community',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: forest,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Connect with Unique MSP Cooperative Society.',
        ),
        const SizedBox(height: 16),

        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF1877F2),
              foregroundColor: Colors.white,
            ),
            icon: const Icon(Icons.facebook),
            label: const Text('Visit Us on Facebook'),
            onPressed: () async {
              final uri = Uri.parse(
                'https://www.facebook.com/profile.php?id=61573242241581',
              );
              await launchUrl(
                uri,
                mode: LaunchMode.externalApplication,
              );
            },
          ),
        ),

        const SizedBox(height: 10),

        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF25D366),
              foregroundColor: Colors.white,
            ),
            icon: const Icon(Icons.chat),
            label: const Text('Join Our WhatsApp Community'),
            onPressed: () async {
              final uri = Uri.parse(
                'https://chat.whatsapp.com/Eea4uY1VjpJFwCDtiCEXyt?s=cl&p=a&iam=2',
              );
              await launchUrl(
                uri,
                mode: LaunchMode.externalApplication,
              );
            },
          ),
        ),
      ],
    ),
  ),
),
const SizedBox(height: 20),

SizedBox(
  width: double.infinity,
  height: 52,
  child: ElevatedButton.icon(
    style: ElevatedButton.styleFrom(
      backgroundColor: Colors.red.shade700,
      foregroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
      ),
    ),
    onPressed: () async {
      await FirebaseAuth.instance.signOut();
    },
    icon: const Icon(Icons.logout),
    label: const Text('Logout'),
  ),
),
                      ],
            ),
          ),
    );
  }
}
class AdminDashboard extends StatelessWidget {
  const AdminDashboard({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
  title: const Text(
    'Administrator Dashboard',
    style: TextStyle(
      color: Colors.white,
      fontWeight: FontWeight.bold,
    ),
  ),
  backgroundColor: forest,
  foregroundColor: Colors.white,
  elevation: 0,
  actions: [
    IconButton(
      tooltip: 'Logout',
      icon: const Icon(Icons.logout),
      onPressed: () => FirebaseAuth.instance.signOut(),
    ),
  ],
),
      body: ListView(
        padding: const EdgeInsets.all(18),
children: [
  Container(
    width: double.infinity,
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      color: forest,
      borderRadius: BorderRadius.circular(18),
    ),
    child: const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Unique MSP AgroConnect',
          style: TextStyle(
            fontSize: 21,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        SizedBox(height: 8),
        Text(
          'Administration Dashboard',
          style: TextStyle(
            fontSize: 15,
            color: Colors.white70,
          ),
        ),
        SizedBox(height: 8),
        Text(
          'Manage cooperative members, farmers and support activities.',
          style: TextStyle(color: Colors.white),
        ),
      ],
    ),
  ),
  const SizedBox(height: 20),

          Card(
  elevation: 2,
  color: Colors.white,
  shape: RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(16),
  ),
  child: ListTile(
    contentPadding: const EdgeInsets.symmetric(
      horizontal: 18,
      vertical: 10,
    ),
    onTap: () {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => const PendingMembersScreen(),
        ),
      );
    },
    leading: const CircleAvatar(
      backgroundColor: Color(0xFFE8F5E9),
      child: Icon(Icons.verified_user, color: forest),
    ),
    title: const Text(
      'Approve Cooperative Members',
      style: TextStyle(fontWeight: FontWeight.bold),
    ),
    subtitle: const Text('Review pending member registrations'),
    trailing: const Icon(Icons.chevron_right, color: forest),
  ),
),

          Card(
  elevation: 2,
  color: Colors.white,
  shape: RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(16),
  ),
  child: ListTile(
    contentPadding: const EdgeInsets.symmetric(
      horizontal: 18,
      vertical: 10,
    ),
    onTap: () {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => const RegisteredUsersScreen(),
        ),
      );
    },
    leading: const CircleAvatar(
      backgroundColor: Color(0xFFFFF3E0),
      child: Icon(Icons.people, color: orange),
    ),
    title: const Text(
      'Registered Farmers and Members',
      style: TextStyle(fontWeight: FontWeight.bold),
    ),
    subtitle: const Text('View user accounts'),
    trailing: const Icon(Icons.chevron_right, color: forest),
  ),
),
          Card(
  elevation: 2,
  color: Colors.white,
  shape: RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(16),
  ),
  child: ListTile(
    contentPadding: const EdgeInsets.symmetric(
      horizontal: 18,
      vertical: 10,
    ),
    onTap: () {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => const FarmerRequestsScreen(),
        ),
      );
    },
    leading: const CircleAvatar(
      backgroundColor: Color(0xFFF3E5F5),
      child: Icon(Icons.question_answer, color: purple),
    ),
    title: const Text(
      'Farmer Requests',
      style: TextStyle(fontWeight: FontWeight.bold),
    ),
    subtitle: const Text('View and respond to farming questions'),
    trailing: const Icon(Icons.chevron_right, color: forest),
  ),
),
          Card(
  elevation: 2,
  color: Colors.white,
  shape: RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(16),
  ),
  child: ListTile(
    contentPadding: const EdgeInsets.symmetric(
      horizontal: 18,
      vertical: 10,
    ),
    onTap: () {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => const CooperativeAnnouncementsScreen(),
        ),
      );
    },
    leading: const CircleAvatar(
      backgroundColor: Color(0xFFE8F5E9),
      child: Icon(Icons.campaign, color: forest),
    ),
    title: const Text(
      'Cooperative Announcements',
      style: TextStyle(fontWeight: FontWeight.bold),
    ),
    subtitle: const Text('Publish important information for farmers'),
    trailing: const Icon(Icons.chevron_right, color: forest),
  ),
),
        
Card(
  elevation: 2,
  color: Colors.white,
  shape: RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(16),
  ),
  child: ListTile(
    contentPadding: const EdgeInsets.symmetric(
      horizontal: 18,
      vertical: 10,
    ),
    onTap: () {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => const LearningManagementScreen(),
        ),
      );
    },
    leading: const CircleAvatar(
      backgroundColor: Color(0xFFE8F5E9),
      child: Icon(Icons.video_library, color: forest),
    ),
    title: const Text(
      'Manage Learning Centre',
      style: TextStyle(fontWeight: FontWeight.bold),
    ),
    subtitle: const Text(
      'Upload and publish farming lessons and demonstrations',
    ),
    trailing: const Icon(Icons.chevron_right, color: forest),
  ),
),
  Card(
  child: ListTile(
    leading: const Icon(Icons.storefront, color: orange),
    title: const Text('Manage Marketplace'),
    subtitle: const Text('Upload and manage cooperative products'),
    trailing: const Icon(Icons.chevron_right),
    onTap: () {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => const MarketplaceManagementScreen(),
        ),
      );
    },
  ),
),
  
Card(
  elevation: 2,
  color: Colors.white,
  shape: RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(16),
  ),
  child: ListTile(
    contentPadding: const EdgeInsets.symmetric(
      horizontal: 18,
      vertical: 10,
    ),
    onTap: () {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => const AdminMarketplaceOrdersScreen(),
        ),
      );
    },
    leading: const CircleAvatar(
      backgroundColor: Color(0xFFFFF3E0),
      child: Icon(Icons.payment, color: orange),
    ),
    title: const Text(
      'Marketplace Orders & Payments',
      style: TextStyle(fontWeight: FontWeight.bold),
    ),
    subtitle: const Text(
      'Verify payments and manage customer orders',
    ),
    trailing: const Icon(Icons.chevron_right, color: forest),
  ),
),
  
          ],
      ),
    );
  }
}
class RegisteredUsersScreen extends StatelessWidget {
  const RegisteredUsersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
  title: const Text(
    'Registered Users',
    style: TextStyle(
      color: Colors.white,
      fontWeight: FontWeight.bold,
    ),
  ),
  backgroundColor: forest,
  foregroundColor: Colors.white,
  elevation: 0,
),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('users')
            .orderBy('createdAt', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          if (snapshot.hasError) {
            return Center(
              child: Text('Error loading users: ${snapshot.error}'),
            );
          }

          final users = snapshot.data?.docs ?? [];

          if (users.isEmpty) {
            return const Center(
              child: Text('No registered users found.'),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: users.length,
            itemBuilder: (context, index) {
              final data =
                  users[index].data() as Map<String, dynamic>;

              final fullName = data['fullName'] ?? 'No name';
              final phone = data['phone'] ?? 'No phone number';
              final email = data['email'] ?? 'No email';
              final accountType = data['accountType'] ?? 'Unknown';
              final status = data['status'] ?? 'Unknown';

              return Card(
  margin: const EdgeInsets.only(bottom: 12),
  elevation: 2,
  color: Colors.white,
  shape: RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(16),
  ),
  child: ListTile(
    contentPadding: const EdgeInsets.all(14),
    leading: CircleAvatar(
      radius: 26,
      backgroundColor: forest,
      child: Icon(
        accountType == 'Farmer'
            ? Icons.agriculture
            : Icons.people,
        color: Colors.white,
      ),
    ),
    title: Text(
      fullName,
      style: const TextStyle(
        fontWeight: FontWeight.bold,
        color: forest,
      ),
    ),
    subtitle: Text(
      '$accountType • $status\n$phone',
    ),
    trailing: TextButton(
      onPressed: () {
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(
              fullName,
              style: const TextStyle(
                color: forest,
                fontWeight: FontWeight.bold,
              ),
            ),
            content: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('Email: $email'),
                  Text('Phone: $phone'),
                  Text('Account Type: $accountType'),
                  Text('Status: $status'),
                  Text('Country: ${data['country'] ?? 'Not provided'}'),
                  Text('State: ${data['state'] ?? 'Not provided'}'),
                  Text('LGA: ${data['lga'] ?? 'Not provided'}'),
                  Text('Ward: ${data['ward'] ?? 'Not provided'}'),
                  Text('Community: ${data['community'] ?? 'Not provided'}'),
                  Text('Address: ${data['address'] ?? 'Not provided'}'),
                  Text(
  'Registered: ${data['createdAt'] is Timestamp
      ? (data['createdAt'] as Timestamp).toDate().toString().split('.')[0]
      : 'Not available'}',
),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Close'),
              ),
            ],
          ),
        );
      },
      child: const Text(
        'View Details',
        style: TextStyle(
          color: forest,
          fontWeight: FontWeight.bold,
        ),
      ),
    ),
  ),
);
           },
          );
        },
      ),
    );
  }
}

class PendingMembersScreen extends StatelessWidget {
  const PendingMembersScreen({super.key});

  Future<void> updateMemberStatus(
    BuildContext context,
    String userId,
    String status,
  ) async {
    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .update({'status': status});

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              status == 'approved'
                  ? 'Member approved successfully.'
                  : 'Member registration rejected.',
            ),
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Action failed: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pending Cooperative Members'),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('users')
            .where(
              'accountType',
              isEqualTo: 'Cooperative Member',
            )
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState ==
              ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          if (snapshot.hasError) {
            return Center(
              child: Text('Error: ${snapshot.error}'),
            );
          }

          final members = snapshot.data!.docs.where((doc) {
            final data = doc.data() as Map<String, dynamic>;
            return data['status'] == 'pending';
          }).toList();

          if (members.isEmpty) {
            return const Center(
              child: Text('No pending member registrations.'),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: members.length,
            itemBuilder: (context, index) {
              final member = members[index];
              final data =
                  member.data() as Map<String, dynamic>;

              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,
                    children: [
                      Text(
                        data['fullName'] ?? 'No name',
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text('Phone: ${data['phone'] ?? 'N/A'}'),
                      Text('Email: ${data['email'] ?? 'N/A'}'),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton(
                              onPressed: () =>
                                  updateMemberStatus(
                                context,
                                member.id,
                                'approved',
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: forest,
                                foregroundColor: Colors.white,
                              ),
                              child: const Text('Approve'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () =>
                                  updateMemberStatus(
                                context,
                                member.id,
                                'rejected',
                              ),
                              child: const Text('Reject'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class FarmerRequestsScreen extends StatelessWidget {
  const FarmerRequestsScreen({super.key});

  Future<void> respondToFarmer(
    BuildContext context,
    String requestId,
  ) async {
    final controller = TextEditingController();

    final response = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Respond to Farmer'),
        content: TextField(
          controller: controller,
          minLines: 3,
          maxLines: 6,
          decoration: const InputDecoration(
            labelText: 'Enter your response',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(
              dialogContext,
              controller.text.trim(),
            ),
            child: const Text('Send Response'),
          ),
        ],
      ),
    );

    controller.dispose();

    if (response == null || response.isEmpty) return;

    try {
      final user = FirebaseAuth.instance.currentUser;

      await FirebaseFirestore.instance
          .collection('farmer_requests')
          .doc(requestId)
          .update({
        'response': response,
        'status': 'Responded',
        'respondedAt': FieldValue.serverTimestamp(),
        'respondedBy': user?.uid,
      });

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Response sent successfully.'),
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not send response: $e')),
        );
      }
    }
  }


Future<void> downloadAttachment(
  BuildContext context,
  String url,
  String fileName,
  String extension,
) async {
  try {
    final response = await http.get(Uri.parse(url));

    if (response.statusCode != 200) {
      throw Exception('Download failed');
    }

    await FileSaver.instance.saveToDownloads(
  name: fileName,
  bytes: response.bodyBytes,
  fileExtension: extension,
  mimeType: extension == 'jpg'
      ? MimeType.jpeg
      : MimeType.mp4Video,
  subfolder: 'Unique MSP AgroConnect',
);

    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '$fileName saved to Downloads successfully.',
          ),
        ),
      );
    }
  } catch (e) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Download failed: $e')),
      );
    }
  }
}

  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Farmer Requests'),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('farmer_requests')
            .orderBy('createdAt', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState ==
              ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          if (snapshot.hasError) {
            return Center(
              child: Text('Error loading requests: ${snapshot.error}'),
            );
          }

          final requests = snapshot.data?.docs ?? [];

          if (requests.isEmpty) {
            return const Center(
              child: Text('No farmer requests yet.'),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: requests.length,
            itemBuilder: (context, index) {
              final request = requests[index];
              final data =
                  request.data() as Map<String, dynamic>;

              final response = data['response'] ?? '';

              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        data['name'] ?? 'Unknown Farmer',
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text('Phone: ${data['phone'] ?? 'N/A'}'),
                      const SizedBox(height: 10),
                      const Text(
                        'Farmer Question:',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      Text(data['question'] ?? ''),
                      const SizedBox(height: 10),
                      
if ((data['imageUrl'] ?? '').toString().isNotEmpty) ...[
  const Text(
    'Attached Problem Picture:',
    style: TextStyle(fontWeight: FontWeight.bold),
  ),
  const SizedBox(height: 8),
  GestureDetector(
    onTap: () {
      showDialog(
        context: context,
        builder: (context) {
          return Dialog(
            backgroundColor: Colors.black,
            insetPadding: const EdgeInsets.all(10),
            child: InteractiveViewer(
              minScale: 0.5,
              maxScale: 5,
              child: Image.network(
                data['imageUrl'],
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) {
                  return const Center(
                    child: Text(
                      'Could not load attached picture.',
                      style: TextStyle(color: Colors.white),
                    ),
                  );
                },
              ),
            ),
          );
        },
      );
    },
    child: Image.network(
      data['imageUrl'],
      height: 200,
      width: double.infinity,
      fit: BoxFit.contain,
      errorBuilder: (context, error, stackTrace) {
        return const Text('Could not load attached picture.');
      },
    ),
  ),
  const SizedBox(height: 10),
  OutlinedButton.icon(
    onPressed: () async {
      await downloadAttachment(
        context,
        data['imageUrl'].toString(),
        'farmer_problem_picture_${request.id}',
        'jpg',
      );
    },
    icon: const Icon(Icons.download),
    label: const Text('Download / Save Problem Picture'),
  ),
  const SizedBox(height: 10),
],
if ((data['videoUrl'] ?? '').toString().isNotEmpty) ...[
  const Text(
    'Attached Problem Video:',
    style: TextStyle(fontWeight: FontWeight.bold),
  ),
  const SizedBox(height: 8),
  OutlinedButton.icon(
    onPressed: () async {
      final videoUri = Uri.parse(data['videoUrl'].toString());
      await launchUrl(
        videoUri,
        mode: LaunchMode.externalApplication,
      );
    },
    icon: const Icon(Icons.play_circle_outline),
    label: const Text('Open / Play Farmer Video'),
  ),
  const SizedBox(height: 8),
  OutlinedButton.icon(
    onPressed: () async {
      await downloadAttachment(
        context,
        data['videoUrl'].toString(),
        'farmer_problem_video_${request.id}',
        'mp4',
      );
    },
    icon: const Icon(Icons.download),
    label: const Text('Download / Save Problem Video'),
  ),
  const SizedBox(height: 10),
],

                      Text(
                        'Status: ${data['status'] ?? 'Pending'}',
                        style: const TextStyle(
                          color: forest,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (response.toString().isNotEmpty) ...[
                        const SizedBox(height: 10),
                        const Text(
                          'Response:',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        Text(response.toString()),
                      ],
                      if ((data['status'] ?? 'Pending') == 'Pending') ...[
  const SizedBox(height: 12),
  SizedBox(
    width: double.infinity,
    child: ElevatedButton.icon(
      onPressed: () => respondToFarmer(
        context,
        request.id,
      ),
      icon: const Icon(Icons.reply),
      label: const Text('Respond to Farmer'),
    ),
  ),
],
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class CooperativeAnnouncementsScreen extends StatefulWidget {
  const CooperativeAnnouncementsScreen({super.key});

  @override
  State<CooperativeAnnouncementsScreen> createState() =>
      _CooperativeAnnouncementsScreenState();
}

class _CooperativeAnnouncementsScreenState
    extends State<CooperativeAnnouncementsScreen> {
  final titleController = TextEditingController();
  final messageController = TextEditingController();

  bool publishing = false;

  @override
  void dispose() {
    titleController.dispose();
    messageController.dispose();
    super.dispose();
  }

  Future<void> publishAnnouncement() async {
    if (titleController.text.trim().isEmpty ||
        messageController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Enter an announcement title and message.'),
        ),
      );
      return;
    }

    setState(() => publishing = true);

    try {
      final user = FirebaseAuth.instance.currentUser;

      await FirebaseFirestore.instance
          .collection('announcements')
          .add({
        'title': titleController.text.trim(),
        'message': messageController.text.trim(),
        'createdBy': user?.uid,
        'createdAt': FieldValue.serverTimestamp(),
      });

      titleController.clear();
      messageController.clear();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Announcement published successfully.'),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Publishing failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => publishing = false);
    }
  }

  Future<void> deleteAnnouncement(String id) async {
    try {
      await FirebaseFirestore.instance
          .collection('announcements')
          .doc(id)
          .delete();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Announcement deleted.'),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not delete announcement: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Cooperative Announcements'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Publish New Announcement',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: titleController,
            decoration: const InputDecoration(
              labelText: 'Announcement title',
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: messageController,
            minLines: 3,
            maxLines: 6,
            decoration: const InputDecoration(
              labelText: 'Announcement message',
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: publishing ? null : publishAnnouncement,
              icon: const Icon(Icons.campaign),
              label: Text(
                publishing ? 'Publishing...' : 'Publish Announcement',
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: forest,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.all(14),
              ),
            ),
          ),
          const SizedBox(height: 28),
          const Text(
            'Published Announcements',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('announcements')
                .orderBy('createdAt', descending: true)
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState ==
                  ConnectionState.waiting) {
                return const Center(
                  child: CircularProgressIndicator(),
                );
              }

              if (snapshot.hasError) {
                return Text(
                  'Error loading announcements: ${snapshot.error}',
                );
              }

              final announcements = snapshot.data?.docs ?? [];

              if (announcements.isEmpty) {
                return const Card(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Text('No announcements published yet.'),
                  ),
                );
              }

              return Column(
                children: announcements.map((announcement) {
                  final data = announcement.data()
                      as Map<String, dynamic>;

                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: ListTile(
                      leading: const Icon(
                        Icons.campaign,
                        color: forest,
                      ),
                      title: Text(
                        data['title'] ?? 'Announcement',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      subtitle: Text(data['message'] ?? ''),
                      trailing: IconButton(
                        icon: const Icon(
                          Icons.delete_outline,
                          color: Colors.red,
                        ),
                        onPressed: () =>
                            deleteAnnouncement(announcement.id),
                      ),
                    ),
                  );
                }).toList(),
              );
            },
          ),
        ],
      ),
    );
  }
}

class LessonViewerScreen extends StatefulWidget {
  final String title;
  final String description;
  final String mediaUrl;
  final String mediaType;

  const LessonViewerScreen({
    super.key,
    required this.title,
    required this.description,
    required this.mediaUrl,
    required this.mediaType,
  });

  @override
  State<LessonViewerScreen> createState() =>
      _LessonViewerScreenState();
}

class _LessonViewerScreenState
    extends State<LessonViewerScreen> {
  late VideoPlayerController videoController;
  bool videoReady = false;
  String videoError = '';

  @override
  void initState() {
    super.initState();

    if (widget.mediaType == 'video' &&
        widget.mediaUrl.isNotEmpty) {
      videoController =
          VideoPlayerController.networkUrl(
        Uri.parse(widget.mediaUrl),
      );

      videoController.initialize().then((_) {
        if (mounted) {
          setState(() {
            videoReady = true;
          });
        }
      }).catchError((error) {
        if (mounted) {
          setState(() {
            videoError = 'Unable to load video. Check your internet connection.';
          });
        }
      });
    }
  }

  @override
  void dispose() {
    if (widget.mediaType == 'video' &&
        widget.mediaUrl.isNotEmpty) {
      videoController.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        backgroundColor: forest,
        foregroundColor: Colors.white,
      ),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          Text(
            widget.title,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          Text(widget.description),
          const SizedBox(height: 20),

          if (widget.mediaUrl.isNotEmpty &&
              widget.mediaType == 'image')
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.network(
                widget.mediaUrl,
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) {
                  return const Text(
                    'Unable to load lesson picture.',
                  );
                },
              ),
            ),

          if (widget.mediaType == 'video' &&
              widget.mediaUrl.isNotEmpty)
            if (videoError.isNotEmpty)
              Text(videoError)
            else if (!videoReady)
              const Center(
                child: CircularProgressIndicator(),
              )
            else
              Column(
                children: [
                  AspectRatio(
                    aspectRatio:
                        videoController.value.aspectRatio,
                    child: VideoPlayer(videoController),
                  ),
                  VideoProgressIndicator(
                    videoController,
                    allowScrubbing: true,
                    padding: const EdgeInsets.symmetric(
                      vertical: 12,
                    ),
                  ),
                  IconButton(
                    iconSize: 45,
                    icon: Icon(
                      videoController.value.isPlaying
                          ? Icons.pause_circle
                          : Icons.play_circle,
                      color: forest,
                    ),
                    onPressed: () {
  if (videoController.value.isPlaying) {
    videoController.pause();
  } else {
    videoController.play();
  }

  setState(() {});
},
                  ),
                ],
              ),
          if (widget.mediaUrl.isEmpty)
            const Text(
              'No picture or video attached to this lesson yet.',
            ),
        ],
      ),
    );
  }
}
class LearningManagementScreen extends StatefulWidget {
  const LearningManagementScreen({super.key});

  @override
  State<LearningManagementScreen> createState() =>
      _LearningManagementScreenState();
}
class _LearningManagementScreenState
    extends State<LearningManagementScreen> {
  final titleController = TextEditingController();
  final descriptionController = TextEditingController();

  String category = 'Crop Production';
  String mediaType = 'image';

  File? selectedMedia;
  bool publishing = false;

  final categories = [
    'Crop Production',
    'Pest and Disease Management',
    'Mechanisation',
    'Livestock Farming',
    'Fish Farming',
    'Soil Management',
    'Agricultural Business',
    'Other Farming Lessons',
  ];

  Future<void> pickMedia() async {
    final picker = ImagePicker();

    final picked = mediaType == 'image'
        ? await picker.pickImage(
            source: ImageSource.gallery,
            imageQuality: 70,
            maxWidth: 1200,
          )
        : await picker.pickVideo(
            source: ImageSource.gallery,
            maxDuration: const Duration(minutes: 5),
          );

    if (picked == null || !mounted) return;

    setState(() {
      selectedMedia = File(picked.path);
    });
  }

  Future<String> uploadLessonMedia(File file) async {
  final endpoint = mediaType == 'image'
      ? 'image'
      : 'video';

  final uri = Uri.parse(
    'https://api.cloudinary.com/v1_1/p58wssh2/$endpoint/upload',
  );

  final request = http.MultipartRequest('POST', uri)
    ..fields['upload_preset'] = 'agroconnect_farmer_images'
    ..files.add(
      await http.MultipartFile.fromPath(
        'file',
        file.path,
      ),
    );

  final response = await request.send();
  final responseData = await response.stream.bytesToString();
  final result = jsonDecode(responseData);

  if (response.statusCode == 200) {
    final secureUrl = result['secure_url'];

    if (secureUrl is String && secureUrl.isNotEmpty) {
      return secureUrl;
    }

    throw Exception('Cloudinary did not return a valid media URL.');
  }

  throw Exception('Media upload failed: $responseData');
}

  Future<void> publishLesson() async {
    if (titleController.text.trim().isEmpty ||
        descriptionController.text.trim().isEmpty ||
        selectedMedia == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Enter the lesson title and description, '
            'and select a picture or video.',
          ),
        ),
      );
      return;
    }

    setState(() {
      publishing = true;
    });

    try {
      final user = FirebaseAuth.instance.currentUser;

      if (user == null) {
        throw Exception('Please sign in again.');
      }

      final mediaUrl = await uploadLessonMedia(selectedMedia!);

      await FirebaseFirestore.instance
          .collection('learning_lessons')
          .add({
        'title': titleController.text.trim(),
        'description': descriptionController.text.trim(),
        'category': category,
        'mediaType': mediaType,
        'mediaUrl': mediaUrl,
        'createdBy': user.uid,
        'createdAt': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;

titleController.clear();
descriptionController.clear();

setState(() {
  selectedMedia = null;
});
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Lesson published successfully!'),
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Publishing failed: $e'),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          publishing = false;
        });
      }
    }
  }

  Future<void> deleteLesson(String lessonId) async {
    try {
      await FirebaseFirestore.instance
          .collection('learning_lessons')
          .doc(lessonId)
          .delete();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Lesson deleted.'),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Delete failed: $e')),
        );
      }
    }
  }

  @override
  void dispose() {
    titleController.dispose();
    descriptionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Manage Learning Centre'),
        backgroundColor: forest,
        foregroundColor: Colors.white,
      ),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          const Text(
            'Publish Farming Lessons',
            style: TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),

          TextField(
            controller: titleController,
            decoration: const InputDecoration(
              labelText: 'Lesson Title',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),

          TextField(
            controller: descriptionController,
            maxLines: 4,
            decoration: const InputDecoration(
              labelText: 'Lesson Description',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),

          DropdownButtonFormField<String>(
            value: category,
            decoration: const InputDecoration(
              labelText: 'Farming Category',
              border: OutlineInputBorder(),
            ),
            items: categories.map((item) {
              return DropdownMenuItem(
                value: item,
                child: Text(item),
              );
            }).toList(),
            onChanged: (value) {
              if (value != null) {
                setState(() {
                  category = value;
                });
              }
            },
          ),
          const SizedBox(height: 12),

          DropdownButtonFormField<String>(
            value: mediaType,
            decoration: const InputDecoration(
              labelText: 'Lesson Media Type',
              border: OutlineInputBorder(),
            ),
            items: const [
              DropdownMenuItem(
                value: 'image',
                child: Text('Picture'),
              ),
              DropdownMenuItem(
                value: 'video',
                child: Text('Demonstration Video'),
              ),
            ],
            onChanged: (value) {
              if (value != null) {
                setState(() {
                  mediaType = value;
                  selectedMedia = null;
                });
              }
            },
          ),
          const SizedBox(height: 12),

          ElevatedButton.icon(
            onPressed: pickMedia,
            icon: const Icon(Icons.attach_file),
            label: Text(
              selectedMedia == null
                  ? 'Select Lesson Picture or Video'
                  : 'Media Selected - Choose Another',
            ),
          ),

          if (selectedMedia != null)
            Padding(
              padding: const EdgeInsets.all(8),
              child: Text(
                'Selected: ${selectedMedia!.path.split('/').last}',
              ),
            ),

          const SizedBox(height: 16),

          ElevatedButton.icon(
            onPressed: publishing ? null : publishLesson,
            icon: const Icon(Icons.publish),
            label: Text(
              publishing ? 'Publishing...' : 'Publish Lesson',
            ),
          ),

          const Divider(height: 35),

          const Text(
            'Published Lessons',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),

          StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('learning_lessons')
                .orderBy('createdAt', descending: true)
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return const Text(
                  'Unable to load published lessons.',
                );
              }

              if (snapshot.connectionState ==
                  ConnectionState.waiting) {
                return const Center(
                  child: CircularProgressIndicator(),
                );
              }

              if (snapshot.data!.docs.isEmpty) {
                return const Text(
                  'No lessons published yet.',
                );
              }

              return Column(
                children: snapshot.data!.docs.map((lesson) {
                  final data =
                      lesson.data() as Map<String, dynamic>;

                  return Card(
                    child: ListTile(
                      leading: const Icon(
                        Icons.menu_book,
                        color: forest,
                      ),
                      title: Text(data['title'] ?? ''),
                      subtitle: Text(data['category'] ?? ''),
                      trailing: IconButton(
                        icon: const Icon(
                          Icons.delete,
                          color: Colors.red,
                        ),
                        onPressed: () {
                          deleteLesson(lesson.id);
                        },
                      ),
                    ),
                  );
                }).toList(),
              );
            },
          ),
        ],
      ),
    );
  }
}
                
Future<Uint8List> generateMarketplaceReceipt(
  Map<String, dynamic> order, {
  required String orderId,
}) async {
  final logoData =
      await rootBundle.load('assets/unique_msp_logo.png');

  final signatureData =
      await rootBundle.load('assets/manager_signature.png');

  final logo = pw.MemoryImage(
    logoData.buffer.asUint8List(),
  );

  final signature = pw.MemoryImage(
    signatureData.buffer.asUint8List(),
  );

  String getValue(List<String> keys) {
    for (final key in keys) {
      final value = order[key];
      if (value != null && value.toString().isNotEmpty) {
        return value.toString();
      }
    }
    return 'Not provided';
  }

  final customerName =
      getValue(['customerName', 'buyerName']);

  final customerPhone =
      getValue(['customerPhone', 'phone']);

  final productName =
      getValue(['productName', 'name']);

  final quantity =
      getValue(['quantity']);

  final unitPrice =
      getValue(['unitPrice', 'price']);

  final totalAmount =
      getValue(['totalAmount', 'totalPrice', 'total']);

  final paymentReference =
      getValue(['paymentReference']);

  final deliveryAddress =
      getValue(['deliveryAddress', 'address']);

  final paymentMethod =
      getValue(['paymentMethod', 'bankName']);

  final receiptDate =
      DateTime.now().toString().substring(0, 16);

  final pdf = pw.Document();

  pdf.addPage(
    pw.Page(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(30),
      build: (context) {
        return pw.Container(
          padding: const pw.EdgeInsets.all(20),
          decoration: pw.BoxDecoration(
            border: pw.Border.all(
              color: PdfColors.green800,
              width: 2,
            ),
          ),
          child: pw.Column(
            crossAxisAlignment:
                pw.CrossAxisAlignment.center,
            children: [
              pw.Image(logo, width: 100, height: 85),

              pw.SizedBox(height: 10),

              pw.Text(
                'UNIQUE MSP COOPERATIVE SOCIETY – WAMBA',
                textAlign: pw.TextAlign.center,
                style: pw.TextStyle(
                  fontSize: 17,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.green800,
                ),
              ),

              pw.SizedBox(height: 5),

              pw.Text('Smart Farming, Better Harvest'),

              pw.Text('OFFICIAL PAYMENT RECEIPT'),

              pw.Divider(
                color: PdfColors.green800,
                thickness: 2,
              ),

              pw.SizedBox(height: 15),

              pw.Text(
                'RECEIPT NO: MSP-$orderId',
                style: pw.TextStyle(
                  fontWeight: pw.FontWeight.bold,
                  fontSize: 13,
                ),
              ),

              pw.SizedBox(height: 15),

              pw.Table(
                border: pw.TableBorder.all(
                  color: PdfColors.grey400,
                ),
                children: [
                  buildReceiptRow('Order ID', orderId),
                  buildReceiptRow('Customer', customerName),
                  buildReceiptRow('Phone', customerPhone),
                  buildReceiptRow('Product', productName),
                  buildReceiptRow('Quantity', quantity),
                  buildReceiptRow('Unit Price', 'NGN $unitPrice'),
                  buildReceiptRow('Total Amount', 'NGN $totalAmount'),
                  buildReceiptRow('Payment Method', paymentMethod),
                  buildReceiptRow('Payment Reference', paymentReference),
                  buildReceiptRow('Delivery Address', deliveryAddress),
                  buildReceiptRow('Receipt Date', receiptDate),
                  buildReceiptRow('Payment Status', 'APPROVED'),
                ],
              ),

              pw.Spacer(),

              pw.Text(
                'PAYMENT CONFIRMED',
                style: pw.TextStyle(
                  color: PdfColors.green800,
                  fontSize: 16,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),

              pw.SizedBox(height: 20),

              pw.Image(
                signature,
                width: 130,
                height: 55,
              ),

              pw.Text(
                'Yakubu Ja’afar Manga',
                style: pw.TextStyle(
                  fontWeight: pw.FontWeight.bold,
                ),
              ),

              pw.Text('Manager'),

              pw.SizedBox(height: 10),

              pw.Text(
                'Thank you for patronising Unique MSP Cooperative Society.',
                textAlign: pw.TextAlign.center,
                style: const pw.TextStyle(fontSize: 10),
              ),
            ],
          ),
        );
      },
    ),
  );

  final pdfBytes = await pdf.save();

return pdfBytes;
}

pw.TableRow buildReceiptRow(String label, String value) {
  return pw.TableRow(
    children: [
      pw.Padding(
        padding: const pw.EdgeInsets.all(8),
        child: pw.Text(
          label,
          style: pw.TextStyle(
            fontWeight: pw.FontWeight.bold,
          ),
        ),
      ),
      pw.Padding(
        padding: const pw.EdgeInsets.all(8),
        child: pw.Text(value),
      ),
    ],
  );
}

Future<void> downloadMarketplaceReceiptPdf(
  BuildContext context,
  Map<String, dynamic> order,
  String orderId,
) async {
  try {
    final pdfBytes = await generateMarketplaceReceipt(
      order,
      orderId: orderId,
    );

    await FileSaver.instance.saveFile(
      name: 'MSP-$orderId',
      bytes: pdfBytes,
      fileExtension: 'pdf',
      mimeType: MimeType.pdf,
    );

    if (!context.mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('PDF receipt downloaded successfully.'),
      ),
    );
  } catch (e) {
    if (!context.mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('PDF receipt download failed: $e'),
      ),
    );
  }
}

Future<void> downloadMarketplaceReceiptImage(
  BuildContext context,
  Map<String, dynamic> order,
  String orderId,
) async {
  try {
    final pdfBytes = await generateMarketplaceReceipt(
      order,
      orderId: orderId,
    );

    final raster = await Printing.raster(
      pdfBytes,
      pages: [0],
      dpi: 200,
    ).first;

    final imageBytes = await raster.toPng();

    await FileSaver.instance.saveFile(
      name: 'MSP-$orderId',
      bytes: imageBytes,
      fileExtension: 'png',
      mimeType: MimeType.png,
    );

    if (!context.mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Receipt image downloaded successfully.'),
      ),
    );
  } catch (e) {
    if (!context.mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Receipt image download failed: $e'),
      ),
    );
  }
}
