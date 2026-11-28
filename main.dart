import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:livekit_client/livekit_client.dart';

const String BACKEND_BASE_URL = 'https://YOUR-BACKEND.onrender.com';
const String LIVEKIT_WS_URL = 'wss://YOUR_PROJECT.livekit.cloud';

void main() => runApp(const ChatMotosApp());

class ChatMotosApp extends StatelessWidget {
  const ChatMotosApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'CHATMOTOS',
    theme: ThemeData.dark().copyWith(
      colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF147DCE), brightness: Brightness.dark),
      scaffoldBackgroundColor: const Color(0xFF081321),
    ),
    home: const HomePage(),
  );
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final nameController = TextEditingController();
  final codeController = TextEditingController();
  Room? room;
  bool busy = false;
  bool transmitting = false;
  String status = 'Creá una sala o ingresá con un código de 6 dígitos';

  Future<void> createRoom() async => _requestRoom('/api/rooms', {});
  Future<void> joinRoom() async => _requestRoom('/api/rooms/join', {
    'code': codeController.text.trim(),
  });

  Future<void> _requestRoom(String path, Map<String, dynamic> extra) async {
    if (BACKEND_BASE_URL.contains('YOUR-BACKEND')) {
      setState(() => status = 'Configurá BACKEND_BASE_URL en lib/main.dart');
      return;
    }
    setState(() { busy = true; status = 'Conectando...'; });
    try {
      final response = await http.post(
        Uri.parse('$BACKEND_BASE_URL$path'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'name': nameController.text.trim().isEmpty ? 'Usuario' : nameController.text.trim(), ...extra}),
      );
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      if (response.statusCode != 200) throw Exception(data['error'] ?? 'Error');
      final newRoom = Room();
      await newRoom.connect(LIVEKIT_WS_URL, data['token'] as String);
      await newRoom.localParticipant?.setMicrophoneEnabled(true);
      setState(() {
        room = newRoom;
        status = 'Conectado a la sala ${data['code']}';
        codeController.text = data['code'] as String;
      });
    } catch (e) {
      setState(() => status = 'No se pudo conectar: $e');
    } finally {
      setState(() => busy = false);
    }
  }

  Future<void> ptt(bool down) async {
    if (room == null) return;
    setState(() => transmitting = down);
    // El micrófono queda habilitado para el SDK; PTT básico activa/desactiva publicación.
    await room!.localParticipant?.setMicrophoneEnabled(down);
  }

  Future<void> disconnect() async {
    await room?.disconnect();
    setState(() { room = null; transmitting = false; status = 'Desconectado'; });
  }

  @override
  void dispose() {
    nameController.dispose();
    codeController.dispose();
    room?.disconnect();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('CHATMOTOS'), centerTitle: true),
    body: SafeArea(child: Padding(
      padding: const EdgeInsets.all(20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Icon(Icons.groups_rounded, size: 72, color: Color(0xFF42A5F5)),
        const SizedBox(height: 8),
        const Text('Comunicación grupal por Internet', textAlign: TextAlign.center),
        const SizedBox(height: 20),
        TextField(controller: nameController, decoration: const InputDecoration(labelText: 'Tu nombre', border: OutlineInputBorder())),
        const SizedBox(height: 12),
        ElevatedButton(onPressed: busy || room != null ? null : createRoom, child: const Text('CREAR SALA')),
        const SizedBox(height: 10),
        TextField(controller: codeController, keyboardType: TextInputType.number, maxLength: 6,
          decoration: const InputDecoration(labelText: 'Código de sala (6 dígitos)', border: OutlineInputBorder())),
        ElevatedButton(onPressed: busy || room != null ? null : joinRoom, child: const Text('INGRESAR A SALA')),
        const SizedBox(height: 16),
        Text(status, textAlign: TextAlign.center),
        const Spacer(),
        GestureDetector(
          onTapDown: room == null ? null : (_) => ptt(true),
          onTapUp: room == null ? null : (_) => ptt(false),
          onTapCancel: room == null ? null : () => ptt(false),
          child: Container(height: 150, decoration: BoxDecoration(
            shape: BoxShape.circle, color: transmitting ? Colors.redAccent : const Color(0xFF147DCE)),
            child: Icon(transmitting ? Icons.mic : Icons.mic_none, size: 64, color: Colors.white),
          ),
        ),
        const SizedBox(height: 8),
        Text(room == null ? 'Conectate para hablar' : 'MANTENÉ PRESIONADO PARA HABLAR',
          textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 14),
        OutlinedButton(onPressed: room == null ? null : disconnect, child: const Text('SALIR DE LA SALA')),
      ]),
    )),
  );
}
