import 'package:flutter/material.dart';
import 'package:pgpulse/core/theme/app_colors.dart';
import 'package:pgpulse/core/widgets/primary_button.dart';

class ScanQrPage extends StatefulWidget {
  const ScanQrPage({super.key});

  @override
  State<ScanQrPage> createState() => _ScanQrPageState();
}

class _ScanQrPageState extends State<ScanQrPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _scan;
  bool _inside = false;
  bool _scanning = false;
  String? _message;

  @override
  void initState() {
    super.initState();
    _scan = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _scan.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F172A),
        foregroundColor: Colors.white,
        title: const Text('Scan entrance QR'),
      ),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
        child: Column(
          children: [
            Text(
              'Point the camera at the QR by the gate to check in or check out.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Colors.white70,
              ),
            ),
            const SizedBox(height: 24),
            Expanded(
              child: Center(
                child: AspectRatio(
                  aspectRatio: 1,
                  child: _message == null
                      ? _Viewfinder(scan: _scan)
                      : _Success(message: _message!),
                ),
              ),
            ),
            const SizedBox(height: 24),
            PrimaryButton(
              label: _scanning
                  ? 'Scanning'
                  : _message == null
                  ? 'Scan QR'
                  : 'Scan again',
              busy: _scanning,
              onPressed: _scanning ? null : _scanQr,
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _scanQr() async {
    setState(() {
      _scanning = true;
      _message = null;
    });
    await Future<void>.delayed(const Duration(milliseconds: 900));
    if (!mounted) {
      return;
    }
    setState(() {
      _scanning = false;
      _inside = !_inside;
      _message = _inside
          ? 'Checked in at the entrance.'
          : 'Checked out at the entrance.';
    });
  }
}

class _Viewfinder extends StatelessWidget {
  const _Viewfinder({required this.scan});

  final AnimationController scan;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white24),
      ),
      child: AnimatedBuilder(
        animation: scan,
        builder: (context, child) {
          return Stack(
            children: [
              const Center(
                child: Icon(
                  Icons.qr_code_scanner,
                  color: Colors.white54,
                  size: 72,
                ),
              ),
              Align(
                alignment: Alignment(0, -1 + (scan.value * 2)),
                child: Container(
                  height: 2,
                  margin: const EdgeInsets.symmetric(horizontal: 24),
                  color: AppColors.accent,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Success extends StatelessWidget {
  const _Success({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const CircleAvatar(
          radius: 36,
          backgroundColor: AppColors.paid,
          child: Icon(Icons.check_rounded, color: Colors.white, size: 40),
        ),
        const SizedBox(height: 16),
        Text(
          message,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
            color: Colors.white,
          ),
        ),
      ],
    );
  }
}
