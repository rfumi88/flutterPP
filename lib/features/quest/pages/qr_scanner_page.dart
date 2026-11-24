
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../auth/cubit/auth_cubit.dart';
import '../cubit/quest_cubit.dart';
import '../quest_repository.dart';
import 'question_page.dart';

class QrScannerPage extends StatefulWidget {
  const QrScannerPage({super.key});

  @override
  State<QrScannerPage> createState() => _QrScannerPageState();
}

class _QrScannerPageState extends State<QrScannerPage> {
  bool _isScanned = false;

  void _onDetect(BarcodeCapture capture) {
    if (_isScanned) return;

    final barcodes = capture.barcodes;

    if (barcodes.isEmpty) return;

    final code = barcodes.first.rawValue;

    if (code == null || code.isEmpty) return;

    const allowedCodes = {
      'tokar',
      'frezer',
      'shlifovka',
      'robot',
      'metrologia',
      'chertezhnik',
    };

    if (!allowedCodes.contains(code)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Неизвестный QR-код профессии'),
        ),
      );
      return;
    }

    final token = context.read<AuthCubit>().token;

    if (token == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Необходимо войти в аккаунт'),
        ),
      );
      return;
    }

    _isScanned = true;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) {
          return BlocProvider(
            create: (context) => QuestCubit(
              QuestRepository(token),
            )..loadQuestions(code),
            child: const QuestionPage(),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Сканирование QR-кода'),
        centerTitle: true,
      ),
      body: Column(
        children: [
          const Padding(
            padding: EdgeInsets.all(20),
            child: Text(
              'Наведите камеру на QR-код профессии',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 18),
            ),
          ),
          Expanded(
            child: MobileScanner(
              onDetect: _onDetect,
            ),
          ),
        ],
      ),
    );
  }
}
