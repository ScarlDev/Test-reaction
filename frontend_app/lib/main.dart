import 'package:flutter/material.dart';
import 'dart:async';
import 'dart:math';
import 'package:http/http.dart' as http;
import 'dart:convert';

void main() {
  runApp(
    const MaterialApp(home: NeuroGame(), debugShowCheckedModeBanner: false),
  );
}

class NeuroGame extends StatefulWidget {
  const NeuroGame({super.key});

  @override
  State<NeuroGame> createState() => _NeuroGameState();
}

class _NeuroGameState extends State<NeuroGame> {
  Color _screenColor = Colors.blueGrey.shade900;
  String _message = "TOCA PARA INICIAR\n(Test de Reacción)";
  bool _isWaiting = false;
  bool _isGreen = false;
  DateTime? _startTime;
  Timer? _timer;

  // URL para conexión USB (adb reverse)
  final String _apiUrl = "http://127.0.0.1:8000/api/record/";

  void _handleTap() {
    if (_isGreen) {
      _endGame();
    } else if (_isWaiting) {
      _failGame();
    } else {
      _startGame();
    }
  }

  void _startGame() {
    setState(() {
      _message = "ESPERA EL VERDE...";
      _screenColor = Colors.red.shade800;
      _isWaiting = true;
      _isGreen = false;
    });

    int randomMs = Random().nextInt(3000) + 2000; // 2 a 5 segundos
    _timer = Timer(Duration(milliseconds: randomMs), () {
      setState(() {
        _screenColor = Colors.green.shade600;
        _message = "¡AHORA!";
        _isGreen = true;
        _isWaiting = false;
        _startTime = DateTime.now();
      });
    });
  }

  void _endGame() async {
    final int reactionTime = DateTime.now()
        .difference(_startTime!)
        .inMilliseconds;
    setState(() {
      _screenColor = Colors.blue.shade800;
      _message = "$reactionTime ms\nGuardando en Postgres...";
      _isGreen = false;
    });

    try {
      final response = await http.post(
        Uri.parse(_apiUrl),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "user_device": "MotoG13_Candidate",
          "reaction_time_ms": reactionTime,
        }),
      );

      if (response.statusCode == 200) {
        setState(
          () =>
              _message = "$reactionTime ms\n✅ ¡GUARDADO!\nToca para reiniciar",
        );
      } else {
        setState(() => _message = "Error servidor: ${response.statusCode}");
      }
    } catch (e) {
      setState(() => _message = "Error conexión\nRevisa el backend");
      print(e);
    }
  }

  void _failGame() {
    _timer?.cancel();
    setState(() {
      _screenColor = Colors.orange.shade900;
      _message = "¡Muy rápido!\nTienes que esperar al verde.";
      _isWaiting = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: GestureDetector(
        onTap: _handleTap,
        child: Container(
          color: _screenColor,
          width: double.infinity,
          height: double.infinity,
          alignment: Alignment.center,
          child: Text(
            _message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 30,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
    );
  }
}
