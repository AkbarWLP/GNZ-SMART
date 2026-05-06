import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_tts/flutter_tts.dart';

final FlutterLocalNotificationsPlugin notificationsPlugin =
    FlutterLocalNotificationsPlugin();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();

  const androidSettings =
      AndroidInitializationSettings('@mipmap/ic_launcher');

  await notificationsPlugin.initialize(
    const InitializationSettings(android: androidSettings),
  );

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'GnZ Smart',
      theme: ThemeData(useMaterial3: true, fontFamily: 'Poppins'),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final db = FirebaseDatabase.instanceFor(
    app: Firebase.app(),
    databaseURL:
        'https://smart-lamp-d9a80-default-rtdb.asia-southeast1.firebasedatabase.app/',
  ).ref('iot_project');

  late stt.SpeechToText speech;
  late FlutterTts tts;

  bool listening = false;
  bool? lastBright;

  final String userName = "Akbar";

  @override
  void initState() {
    super.initState();

    speech = stt.SpeechToText();

    tts = FlutterTts();
    tts.setLanguage("id-ID");
    tts.setSpeechRate(0.5);

    /// 🔥 AUTO UPDATE GREETING
    Timer.periodic(const Duration(minutes: 1), (timer) {
      setState(() {});
    });
  }

  String _getGreeting() {
    final hour = DateTime.now().hour;

    if (hour >= 5 && hour < 11) {
      return "Selamat Pagi";
    } else if (hour >= 11 && hour < 15) {
      return "Selamat Siang";
    } else if (hour >= 15 && hour < 18) {
      return "Selamat Sore";
    } else {
      return "Selamat Malam";
    }
  }

  Future speak(String text) async {
    await tts.stop();
    await tts.speak(text);
  }

  Future notif(String title, String body) async {
    const android = AndroidNotificationDetails(
      'sensor',
      'sensor',
      importance: Importance.max,
      priority: Priority.high,
    );

    await notificationsPlugin.show(
      DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title,
      body,
      const NotificationDetails(android: android),
    );
  }

  void listen() async {
    if (!listening) {
      bool available = await speech.initialize();

      if (available) {
        await speak("Silakan beri perintah");

        setState(() => listening = true);

        speech.listen(
          localeId: "id_ID",
          onResult: (result) {
            if (result.finalResult) {
              String cmd = result.recognizedWords.toLowerCase();
              processCommand(cmd);

              speech.stop();
              setState(() => listening = false);
            }
          },
        );
      }
    } else {
      speech.stop();
      setState(() => listening = false);
    }
  }

  void processCommand(String cmd) {
    if (cmd.contains("nyalakan lampu")) {
      db.update({'relay1': 1});
      speak("Lampu dinyalakan");
    } else if (cmd.contains("matikan lampu")) {
      db.update({'relay1': 0});
      speak("Lampu dimatikan");
    }
  }

  Widget glass(Widget child) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(25),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.08),
            borderRadius: BorderRadius.circular(25),
          ),
          child: child,
        ),
      ),
    );
  }

  Widget deviceCard(String title, String key, int val, IconData icon) {
    bool on = val == 1;

    return GestureDetector(
      onTap: () => db.update({key: on ? 0 : 1}),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        margin: const EdgeInsets.symmetric(vertical: 10),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(25),
          gradient: on
              ? const LinearGradient(
                  colors: [Color(0xFF00E676), Color(0xFF1DE9B6)])
              : const LinearGradient(
                  colors: [Color(0xFF1E293B), Color(0xFF0F172A)]),
        ),
        child: Row(
          children: [
            Icon(icon, color: Colors.white),
            const SizedBox(width: 15),
            Expanded(
              child: Text(title,
                  style: const TextStyle(color: Colors.white)),
            ),
            Switch(
              value: on,
              onChanged: (v) => db.update({key: v ? 1 : 0}),
            )
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0B1120),

      floatingActionButton: FloatingActionButton(
        onPressed: listen,
        child: Icon(listening ? Icons.mic : Icons.mic_none),
      ),

      body: StreamBuilder(
        stream: db.onValue,
        builder: (context, snap) {
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          Map data = snap.data!.snapshot.value as Map;

          int ldr = int.tryParse(data['ldr_value'].toString()) ?? 0;
          int r1 = data['relay1'] ?? 0;
          int r2 = data['relay2'] ?? 0;
          int r3 = data['relay3'] ?? 0;

          bool bright = ldr > 800;

          if (lastBright == null) {
            lastBright = bright;
          } else if (lastBright != bright) {
            lastBright = bright;

            if (bright) {
              notif("Sensor", "Terang 🌞");
              speak("Sekarang terang");
            } else {
              notif("Sensor", "Gelap 🌙");
              speak("Sekarang gelap");
            }
          }

          return ListView(
            padding: const EdgeInsets.all(20),
            children: [

              /// 🔥 HEADER DENGAN ANIMASI
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 500),
                transitionBuilder: (child, animation) {
                  return FadeTransition(opacity: animation, child: child);
                },
                child: Text(
                  "${_getGreeting()}, $userName 👋",
                  key: ValueKey(_getGreeting()),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),

              const SizedBox(height: 20),

              glass(
                Column(
                  children: [
                    Icon(
                      bright ? Icons.wb_sunny : Icons.nights_stay,
                      size: 60,
                      color: bright ? Colors.orange : Colors.blue,
                    ),
                    Text(
                      bright ? "TERANG" : "GELAP",
                      style: const TextStyle(color: Colors.white),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              GestureDetector(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const SchedulePage(),
                    ),
                  );
                },
                child: glass(
                  Row(
                    children: const [
                      Icon(Icons.schedule, color: Colors.white),
                      SizedBox(width: 10),
                      Text("Schedule Lampu",
                          style: TextStyle(color: Colors.white)),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 20),

              deviceCard("Lampu", "relay1", r1, Icons.lightbulb),
              deviceCard("Kipas", "relay2", r2, Icons.ac_unit),
              deviceCard("Cadangan", "relay3", r3, Icons.power),
            ],
          );
        },
      ),
    );
  }
}

/// 🔥 HALAMAN SCHEDULE
class SchedulePage extends StatefulWidget {
  const SchedulePage({super.key});

  @override
  State<SchedulePage> createState() => _SchedulePageState();
}

class _SchedulePageState extends State<SchedulePage> {
  TimeOfDay? onTime;
  TimeOfDay? offTime;

  Future pickTime(bool isOn) async {
    TimeOfDay? picked =
        await showTimePicker(context: context, initialTime: TimeOfDay.now());

    if (picked != null) {
      setState(() {
        if (isOn) {
          onTime = picked;
        } else {
          offTime = picked;
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0B1120),
      appBar: AppBar(
        title: const Text("Schedule"),
        backgroundColor: Colors.transparent,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            ListTile(
              title: const Text("Waktu Nyala",
                  style: TextStyle(color: Colors.white)),
              subtitle: Text(
                onTime?.format(context) ?? "--:--",
                style: const TextStyle(color: Colors.white54),
              ),
              trailing: IconButton(
                icon: const Icon(Icons.access_time, color: Colors.white),
                onPressed: () => pickTime(true),
              ),
            ),
            ListTile(
              title: const Text("Waktu Mati",
                  style: TextStyle(color: Colors.white)),
              subtitle: Text(
                offTime?.format(context) ?? "--:--",
                style: const TextStyle(color: Colors.white54),
              ),
              trailing: IconButton(
                icon: const Icon(Icons.access_time, color: Colors.white),
                onPressed: () => pickTime(false),
              ),
            ),
          ],
        ),
      ),
    );
  }
}