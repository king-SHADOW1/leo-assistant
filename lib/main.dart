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

void main() => runApp(const LeoApp());

class LeoApp extends StatelessWidget {
  const LeoApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(debugShowCheckedModeBanner: false, theme: ThemeData.dark(), home: LeoHome());
}

class LeoHome extends StatefulWidget { @override State<LeoHome> createState() => _LeoHomeState(); }

class _LeoHomeState extends State<LeoHome> with SingleTickerProviderStateMixin {
  final SpeechToText speech = SpeechToText();
  final FlutterTts tts = FlutterTts();
  String heard = "قول: ليو افتح التيك توك";
  String aiReply = "";
  bool listening = false;
  bool bgOn = false;
  late AnimationController anim;

  @override
  void initState() {
    super.initState();
    anim = AnimationController(vsync: this, duration: Duration(milliseconds: 800))..repeat(reverse: true);
    initPerms();
  }

  Future<void> initPerms() async {
    await [Permission.microphone, Permission.camera, Permission.phone, Permission.contacts, Permission.notification].request();
    await tts.setLanguage("ar-EG");
    await tts.setSpeechRate(1.0);
  }

  Future<void> speak(String t) async { await tts.speak(t); }

  Future<void> listen() async {
    bool avail = await speech.initialize(onStatus: (s) {
      if (s == "notListening" && listening) Future.delayed(Duration(milliseconds: 500), () { if (listening) listen(); });
    });
    if (!avail) return;
    setState(() { listening = true; heard = "بسمعك..."; });
    await speech.listen(localeId: "ar_EG", listenMode: ListenMode.dictation, listenFor: Duration(seconds: 60), pauseFor: Duration(seconds: 3), onResult: (r) {
      if (r.finalResult) { setState(() { heard = r.recognizedWords; }); doCommand(r.recognizedWords.toLowerCase()); }
    });
  }

  void stopListen() { setState(() { listening = false; }); speech.stop(); }

  // زرار ظبط الخلفية - بيوديك للاعدادات زي Mi Control Center
  Future<void> fixBackground() async {
    speak("حاضر، هوديك للاعدادات عشان تشغلني في الخلفية");
    try {
      final battery = AndroidIntent(action: 'android.settings.REQUEST_IGNORE_BATTERY_OPTIMIZATIONS', data: 'package:com.leo.app');
      await battery.launch();
    } catch (e) {}
    await Future.delayed(Duration(seconds: 1));
    try {
      final overlay = AndroidIntent(action: 'android.settings.action.MANAGE_OVERLAY_PERMISSION', data: 'package:com.leo.app');
      await overlay.launch();
    } catch (e) {}
    speak("دوس سماح في الصفحتين دول، وانا هفضل شغال ومش هموت");
  }

  Future<void> openApp(String package, String fallbackUrl, String name) async {
    try {
      final i2 = AndroidIntent(action: 'android.intent.action.MAIN', package: package, category: 'android.intent.category.LAUNCHER');
      await i2.launch();
      speak("حاضر، بفتح $name");
    } catch (e) {
      await launchUrl(Uri.parse(fallbackUrl), mode: LaunchMode.externalApplication);
    }
  }

  Future<void> callPerson(String cmd) async {
    String name = cmd.replaceAll("رن", "").replaceAll("اتصل", "").replaceAll("على", "").replaceAll("بـ", "").replaceAll("ب", "").trim();
    if (name.isEmpty || name == "ليو") { speak("ارن على مين؟"); return; }
    speak("حاضر، برن على $name");
    try {
      if (await FlutterContacts.requestPermission()) {
        List<Contact> contacts = await FlutterContacts.getContacts(withProperties: true);
        for (var c in contacts) {
          if (c.displayName.contains(name) || name.contains(c.displayName.split(" ").first)) {
            if (c.phones.isNotEmpty) { await launchUrl(Uri.parse("tel:${c.phones.first.number}")); return; }
          }
        }
      }
    } catch (e) {}
    speak("ملقيتش $name في جهات الاتصال");
  }

  Future<void> askAI(String q) async {
    setState(() { aiReply = "ليو بيفكر..."; });
    try {
      var res = await http.post(Uri.parse("https://generativelanguage.googleapis.com/v1beta/models/gemini-2.0-flash:generateContent?key=$geminiKey"),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({"contents": [{"parts": [{"text": "انت ليو، مساعد مصري ذكي، بتتكلم بالعامية المصرية باختصار وود. المستخدم بيقول: $q"}]}]}));
      var data = jsonDecode(res.body);
      String reply = data['candidates'][0]['content']['parts'][0]['text'];
      setState(() { aiReply = reply; });
      speak(reply);
    } catch (e) { setState(() { aiReply = "النت مش شغال للـ AI، بس الاوامر شغالة"; }); }
  }

  Future<void> doCommand(String cmd) async {
    cmd = cmd.replaceAll("يا ليو", "ليو").replaceAll("ليو", "").trim();
    if (cmd.contains("تيك توك") || cmd.contains("تك توك")) {
      if (cmd.contains("ابحث") || cmd.contains("على")) {
        String q = cmd.replaceAll("ابحث", "").replaceAll("في", "").replaceAll("تيك توك", "").replaceAll("تك توك", "").replaceAll("عن", "").replaceAll("على", "").trim();
        if (q.isNotEmpty) { speak("ببحث في التيك توك عن $q"); await launchUrl(Uri.parse("https://www.tiktok.com/search?q=${Uri.encodeComponent(q)}"), mode: LaunchMode.externalApplication); return; }
      }
      await openApp("com.zhiliaoapp.musically", "https://www.tiktok.com", "التيك توك"); return;
    }
    if (cmd.contains("واتس")) { await openApp("com.whatsapp", "https://wa.me/", "الواتس"); return; }
    if (cmd.contains("يوتيوب")) { await openApp("com.google.android.youtube", "https://youtube.com", "اليوتيوب"); return; }
    if (cmd.contains("انستا")) { await openApp("com.instagram.android", "https://instagram.com", "الانستا"); return; }
    if (cmd.contains("فيس")) { await openApp("com.facebook.katana", "https://facebook.com", "الفيس"); return; }
    if (cmd.contains("كاميرا") || cmd.contains("صور")) { speak("بفتح الكاميرا"); const i = AndroidIntent(action: 'android.media.action.IMAGE_CAPTURE'); await i.launch(); return; }
    if (cmd.contains("اعدادات") || cmd.contains("ضبط")) { speak("بفتح الاعدادات"); const i = AndroidIntent(action: 'android.settings.SETTINGS'); await i.launch(); return; }
    if (cmd.contains("منبه") || cmd.contains("المنبه")) {
      RegExp r = RegExp(r'(\d+)'); var m = r.firstMatch(cmd); int hour = m != null ? int.parse(m.group(0)!) : 7;
      speak("حاضر، ظبطت المنبه على $hour");
      final i = AndroidIntent(action: 'android.intent.action.SET_ALARM', arguments: {'android.intent.extra.alarm.HOUR': hour, 'android.intent.extra.alarm.MINUTES': 0, 'android.intent.extra.alarm.MESSAGE': 'منبه ليو'});
      await i.launch(); return;
    }
    if (cmd.contains("فلاش") || cmd.contains("كشاف")) {
      if (cmd.contains("اقفل") || cmd.contains("اطفي")) { await TorchLight.disableTorch(); speak("قفلت الفلاش"); } else { await TorchLight.enableTorch(); speak("شغلت الفلاش"); } return;
    }
    if (cmd.contains("رن") || cmd.contains("اتصل")) { await callPerson(cmd); return; }
    await askAI(cmd);
  }

  Widget glassBox({required Widget child}) {
    return Container(decoration: BoxDecoration(color: Colors.white.withOpacity(0.08), borderRadius: BorderRadius.circular(24), border: Border.all(color: Colors.white.withOpacity(0.2))), child: child);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(body: Container(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF0F0C29), Color(0xFF302B63), Color(0xFF24243E)])), child: SafeArea(child: Padding(padding: EdgeInsets.all(20), child: Column(children: [
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Text("LEO ✨", style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, letterSpacing: 2)),
        glassBox(child: Padding(padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8), child: Row(children: [Icon(Icons.circle, color: bgOn ? Colors.green : Colors.grey, size: 10), SizedBox(width: 6), Text(bgOn ? "في الخلفية" : "مش في الخلفية", style: TextStyle(fontSize: 12))]))),
      ]),
      Spacer(),
      AnimatedBuilder(animation: anim, builder: (_, __) => Container(width: 180 + (listening ? anim.value * 25 : 0), height: 180 + (listening ? anim.value * 25 : 0), decoration: BoxDecoration(shape: BoxShape.circle, gradient: RadialGradient(colors: [Color(0xFFA855F7).withOpacity(0.9), Color(0xFF06B6D4).withOpacity(0.6), Colors.transparent]), boxShadow: [BoxShadow(color: Color(0xFFA855F7).withOpacity(0.5), blurRadius: 50, spreadRadius: 10)]), child: Center(child: Icon(Icons.mic, size: 70, color: Colors.white))))),
      SizedBox(height: 24),
      glassBox(child: Padding(padding: EdgeInsets.all(16), child: Column(children: [
        Text(heard, textAlign: TextAlign.center, style: TextStyle(fontSize: 17, color: Colors.white)),
        if (aiReply.isNotEmpty) ...[SizedBox(height: 10), Text(aiReply, textAlign: TextAlign.center, style: TextStyle(fontSize: 14, color: Colors.white70))],
      ]))),
      SizedBox(height: 20),
      Row(children: [
        Expanded(child: ElevatedButton(onPressed: listening ? stopListen : listen, style: ElevatedButton.styleFrom(backgroundColor: Color(0xFFA855F7), padding: EdgeInsets.symmetric(vertical: 16), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20))), child: Text(listening ? "وقف ⏹️" : "🎤 كلم ليو", style: TextStyle(fontSize: 17)))),
        SizedBox(width: 12),
        Expanded(child: ElevatedButton(onPressed: () async { setState(() { bgOn = !bgOn; }); if (bgOn) { speak("انا كده شغال في الخلفية"); listen(); } else { stopListen(); } }, style: ElevatedButton.styleFrom(backgroundColor: Colors.white.withOpacity(0.15), padding: EdgeInsets.symmetric(vertical: 16), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20))), child: Text(bgOn ? "اقفل الخلفية" : "شغل في الخلفية", style: TextStyle(fontSize: 15)))),
      ]),
      SizedBox(height: 10),
      SizedBox(width: double.infinity, child: ElevatedButton(onPressed: fixBackground, style: ElevatedButton.styleFrom(backgroundColor: Colors.orange.withOpacity(0.9), padding: EdgeInsets.symmetric(vertical: 14), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20))), child: Text("⚙️ ظبط الخلفية - وديني الاعدادات", style: TextStyle(fontSize: 15, color: Colors.white)))),
      SizedBox(height: 16),
      Text("جرب: ليو رن على محمد • ليو افتح التيك توك • ليو اظبط المنبه 7 • ليو ايه هي عاصمة مصر؟", textAlign: TextAlign.center, style: TextStyle(color: Colors.white54, fontSize: 12)),
            Spacer(),
    ])),
    )))),
  );
  }
}
