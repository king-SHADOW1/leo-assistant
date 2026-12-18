import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:torch_light/torch_light.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:android_intent_plus/android_intent.dart';

void main() => runApp(const LeoApp());

class LeoApp extends StatelessWidget {
  const LeoApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(debugShowCheckedModeBanner: false, theme: ThemeData.dark(), home: LeoHome());
}

class LeoHome extends StatefulWidget { @override State<LeoHome> createState() => _LeoHomeState(); }

class _LeoHomeState extends State<LeoHome> {
  final SpeechToText speech = SpeechToText();
  final FlutterTts tts = FlutterTts();
  String heard = "دوس على المايك وقول: ليو افتح الكاميرا";
  bool listening = false;

  @override
  void initState() { super.initState(); initPerms(); }
  Future<void> initPerms() async {
    await [Permission.microphone, Permission.camera, Permission.phone, Permission.contacts].request();
    await tts.setLanguage("ar-EG");
  }

  Future<void> speak(String t) async { await tts.speak(t); }

  Future<void> listen() async {
    bool avail = await speech.initialize();
    if (!avail) { setState(() => heard = "المايك مش شغال، اديله صلاحية"); return; }
    setState(() { listening = true; heard = "بسمعك..."; });
    await speech.listen(localeId: "ar_EG", onResult: (r) {
      if (r.finalResult) { setState(() { heard = r.recognizedWords; listening = false; }); doCommand(r.recognizedWords.toLowerCase()); }
    });
  }

  Future<void> doCommand(String cmd) async {
    cmd = cmd.replaceAll("ليو", "").replaceAll("يا", "").trim();
    if (cmd.contains("كاميرا") || cmd.contains("صورة") || cmd.contains("صورني")) {
      speak("حاضر بفتح الكاميرا");
      const intent = AndroidIntent(action: 'android.media.action.IMAGE_CAPTURE');
      await intent.launch(); return;
    }
    if (cmd.contains("اعدادات") || cmd.contains("ضبط")) {
      speak("حاضر بفتح الاعدادات");
      const intent = AndroidIntent(action: 'android.settings.SETTINGS');
      await intent.launch(); return;
    }
    if (cmd.contains("بابا")) {
      speak("حاضر برن على بابا");
      // غير الرقم هنا لرقم بابا
      await launchUrl(Uri.parse("tel:+201000000000")); return;
    }
    if (cmd.contains("تيك توك") || cmd.contains("تك توك")) {
      String q = cmd.replaceAll("ابحث", "").replaceAll("في", "").replaceAll("تيك توك", "").replaceAll("تك توك", "").replaceAll("عن", "").replaceAll("على", "").trim();
      if (q.isEmpty) q = "قطط";
      speak("حاضر ببحث في التيك توك عن $q");
      await launchUrl(Uri.parse("https://www.tiktok.com/search?q=${Uri.encodeComponent(q)}"), mode: LaunchMode.externalApplication); return;
    }
    if (cmd.contains("فلاش") || cmd.contains("كشاف")) {
      if (cmd.contains("اقفل") || cmd.contains("اطفي")) { await TorchLight.disableTorch(); speak("قفلت الفلاش"); }
      else { await TorchLight.enableTorch(); speak("شغلت الفلاش"); } return;
    }
    if (cmd.contains("واتس")) { speak("بفتح الواتس"); await launchUrl(Uri.parse("https://wa.me/"), mode: LaunchMode.externalApplication); return; }
    if (cmd.contains("يوتيوب")) { speak("بفتح اليوتيوب"); await launchUrl(Uri.parse("https://youtube.com"), mode: LaunchMode.externalApplication); return; }
    speak("مفهمتش، قول: افتح الكاميرا، او رن على بابا");
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(backgroundColor: Color(0xFF050508), body: SafeArea(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      Container(width: 130, height: 130, decoration: BoxDecoration(shape: BoxShape.circle, gradient: LinearGradient(colors: [Color(0xFFA855F7), Color(0xFF06B6D4)])), child: Icon(Icons.mic, color: Colors.white, size: 65)),
      SizedBox(height: 20), Text("LEO", style: TextStyle(fontSize: 34, fontWeight: FontWeight.w900, letterSpacing: 6)),
      Padding(padding: EdgeInsets.all(22), child: Text(heard, textAlign: TextAlign.center, style: TextStyle(fontSize: 18, color: Colors.white70))),
      ElevatedButton(onPressed: listen, style: ElevatedButton.styleFrom(backgroundColor: Color(0xFFA855F7), padding: EdgeInsets.symmetric(horizontal: 44, vertical: 16), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30))), child: Text(listening ? "بسمعك..." : "🎤 كلم ليو", style: TextStyle(fontSize: 19))),
      SizedBox(height: 28), Text("جرب تقول:", style: TextStyle(color: Colors.white54)),
      Padding(padding: EdgeInsets.symmetric(horizontal: 24, vertical: 8), child: Text("ليو افتح الكاميرا • ليو رن على بابا • ليو ابحث في التيك توك على قطط • ليو شغل الفلاش", textAlign: TextAlign.center, style: TextStyle(color: Colors.white38))),
    ])));
  }
}
