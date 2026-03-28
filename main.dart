import 'dart:async';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: LoginScreen(),
    );
  }
}

// ---------------- LOGIN ----------------

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final email = TextEditingController();
  final password = TextEditingController();

  Future login() async {
    await FirebaseAuth.instance.signInWithEmailAndPassword(
      email: email.text,
      password: password.text,
    );

    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const HomeScreen()),
    );
  }

  Future signup() async {
    await FirebaseAuth.instance.createUserWithEmailAndPassword(
      email: email.text,
      password: password.text,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Medicine Reminder")),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            TextField(controller: email, decoration: const InputDecoration(labelText: "Email")),
            TextField(controller: password, decoration: const InputDecoration(labelText: "Password")),
            const SizedBox(height: 20),
            ElevatedButton(onPressed: login, child: const Text("Login")),
            ElevatedButton(onPressed: signup, child: const Text("Signup")),
          ],
        ),
      ),
    );
  }
}

// ---------------- HOME WITH TIMER ----------------

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final collection = FirebaseFirestore.instance.collection('medicines');

  Timer? timer;
  List notified = [];

  @override
  void initState() {
    super.initState();

    // 🔥 Check every second
    timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      checkReminders();
    });
  }

  void checkReminders() async {
    final snapshot = await collection.get();
    final now = TimeOfDay.now();

    for (var doc in snapshot.docs) {
      String timeStr = doc['time']; // example: 8:30 PM
      String name = doc['name'];

      final parts = timeStr.split(' ');
      final hm = parts[0].split(':');

      int hour = int.parse(hm[0]);
      int minute = int.parse(hm[1]);

      if (parts[1] == "PM" && hour != 12) hour += 12;
      if (parts[1] == "AM" && hour == 12) hour = 0;

      if (now.hour == hour && now.minute == minute) {
        if (!notified.contains(doc.id)) {
          notified.add(doc.id);
          showPopup(name);
        }
      }
    }
  }

  void showPopup(String medicineName) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("⏰ Medicine Reminder"),
        content: Text("Take $medicineName now!"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("OK"),
          )
        ],
      ),
    );
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Your Medicines")),
      body: StreamBuilder(
        stream: collection.snapshots(),
        builder: (context, AsyncSnapshot snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          return ListView(
            children: snapshot.data.docs.map<Widget>((doc) {
              return ListTile(
                title: Text(doc['name']),
                subtitle: Text(doc['time']),
                trailing: IconButton(
                  icon: const Icon(Icons.delete),
                  onPressed: () => collection.doc(doc.id).delete(),
                ),
              );
            }).toList(),
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        child: const Icon(Icons.add),
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const AddMedicine()),
          );
        },
      ),
    );
  }
}

// ---------------- ADD ----------------

class AddMedicine extends StatefulWidget {
  const AddMedicine({super.key});

  @override
  State<AddMedicine> createState() => _AddMedicineState();
}

class _AddMedicineState extends State<AddMedicine> {
  final name = TextEditingController();
  TimeOfDay? time;

  Future saveMedicine() async {
    if (name.text.isEmpty || time == null) return;

    await FirebaseFirestore.instance.collection('medicines').add({
      'name': name.text,
      'time': time!.format(context),
    });

    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Add Medicine")),
      body: Column(
        children: [
          TextField(controller: name),
          ElevatedButton(
            child: const Text("Pick Time"),
            onPressed: () async {
              time = await showTimePicker(
                context: context,
                initialTime: TimeOfDay.now(),
              );
            },
          ),
          ElevatedButton(onPressed: saveMedicine, child: const Text("Save")),
        ],
      ),
    );
  }
}