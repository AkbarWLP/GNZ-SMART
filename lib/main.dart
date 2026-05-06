import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_tts/flutter_tts.dart';

final FlutterLocalNotificationsPlugin notificationsPlugin = FlutterLocalNotificationsPlugin();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(); 

  const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher'); 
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
      theme: ThemeData(
        useMaterial3: true,
        fontFamily: 'Poppins',
        brightness: Brightness.light, 
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF1DE9B6)),
      ),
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
  // Referensi Firebase 
  final db = FirebaseDatabase.instanceFor(
    app: Firebase.app(),
    databaseURL: 'https://smart-lamp-d9a80-default-rtdb.asia-southeast1.firebasedatabase.app/',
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

  // Tambahkan inisialisasi mesin suara di sini
  _initSpeech();

  Timer.periodic(const Duration(minutes: 1), (timer) { 
    if (mounted) setState(() {});
  });
}

// Fungsi pembantu untuk inisialisasi awal
void _initSpeech() async {
  await speech.initialize(
    onStatus: (val) => print('Status: $val'),
    onError: (val) => print('Error: $val'),
  );
}

  String _getGreeting() { 
    final hour = DateTime.now().hour;
    if (hour >= 5 && hour < 11) return "Selamat Pagi";
    if (hour >= 11 && hour < 15) return "Selamat Siang";
    if (hour >= 15 && hour < 18) return "Selamat Sore";
    return "Selamat Malam";
  }

  Future speak(String text) async { 
    await tts.stop();
    await tts.speak(text);
  }

  Future notif(String title, String body) async { 
    const android = AndroidNotificationDetails('sensor', 'sensor', 
      importance: Importance.max, priority: Priority.high);
    await notificationsPlugin.show(
      DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title, body, const NotificationDetails(android: android),
    );
  }

  void listen() async {
  if (!listening) {
    // Cek ketersediaan mesin tanpa inisialisasi ulang yang lama
    bool available = await speech.initialize();
    
    if (available) {
      // 1. BERIKAN RESPON VISUAL INSTAN
      setState(() => listening = true);
      
      // 2. Feedback Suara (Opsional, bisa dihapus jika ingin lebih cepat)
      await speak("Silakan");

      speech.listen(
        localeId: "id_ID",
        onResult: (result) {
          if (result.finalResult) {
            String cmd = result.recognizedWords.toLowerCase();
            processCommand(cmd);
            
            // Berhenti otomatis setelah perintah diterima
            Future.delayed(const Duration(seconds: 1), () {
              if (mounted) {
                setState(() => listening = false);
                speech.stop();
              }
            });
          }
        },
      );
    }
  } else {
    // Jika diklik saat sedang mendengarkan, matikan fiturnya
    setState(() => listening = false);
    speech.stop();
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

  // Widget Card Modern [cite: 81, 82]
  Widget deviceCard(String title, String key, int val, IconData icon) {
    bool on = val == 1;
    return GestureDetector(
      onTap: () => db.update({key: on ? 0 : 1}), 
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(25),
          color: on ? const Color(0xFF1DE9B6) : Colors.white, 
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 5))],
          border: Border.all(color: Colors.grey.withOpacity(0.1)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Icon(icon, color: on ? Colors.white : Colors.blueGrey, size: 30),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: TextStyle(color: on ? Colors.white : const Color(0xFF0F172A), fontWeight: FontWeight.bold)),
                Text(on ? "AKTIF" : "OFF", style: TextStyle(color: on ? Colors.white70 : Colors.grey, fontSize: 11)),
              ],
            )
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC), 
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: FloatingActionButton.extended( 
        onPressed: listen,
        // Berubah warna menjadi merah saat mendengarkan
        backgroundColor: listening ? Colors.redAccent : Colors.white,
        elevation: 4,
        label: Text(
          listening ? "Mendengarkan..." : "Voice Command", 
          style: TextStyle(color: listening ? Colors.white : Color(0xFF0F172A))
        ),
        icon: Icon(
          listening ? Icons.mic : Icons.mic_none, 
          color: listening ? Colors.white : const Color(0xFF1DE9B6)
        ),
      ),
      body: StreamBuilder( 
        stream: db.onValue,
        builder: (context, snap) {
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          Map data = snap.data!.snapshot.value as Map;
          int ldr = int.tryParse(data['ldr_value'].toString()) ?? 0; 
          int r1 = data['relay1'] ?? 0;
          int r2 = data['relay2'] ?? 0;
          int r3 = data['relay3'] ?? 0;
          bool bright = ldr > 800;

          if (lastBright != bright) { 
            lastBright = bright;
            if (lastBright != null) {
              bright ? notif("Sensor", "Terang 🌞") : notif("Sensor", "Gelap 🌙"); 
            }
          }

          return SafeArea(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
              children: [
                Text("${_getGreeting()},", style: const TextStyle(color: Colors.grey)),
                Text("$userName 👋", style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Color(0xFF0F172A))),
                const SizedBox(height: 25),

                // Hero Card Status LDR [cite: 73]
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(25),
                    boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 20)],
                  ),
                  child: Row(
                    children: [
                      Icon(bright ? Icons.wb_sunny_rounded : Icons.nightlight_round, 
                        size: 40, color: bright ? Colors.orange : Colors.blue),
                      const SizedBox(width: 20),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text("Status Cahaya", style: TextStyle(color: Colors.grey, fontSize: 12)),
                          Text(bright ? "TERANG" : "GELAP", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 30),
                const Text("Kontrol Perangkat", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 15),

                GridView.count( 
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisCount: 2,
                  crossAxisSpacing: 15,
                  mainAxisSpacing: 15,
                  children: [
                    deviceCard("Lampu Utama", "relay1", r1, Icons.lightbulb_outline),
                    deviceCard("Kipas Angin", "relay2", r2, Icons.air),
                    deviceCard("Power Socket", "relay3", r3, Icons.power_settings_new),
                    
                    // Tombol Penjadwalan Modern 
                    GestureDetector(
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SchedulePage())),
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(25),
                          border: Border.all(color: Colors.grey.withOpacity(0.1)),
                        ),
                        child: const Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.calendar_today_rounded, color: Color(0xFF1DE9B6), size: 30),
                            SizedBox(height: 10),
                            Text("Jadwal", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class SchedulePage extends StatefulWidget {
  const SchedulePage({super.key});

  @override
  State<SchedulePage> createState() => _SchedulePageState();
}

class _SchedulePageState extends State<SchedulePage> {
  // Database Ref khusus untuk schedule 
  final _schedRef = FirebaseDatabase.instanceFor(
    app: Firebase.app(),
    databaseURL: 'https://smart-lamp-d9a80-default-rtdb.asia-southeast1.firebasedatabase.app/',
  ).ref('iot_project/schedule');

  TimeOfDay? onTime;
  TimeOfDay? offTime;

  @override
  void initState() {
    super.initState();
    _loadSchedule();
  }

  // Mengambil data jadwal dari Firebase saat halaman dibuka 
  void _loadSchedule() async {
    final snap = await _schedRef.get();
    if (snap.exists) {
      Map data = snap.value as Map;
      setState(() {
        if (data['on'] != null) onTime = _parseTime(data['on']);
        if (data['off'] != null) offTime = _parseTime(data['off']);
      });
    }
  }

  TimeOfDay _parseTime(String t) => TimeOfDay(hour: int.parse(t.split(":")[0]), minute: int.parse(t.split(":")[1]));

  Future pickTime(bool isOn) async {
    TimeOfDay? picked = await showTimePicker(context: context, initialTime: TimeOfDay.now()); 
    if (picked != null) {
      setState(() {
        if (isOn) onTime = picked; else offTime = picked;
      });
      // Simpan ke Firebase agar sinkron dengan alat 
      await _schedRef.update({isOn ? 'on' : 'off': "${picked.hour}:${picked.minute}"});
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(title: const Text("Pengaturan Jadwal"), backgroundColor: Colors.transparent, elevation: 0),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            _timeTile("Waktu Lampu Nyala", onTime, true, Icons.wb_sunny_outlined),
            const SizedBox(height: 16),
            _timeTile("Waktu Lampu Mati", offTime, false, Icons.nightlight_outlined),
          ],
        ),
      ),
    );
  }

  Widget _timeTile(String title, TimeOfDay? time, bool isOn, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.grey.withOpacity(0.1))),
      child: ListTile(
        leading: Icon(icon, color: const Color(0xFF1DE9B6)),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
        subtitle: Text(time?.format(context) ?? "--:--", style: const TextStyle(fontSize: 18)),
        trailing: IconButton(icon: const Icon(Icons.access_time), onPressed: () => pickTime(isOn)),
      ),
    );
  }
}