import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:phone_state/phone_state.dart';
import 'package:telephony/telephony.dart';
import 'package:permission_handler/permission_handler.dart';

void main() {
  runApp(const MaterialApp(home: SimBridgeApp(), debugShowCheckedModeBanner: false));
}

class SimBridgeApp extends StatefulWidget {
  const SimBridgeApp({super.key});
  @override
  State<SimBridgeApp> createState() => _SimBridgeAppState();
}

class _SimBridgeAppState extends State<SimBridgeApp> {
  final String dbUrl = "https://mysim-b2ae5-default-rtdb.firebaseio.com";
  final Telephony telephony = Telephony.instance;
  String status = "في انتظار الصلاحيات...";
  String lastEvent = "لا يوجد نشاط بعد";

  @override
  void initState() {
    super.initState();
    initAll();
  }

  Future<void> initAll() async {
    await [Permission.phone, Permission.sms].request();
    setState(() => status = "شغّال ومرتبط بالآيفون");

    PhoneState.stream.listen((PhoneState event) {
      if (event.status == PhoneStateStatus.CALL_INCOMING) {
        String num = event.number ?? "رقم مخفي";
        sendData("call", {"number": num, "status": "ringing", "time": DateTime.now().toIso8601String()});
        setState(() => lastEvent = "مكالمة واردة: $num");
      } else if (event.status == PhoneStateStatus.CALL_ENDED) {
        sendData("call", {"status": "ended", "time": DateTime.now().toIso8601String()});
      }
    });

    telephony.listenIncomingSms(
      onNewMessage: (SmsMessage message) {
        String sender = message.address ?? "مرسل غير معروف";
        String body = message.body ?? "";
        sendData("sms", {"sender": sender, "body": body, "time": DateTime.now().toIso8601String()});
        setState(() => lastEvent = "رسالة من: $sender");
      },
      listenInBackground: false,
    );
  }

  Future<void> sendData(String node, Map<String, dynamic> data) async {
    try {
      await http.put(Uri.parse("$dbUrl/$node.json"), body: jsonEncode(data));
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.cell_tower, color: Colors.greenAccent, size: 70),
              const SizedBox(height: 20),
              Text(status, style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
              const SizedBox(height: 15),
              Text(lastEvent, style: const TextStyle(color: Colors.grey, fontSize: 16), textAlign: TextAlign.center),
            ],
          ),
        ),
      ),
    );
  }
}
