import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:firebase_core/firebase_core.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  runApp(const AgroConnectApp());
}
const forest = Color(0xFF14532D);
const gold = Color(0xFFD6A83E);

class AgroConnectApp extends StatelessWidget {
  const AgroConnectApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Unique MSP AgroConnect',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      colorScheme: ColorScheme.fromSeed(seedColor: forest, primary: forest, secondary: gold),
      scaffoldBackgroundColor: const Color(0xFFF6F8F5),
      useMaterial3: true,
      appBarTheme: const AppBarTheme(backgroundColor: forest, foregroundColor: Colors.white),
    ),
    home: const MainScreen(),
  );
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

  @override
  void dispose() {
    nameController.dispose();
    phoneController.dispose();
    questionController.dispose();
    super.dispose();
  }

  Future<void> callSupport() async {
    final uri = Uri(scheme: 'tel', path: '08089104414');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Your phone could not open the dialler. Please call 08089104414.')),
      );
    }
  }

  void submitRequest() {
    if (nameController.text.trim().isEmpty ||
        phoneController.text.trim().isEmpty ||
        questionController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter your name, phone number and question.')),
      );
      return;
    }
    setState(() {
      requests.insert(0, {
        'name': nameController.text.trim(),
        'phone': phoneController.text.trim(),
        'question': questionController.text.trim(),
      });
      tab = 2;
    });
    nameController.clear();
    phoneController.clear();
    questionController.clear();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Your request has been saved on this device. Connect the cooperative backend to share it with members.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      _home(),
      _ask(),
      _requests(),
      _learning(),
    ];
    return Scaffold(
      appBar: AppBar(
        title: const Text('Unique MSP AgroConnect', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        actions: [IconButton(onPressed: callSupport, icon: const Icon(Icons.call))],
      ),
      body: pages[tab],
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (v) => setState(() => tab = v),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Home'),
          NavigationDestination(icon: Icon(Icons.chat_bubble_outline), label: 'Ask for help'),
          NavigationDestination(icon: Icon(Icons.assignment_outlined), label: 'My requests'),
          NavigationDestination(icon: Icon(Icons.school_outlined), label: 'Learn'),
        ],
      ),
    );
  }

  Widget _home() => ListView(
    padding: const EdgeInsets.all(18),
    children: [
      Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [forest, Color(0xFF267344)]),
          borderRadius: BorderRadius.circular(22),
        ),
        child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(Icons.agriculture, color: gold, size: 42),
          SizedBox(height: 12),
          Text('Welcome to AgroConnect', style: TextStyle(color: Colors.white, fontSize: 23, fontWeight: FontWeight.bold)),
          SizedBox(height: 8),
          Text('Smart Farming, Better Harvest', style: TextStyle(color: Colors.white70, fontSize: 15)),
          SizedBox(height: 12),
          Text('Your cooperative is here to support your farming journey.', style: TextStyle(color: Colors.white, height: 1.4)),
        ]),
      ),
      const SizedBox(height: 18),
      const Text('How can we help you today?', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
      const SizedBox(height: 12),
      _actionCard(Icons.question_answer, 'Ask an agricultural question', 'Get guidance from the cooperative', () => setState(() => tab = 1)),
      _actionCard(Icons.agriculture, 'Request mechanisation service', 'Ask about ploughing, threshing and other services', () => setState(() => tab = 1)),
      _actionCard(Icons.video_library, 'Learn practical farming', 'Explore farming tips and demonstrations', () => setState(() => tab = 3)),
      _actionCard(Icons.phone_in_talk, 'Call cooperative support', '08089104414', callSupport),
      const SizedBox(height: 10),
      const Text('Unique MSP Cooperative Society – Wamba', textAlign: TextAlign.center, style: TextStyle(color: Colors.black54)),
    ],
  );

  Widget _actionCard(IconData icon, String title, String subtitle, VoidCallback action) => Card(
    elevation: 0,
    margin: const EdgeInsets.only(bottom: 10),
    child: ListTile(
      leading: CircleAvatar(backgroundColor: const Color(0xFFE5F0E7), child: Icon(icon, color: forest)),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: Text(subtitle),
      trailing: const Icon(Icons.chevron_right),
      onTap: action,
    ),
  );

  Widget _ask() => ListView(padding: const EdgeInsets.all(18), children: [
    const Text('Send us your farming question', style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold)),
    const SizedBox(height: 8),
    const Text('Describe your crop, livestock, equipment or farm problem.'),
    const SizedBox(height: 18),
    TextField(controller: nameController, decoration: const InputDecoration(labelText: 'Your full name', border: OutlineInputBorder())),
    const SizedBox(height: 12),
    TextField(controller: phoneController, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'Phone number', border: OutlineInputBorder())),
    const SizedBox(height: 12),
    TextField(controller: questionController, minLines: 5, maxLines: 8, decoration: const InputDecoration(labelText: 'Describe your question or problem', alignLabelWithHint: true, border: OutlineInputBorder())),
    const SizedBox(height: 18),
    FilledButton.icon(onPressed: submitRequest, icon: const Icon(Icons.send), label: const Text('Submit request')),
    const SizedBox(height: 10),
    const Text('Demo limitation: requests are currently stored only on this device. Online sharing, member notifications, replies and video delivery require the cooperative server and Firebase setup.', style: TextStyle(color: Colors.black54, fontSize: 12)),
  ]);

  Widget _requests() => ListView(padding: const EdgeInsets.all(18), children: [
    const Text('My requests', style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold)),
    const SizedBox(height: 12),
    if (requests.isEmpty)
      const Card(child: Padding(padding: EdgeInsets.all(20), child: Text('You have not submitted any requests on this device yet.')))
    else
      ...requests.map((r) => Card(child: ListTile(
        leading: const Icon(Icons.pending_actions, color: gold),
        title: Text(r['question'] ?? ''),
        subtitle: Text('${r['name']} • ${r['phone']}\nStatus: Saved locally'),
        isThreeLine: true,
      ))),
  ]);

  Widget _learning() => ListView(padding: const EdgeInsets.all(18), children: [
    const Text('Farmer Learning Centre', style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold)),
    const SizedBox(height: 8),
    const Text('Practical guides and videos from the cooperative will appear here when the learning library is connected.'),
    const SizedBox(height: 16),
    _actionCard(Icons.grass, 'Crop production', 'Land preparation, planting and crop care', () => _info('Crop production guides will be added by the cooperative.')),
    _actionCard(Icons.bug_report_outlined, 'Pest and disease management', 'Identify problems and learn safe control practices', () => _info('Pest and disease lessons will be added by the cooperative.')),
    _actionCard(Icons.agriculture, 'Mechanisation demonstrations', 'Learn about equipment and field operations', () => _info('Mechanisation videos will be added by the cooperative.')),
  ]);

  void _info(String message) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
}
