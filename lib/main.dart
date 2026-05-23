import 'dart:async';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:flutter_tts/flutter_tts.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

final FlutterLocalNotificationsPlugin notificationsPlugin =
    FlutterLocalNotificationsPlugin();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();

  const androidSettings =
      AndroidInitializationSettings('@mipmap/ic_launcher');

  await notificationsPlugin.initialize(
    const InitializationSettings(
      android: androidSettings,
    ),
  );

  runApp(const MyApp());
}

/// ================= APP =================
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
      ),
      home: const MainPage(),
    );
  }
}

/// ================= MAIN PAGE =================
class MainPage extends StatefulWidget {
  const MainPage({super.key});

  @override
  State<MainPage> createState() => _MainPageState();
}

class _MainPageState extends State<MainPage> {
  int currentIndex = 0;

  final List<Widget> pages = const [
    HomePage(),
    VoicePage(),
    SchedulePage(),
    
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: pages[currentIndex],

      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 20,
            )
          ],
        ),
        child: BottomNavigationBar(
          currentIndex: currentIndex,
          backgroundColor: Colors.white,
          selectedItemColor: Colors.deepPurple,
          unselectedItemColor: Colors.grey,
          elevation: 0,
          onTap: (i) {
            setState(() {
              currentIndex = i;
            });
          },
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.home_rounded),
              label: "Home",
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.mic_rounded),
              label: "Voice",
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.schedule_rounded),
              label: "Schedule",
            ),
          ],
        ),
      ),
    );
  }
}

/// ================= HOME PAGE =================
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

  @override
  void initState() {
    super.initState();

    speech = stt.SpeechToText();

    tts = FlutterTts();
    tts.setLanguage("id-ID");
    tts.setSpeechRate(0.5);
  }

  /// ================= NOTIFICATION =================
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

  /// ================= VOICE COMMAND =================
  void processCommand(String cmd) {

    if (cmd.contains("nyalakan lampu")) {

      db.update({
        'relay1': 1,
      });

      tts.speak("Lampu dinyalakan");
    }

    else if (cmd.contains("matikan lampu")) {

      db.update({
        'relay1': 0,
      });

      tts.speak("Lampu dimatikan");
    }

    else if (cmd.contains("nyalakan kipas")) {

      db.update({
        'relay2': 1,
      });

      tts.speak("Kipas dinyalakan");
    }

    else if (cmd.contains("matikan kipas")) {

      db.update({
        'relay2': 0,
      });

      tts.speak("Kipas dimatikan");
    }
  }

  /// ================= LISTEN =================
  void listen() async {

    if (!listening) {

      bool available = await speech.initialize();

      if (available) {

        setState(() {
          listening = true;
        });

        speech.listen(
          localeId: "id_ID",
          onResult: (result) {

            if (result.finalResult) {

              processCommand(
                result.recognizedWords.toLowerCase(),
              );

              speech.stop();

              setState(() {
                listening = false;
              });
            }
          },
        );
      }
    }

    else {

      speech.stop();

      setState(() {
        listening = false;
      });
    }
  }

  /// ================= CARD =================
  Widget modernCard(Widget child) {

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 10),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: child,
    );
  }

  /// ================= DEVICE CARD =================
  Widget deviceCard({
    required String title,
    required String subtitle,
    required int value,
    required IconData icon,
    required Function(bool) onChanged,
  }) {

    bool on = value == 1;

    return modernCard(
      Row(
        children: [

          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                colors: on
                    ? [
                        Colors.deepPurple,
                        Colors.purpleAccent,
                      ]
                    : [
                        Colors.grey.shade300,
                        Colors.grey.shade400,
                      ],
              ),
            ),
            child: Icon(
              icon,
              color: Colors.white,
              size: 28,
            ),
          ),

          const SizedBox(width: 15),

          Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [

                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 5),

                Text(
                  subtitle,
                  style: TextStyle(
                    color: Colors.grey.shade600,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),

          Switch(
            value: on,
            activeColor: Colors.deepPurple,
            onChanged: onChanged,
          )
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {

    return StreamBuilder(
      stream: db.onValue,
      builder: (context, snap) {

        if (!snap.hasData) {
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(),
            ),
          );
        }

        Map data =
            snap.data!.snapshot.value as Map;

        int ldr = int.tryParse(
              data['ldr_value'].toString(),
            ) ??
            0;

        int relay1 = data['relay1'] ?? 0;
        int relay2 = data['relay2'] ?? 0;
        int relay3 = data['relay3'] ?? 0;

        bool autoMode =
            data['mode_auto'] ?? false;

        bool bright = ldr > 800;

        /// ================= AUTO MODE =================
        if (autoMode) {

          if (lastBright == null) {
            lastBright = bright;
          }

          else if (lastBright != bright) {

            lastBright = bright;

            if (bright) {

              db.update({
                'relay1': 0,
              });

              notif(
                "Sensor Cahaya",
                "Kondisi terang, lampu dimatikan",
              );
            }

            else {

              db.update({
                'relay1': 1,
              });

              notif(
                "Sensor Cahaya",
                "Kondisi gelap, lampu dinyalakan",
              );
            }
          }
        }

        return Scaffold(

          backgroundColor:
              const Color(0xFFF5F7FB),

          floatingActionButton: Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                colors: [
                  Colors.deepPurple,
                  Colors.purpleAccent,
                ],
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.deepPurple
                      .withOpacity(0.4),
                  blurRadius: 20,
                ),
              ],
            ),
            child: FloatingActionButton(
              backgroundColor:
                  Colors.transparent,
              elevation: 0,
              onPressed: listen,
              child: Icon(
                listening
                    ? Icons.mic
                    : Icons.mic_none_rounded,
                color: Colors.white,
              ),
            ),
          ),

          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [

                /// ================= HEADER =================
                Row(
                  mainAxisAlignment:
                      MainAxisAlignment.spaceBetween,
                  children: [

                    Column(
                      crossAxisAlignment:
                          CrossAxisAlignment.start,
                      children: [

                        Text(
                          "Selamat Datang 👋",
                          style: TextStyle(
                            color:
                                Colors.grey.shade600,
                            fontSize: 15,
                          ),
                        ),

                        const SizedBox(height: 5),

                        const Text(
                          "Akbar",
                          style: TextStyle(
                            fontSize: 34,
                            fontWeight:
                                FontWeight.bold,
                          ),
                        ),
                      ],
                    ),

                    Container(
                      padding:
                          const EdgeInsets.all(15),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black
                                .withOpacity(0.05),
                            blurRadius: 10,
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.notifications_none_rounded,
                        size: 30,
                      ),
                    )
                  ],
                ),

                const SizedBox(height: 30),

                /// ================= SENSOR CARD =================
                Container(
                  padding:
                      const EdgeInsets.all(25),
                  decoration: BoxDecoration(
                    borderRadius:
                        BorderRadius.circular(30),
                    gradient:
                        const LinearGradient(
                      colors: [
                        Color(0xFF6D5DF6),
                        Color(0xFF8E7BFF),
                      ],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.deepPurple
                            .withOpacity(0.3),
                        blurRadius: 25,
                      )
                    ],
                  ),
                  child: Row(
                    children: [

                      Container(
                        padding:
                            const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white
                              .withOpacity(0.2),
                        ),
                        child: Icon(
                          bright
                              ? Icons
                                  .wb_sunny_rounded
                              : Icons
                                  .nights_stay_rounded,
                          size: 45,
                          color: Colors.white,
                        ),
                      ),

                      const SizedBox(width: 20),

                      Column(
                        crossAxisAlignment:
                            CrossAxisAlignment.start,
                        children: [

                          Text(
                            bright
                                ? "TERANG"
                                : "GELAP",
                            style:
                                const TextStyle(
                              color: Colors.white,
                              fontWeight:
                                  FontWeight.bold,
                              fontSize: 28,
                            ),
                          ),

                          const SizedBox(height: 5),

                          Text(
                            "$ldr lux",
                            style:
                                const TextStyle(
                              color: Colors.white70,
                              fontSize: 16,
                            ),
                          ),
                        ],
                      )
                    ],
                  ),
                ),

                const SizedBox(height: 25),

                /// ================= AUTO MODE =================
                modernCard(
                  Row(
                    children: [

                      Container(
                        padding:
                            const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient:
                              LinearGradient(
                            colors: autoMode
                                ? [
                                    Colors
                                        .deepPurple,
                                    Colors
                                        .purpleAccent,
                                  ]
                                : [
                                    Colors.grey
                                        .shade300,
                                    Colors.grey
                                        .shade400,
                                  ],
                          ),
                        ),
                        child: const Icon(
                          Icons.auto_mode_rounded,
                          color: Colors.white,
                        ),
                      ),

                      const SizedBox(width: 15),

                      Expanded(
                        child: Column(
                          crossAxisAlignment:
                              CrossAxisAlignment
                                  .start,
                          children: [

                            const Text(
                              "Mode Otomatis",
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight:
                                    FontWeight
                                        .bold,
                              ),
                            ),

                            const SizedBox(
                                height: 5),

                            Text(
                              autoMode
                                  ? "Sensor aktif"
                                  : "Sensor nonaktif",
                              style: TextStyle(
                                color: Colors
                                    .grey.shade600,
                              ),
                            ),
                          ],
                        ),
                      ),

                      Switch(
                        value: autoMode,
                        activeColor:
                            Colors.deepPurple,
                        onChanged: (v) {

                          db.update({
                            'mode_auto': v,
                          });
                        },
                      )
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                const Text(
                  "Perangkat",
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight:
                        FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 10),

                deviceCard(
                  title: "Lampu",
                  subtitle: relay1 == 1
                      ? "Aktif"
                      : "Tidak Aktif",
                  value: relay1,
                  icon:
                      Icons.lightbulb_rounded,
                  onChanged: (v) {

                    db.update({
                      'relay1': v ? 1 : 0,
                    });
                  },
                ),

                deviceCard(
                  title: "Kipas",
                  subtitle: relay2 == 1
                      ? "Aktif"
                      : "Tidak Aktif",
                  value: relay2,
                  icon: Icons.air_rounded,
                  onChanged: (v) {

                    db.update({
                      'relay2': v ? 1 : 0,
                    });
                  },
                ),

                deviceCard(
                  title: "Cadangan",
                  subtitle: relay3 == 1
                      ? "Aktif"
                      : "Tidak Aktif",
                  value: relay3,
                  icon:
                      Icons.power_rounded,
                  onChanged: (v) {

                    db.update({
                      'relay3': v ? 1 : 0,
                    });
                  },
                ),

                const SizedBox(height: 100),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// ================= VOICE PAGE =================
class VoicePage extends StatefulWidget {
  const VoicePage({super.key});

  @override
  State<VoicePage> createState() =>
      _VoicePageState();
}

class _VoicePageState
    extends State<VoicePage> {

  final db = FirebaseDatabase.instanceFor(
    app: Firebase.app(),
    databaseURL:
        'https://smart-lamp-d9a80-default-rtdb.asia-southeast1.firebasedatabase.app/',
  ).ref('iot_project');

  late stt.SpeechToText speech;
  late FlutterTts tts;

  bool listening = false;

  String text =
      "Tekan tombol microphone";

  @override
  void initState() {
    super.initState();

    speech = stt.SpeechToText();

    tts = FlutterTts();
    tts.setLanguage("id-ID");
  }

  /// ================= PROCESS COMMAND =================
  void processCommand(String cmd) {

    if (cmd.contains("nyalakan lampu")) {

      db.update({
        'relay1': 1,
      });

      tts.speak("Lampu dinyalakan");
    }

    else if (cmd.contains("matikan lampu")) {

      db.update({
        'relay1': 0,
      });

      tts.speak("Lampu dimatikan");
    }

    else if (cmd.contains("nyalakan kipas")) {

      db.update({
        'relay2': 1,
      });

      tts.speak("Kipas dinyalakan");
    }

    else if (cmd.contains("matikan kipas")) {

      db.update({
        'relay2': 0,
      });

      tts.speak("Kipas dimatikan");
    }

    else {

      tts.speak(
        "Perintah tidak dikenali",
      );
    }
  }

  /// ================= START LISTEN =================
  void startListening() async {

    if (!listening) {

      bool available =
          await speech.initialize();

      if (available) {

        setState(() {
          listening = true;
          text = "Mendengarkan...";
        });

        speech.listen(
          localeId: "id_ID",

          onResult: (result) {

            setState(() {
              text =
                  result.recognizedWords;
            });

            if (result.finalResult) {

              processCommand(
                result.recognizedWords
                    .toLowerCase(),
              );

              speech.stop();

              setState(() {
                listening = false;
              });
            }
          },
        );
      }
    }

    else {

      speech.stop();

      setState(() {
        listening = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {

    return Scaffold(
      backgroundColor:
          const Color(0xFFF5F7FB),

      body: Center ( 
      child: SafeArea(
        child: Padding(
          padding:
              const EdgeInsets.all(25),
          child: Column(
            mainAxisAlignment:
                MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [

              AnimatedContainer(
                duration:
                    const Duration(
                        milliseconds: 300),

                width: listening
                    ? 250
                    : 200,

                height: listening
                    ? 250
                    : 200,

                decoration: BoxDecoration(
                  shape: BoxShape.circle,

                  gradient:
                      const LinearGradient(
                    colors: [
                      Colors.deepPurple,
                      Colors.purpleAccent,
                    ],
                  ),

                  boxShadow: [
                    BoxShadow(
                      color: Colors
                          .deepPurple
                          .withOpacity(0.4),

                      blurRadius:
                          listening
                              ? 40
                              : 20,
                    )
                  ],
                ),

                child: IconButton(
                  onPressed:
                      startListening,

                  icon: Icon(
                    listening
                        ? Icons.mic
                        : Icons.mic_none,

                    size: 80,
                    color: Colors.white,
                  ),
                ),
              ),

              const SizedBox(height: 40),

              Text(
                text,
                textAlign: TextAlign.center,

                style: const TextStyle(
                  fontSize: 22,
                  fontWeight:
                      FontWeight.bold,
                ),
              ),

              const SizedBox(height: 20),

              const Text(
                "Contoh:\nNyalakan lampu\nMatikan kipas",

                textAlign:
                    TextAlign.center,

                style: TextStyle(
                  color: Colors.grey,
                  fontSize: 16,
                ),
              )
            ],
          ),
        ),
      ),
      ),
    );
  }
}

/// ================= SCHEDULE PAGE =================
class SchedulePage extends StatefulWidget {
  const SchedulePage({super.key});

  @override
  State<SchedulePage> createState() =>
      _SchedulePageState();
}

class _SchedulePageState
    extends State<SchedulePage> {

  final db = FirebaseDatabase.instanceFor(
    app: Firebase.app(),
    databaseURL:
        'https://smart-lamp-d9a80-default-rtdb.asia-southeast1.firebasedatabase.app/',
  ).ref('iot_project');

  TimeOfDay? onTime;
  TimeOfDay? offTime;

  Timer? timer;

  @override
  void initState() {
    super.initState();

    timer = Timer.periodic(
      const Duration(seconds: 1),
      (_) => checkSchedule(),
    );
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  /// ================= CHECK SCHEDULE =================
  void checkSchedule() {

    final now = TimeOfDay.now();

    if (onTime != null) {

      if (now.hour == onTime!.hour &&
          now.minute == onTime!.minute) {

        db.update({
          'relay1': 1,
        });
      }
    }

    if (offTime != null) {

      if (now.hour == offTime!.hour &&
          now.minute == offTime!.minute) {

        db.update({
          'relay1': 0,
        });
      }
    }
  }

  /// ================= PICK TIME =================
  Future pickTime(bool isOn) async {

    TimeOfDay? picked =
        await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );

    if (picked != null) {

      setState(() {

        if (isOn) {

          onTime = picked;

          db.update({
            'schedule_on':
                '${picked.hour}:${picked.minute}',
          });
        }

        else {

          offTime = picked;

          db.update({
            'schedule_off':
                '${picked.hour}:${picked.minute}',
          });
        }
      });
    }
  }

  Widget scheduleCard({
    required String title,
    required String time,
    required Color color,
    required VoidCallback onTap,
  }) {

    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius:
            BorderRadius.circular(25),
        boxShadow: [
          BoxShadow(
            color:
                Colors.black.withOpacity(0.05),
            blurRadius: 20,
          )
        ],
      ),
      child: Row(
        children: [

          Container(
            width: 15,
            height: 15,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
            ),
          ),

          const SizedBox(width: 15),

          Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [

                Text(
                  title,
                  style: const TextStyle(
                    fontWeight:
                        FontWeight.bold,
                    fontSize: 18,
                  ),
                ),

                const SizedBox(height: 10),

                Text(
                  time,
                  style: const TextStyle(
                    fontSize: 35,
                    fontWeight:
                        FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),

          ElevatedButton(
            onPressed: onTap,
            style: ElevatedButton.styleFrom(
              backgroundColor:
                  Colors.deepPurple,
            ),
            child: const Text(
              "Pilih",
              style:
                  TextStyle(color: Colors.white),
            ),
          )
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {

    return Scaffold(
      backgroundColor:
          const Color(0xFFF5F7FB),

      appBar: AppBar(
        backgroundColor:
            Colors.transparent,
        elevation: 0,
        title: const Text(
          "Schedule Lampu",
          style: TextStyle(
            color: Colors.black,
          ),
        ),
      ),

      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [

            scheduleCard(
              title: "Lampu Nyala",
              time: onTime == null
                  ? "--:--"
                  : onTime!.format(context),
              color: Colors.green,
              onTap: () {
                pickTime(true);
              },
            ),

            scheduleCard(
              title: "Lampu Mati",
              time: offTime == null
                  ? "--:--"
                  : offTime!.format(context),
              color: Colors.red,
              onTap: () {
                pickTime(false);
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// ================= SETTINGS PAGE =================
