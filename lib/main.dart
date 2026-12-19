import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:torch_light/torch_light.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:android_intent_plus/android_intent.dart';
import 'package:flutter_contacts/flutter_contacts.dart';
import 'package:http/http.dart' as http;

String geminiKey = "AQ.Ab8RN6L-n_5StpSdpH18t_o9qTeccmx1XPgCb0-MNakYgNKAbw";

void main() {
  runApp(LeoApp());
}

class LeoApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: LeoHome(),
    );
  }
}

class LeoHome extends StatefulWidget {
  @override
  State<LeoHome> createState() => LeoState();
}

class LeoState extends State<LeoHome> {
  SpeechToText speech = SpeechToText();
  FlutterTts tts = FlutterTts();
  String heard = "قول: ليو افتح التيك توك";
  String aiReply = "";
  bool listening = false;
  bool bgOn = false;

  @override
  void initState() {
    super.initState();
    initPerms();
  }

  Future<void> initPerms() async {
    await Permission.microphone.request();
    await Permission.camera.request();
    await Permission.phone.request();
    await Permission.contacts.request();
    await tts.setLanguage("ar-EG");
  }

  Future<void> speak(String t) async {
    await tts.speak(t);
  }

  Future<void> listen() async {
    bool avail = await speech.initialize();
    if (avail == false) return;
    setState(() {
      listening = true;
      heard = "بسمعك...";
    });
    await speech.listen(
      localeId: "ar_EG",
      onResult: (r) {
        if (r.finalResult) {
          setState(() {
            heard = r.recognizedWords;
          });
          doCommand(r.recognizedWords.toLowerCase());
        }
      },
    );
  }

  void stopListen() {
    setState(() {
      listening = false;
    });
    speech.stop();
  }

  Future<void> fixBackground() async {
    speak("هوديك للاعدادات عشان تشغلني في الخلفية");
    try {
      AndroidIntent i1 = AndroidIntent(
        action: 'android.settings.REQUEST_IGNORE_BATTERY_OPTIMIZATIONS',
        data: 'package:com.leo.app',
      );
      await i1.launch();
    } catch (e) {}
    try {
      AndroidIntent i2 = AndroidIntent(
        action: 'android.settings.action.MANAGE_OVERLAY_PERMISSION',
        data: 'package:com.leo.app',
      );
      await i2.launch();
    } catch (e) {}
  }

  Future<void> openApp(String pkg, String url, String name) async {
    try {
      AndroidIntent intent = AndroidIntent(
        action: 'android.intent.action.MAIN',
        package: pkg,
        category: 'android.intent.category.LAUNCHER',
      );
      await intent.launch();
      speak("بفتح $name");
    } catch (e) {
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    }
  }

  Future<void> callPerson(String cmd) async {
    String name = cmd.replaceAll("رن", "").replaceAll("اتصل", "").replaceAll("على", "").trim();
    if (name.isEmpty) {
      speak("ارن على مين");
      return;
    }
    speak("برن على $name");
    try {
      bool ok = await FlutterContacts.requestPermission();
      if (ok) {
        List<Contact> list = await FlutterContacts.getContacts(withProperties: true);
        for (Contact c in list) {
          if (c.displayName.contains(name)) {
            if (c.phones.isNotEmpty) {
              await launchUrl(Uri.parse("tel:${c.phones.first.number}"));
              return;
            }
          }
        }
      }
    } catch (e) {}
    speak("ملقيتش $name");
  }

  Future<void> askAI(String q) async {
    setState(() {
      aiReply = "ليو بيفكر...";
    });
    try {
      Map<String, dynamic> body = {};
      body["contents"] = [];
      Map<String, dynamic> part = {};
      part["text"] = "انت ليو مساعد مصري ذكي بتتكلم بالعامية باختصار. المستخدم بيقول: $q";
      Map<String, dynamic> partWrap = {};
      partWrap["parts"] = [part];
      body["contents"] = [partWrap];
      var res = await http.post(
        Uri.parse("https://generativelanguage.googleapis.com/v1beta/models/gemini-2.0-flash:generateContent?key=$geminiKey"),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode(body),
      );
      var data = jsonDecode(res.body);
      String reply = data['candidates'][0]['content']['parts'][0]['text'];
      setState(() {
        aiReply = reply;
      });
      speak(reply);
    } catch (e) {
      setState(() {
        aiReply = "النت مش شغال لل AI";
      });
    }
  }

  Future<void> doCommand(String cmd) async {
    cmd = cmd.replaceAll("ليو", "").trim();
    if (cmd.contains("تيك توك")) {
      await openApp("com.zhiliaoapp.musically", "https://www.tiktok.com", "التيك توك");
      return;
    }
    if (cmd.contains("واتس")) {
      await openApp("com.whatsapp", "https://wa.me/", "الواتس");
      return;
    }
    if (cmd.contains("يوتيوب")) {
      await openApp("com.google.android.youtube", "https://youtube.com", "اليوتيوب");
      return;
    }
    if (cmd.contains("انستا")) {
      await openApp("com.instagram.android", "https://instagram.com", "الانستا");
      return;
    }
    if (cmd.contains("فيس")) {
      await openApp("com.facebook.katana", "https://facebook.com", "الفيس");
      return;
    }
    if (cmd.contains("كاميرا")) {
      speak("بفتح الكاميرا");
      AndroidIntent i = AndroidIntent(action: 'android.media.action.IMAGE_CAPTURE');
      await i.launch();
      return;
    }
    if (cmd.contains("اعدادات")) {
      speak("بفتح الاعدادات");
      AndroidIntent i = AndroidIntent(action: 'android.settings.SETTINGS');
      await i.launch();
      return;
    }
    if (cmd.contains("منبه")) {
      speak("ظبطت المنبه على 7");
      AndroidIntent i = AndroidIntent(
        action: 'android.intent.action.SET_ALARM',
        arguments: {'android.intent.extra.alarm.HOUR': 7, 'android.intent.extra.alarm.MINUTES': 0},
      );
      await i.launch();
      return;
    }
    if (cmd.contains("فلاش")) {
      if (cmd.contains("اقفل")) {
        await TorchLight.disableTorch();
        speak("قفلت الفلاش");
      } else {
        await TorchLight.enableTorch();
        speak("شغلت الفلاش");
      }
      return;
    }
    if (cmd.contains("رن") || cmd.contains("اتصل")) {
      await callPerson(cmd);
      return;
    }
    await askAI(cmd);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color(0xFF0F0C29),
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.all(20),
          child: Column(
            children: [
              Text("LEO", style: TextStyle(fontSize: 30, fontWeight: FontWeight.w900, color: Colors.white)),
              SizedBox(height: 40),
              Container(
                width: 160,
                height: 160,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Color(0xFFA855F7),
                ),
                child: Icon(Icons.mic, size: 70, color: Colors.white),
              ),
              SizedBox(height: 30),
              Container(
                width: double.infinity,
                padding: EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(heard, textAlign: TextAlign.center, style: TextStyle(color: Colors.white, fontSize: 17)),
              ),
              SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white10,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(aiReply, textAlign: TextAlign.center, style: TextStyle(color: Colors.white70, fontSize: 14)),
              ),
              SizedBox(height: 20),
              ElevatedButton(
                onPressed: listening ? stopListen : listen,
                child: Text(listening ? "وقف" : "كلم ليو", style: TextStyle(fontSize: 18)),
              ),
              SizedBox(height: 12),
              ElevatedButton(
                onPressed: () {
                  setState(() {
                    bgOn = !bgOn;
                  });
                  if (bgOn) {
                    listen();
                  } else {
                    stopListen();
                  }
                },
                child: Text(bgOn ? "اقفل الخلفية" : "شغل في الخلفية"),
              ),
              SizedBox(height: 12),
              ElevatedButton(
                onPressed: fixBackground,
                style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
                child: Text("ظبط الخلفية - وديني الاعدادات"),
              ),
              SizedBox(height: 20),
              Text("جرب: ليو رن على محمد - ليو افتح التيك توك", textAlign: TextAlign.center, style: TextStyle(color: Colors.white54, fontSize: 12)),
            ],
          ),
        ),
      ),
    );
  }
}
