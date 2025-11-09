import 'dart:developer';
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:fusion_fiesta_app/services/attendance_service.dart';

class QRScannerPage extends StatefulWidget {
  const QRScannerPage({super.key});

  @override
  State<QRScannerPage> createState() => _QRScannerPageState();
}

class _QRScannerPageState extends State<QRScannerPage> {
  bool scanned = false;
  late final MobileScannerController _controller;

  @override
  void initState() {
    super.initState();
    _controller = MobileScannerController(
      detectionSpeed: DetectionSpeed.normal,
      facing: CameraFacing.back,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          /// Scanner Camera
          MobileScanner(
            controller: _controller,
            onDetect: (capture) async {
              if (scanned) return;
              scanned = true;

              final barcodes = capture.barcodes;
              if (barcodes.isEmpty) {
                _showError("Invalid QR code");
                return;
              }

              final qrPayload = barcodes.first.rawValue;
              log("Scanned QR: $qrPayload");

              if (qrPayload == null || qrPayload.isEmpty) {
                _showError("Invalid QR code");
                return;
              }

              try {
                await AttendanceService().markAttendanceByRegistrationQr(
                  qrCode: qrPayload,
                );
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text("Attendance marked successfully")),
                  );
                  Navigator.pop(context, true);
                }
              } catch (e) {
                _showError(e.toString());
              }
            },
          ),

          /// Top Bar
          Positioned(
            top: 50,
            left: 16,
            child: IconButton(
              icon: const Icon(Icons.arrow_back, color: Colors.white),
              onPressed: () => Navigator.pop(context),
            ),
          ),
          Positioned(
            top: 100,
            left: 0,
            right: 0,
            child: const Text(
              "Scan QR Code",
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white, fontSize: 18),
            ),
          ),

          /// QR Overlay (scanner frame)
          Center(
            child: Container(
              width: 250,
              height: 250,
              decoration: BoxDecoration(
                border: Border.all(color: Colors.greenAccent, width: 3),
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),

          /// Bottom controls
          Positioned(
            bottom: 50,
            left: 0,
            right: 0,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  iconSize: 40,
                  color: Colors.white,
                  icon: const Icon(Icons.flash_on),
                  onPressed: () => _controller.toggleTorch(),
                ),
                const SizedBox(width: 40),
                IconButton(
                  iconSize: 40,
                  color: Colors.white,
                  icon: const Icon(Icons.cameraswitch),
                  onPressed: () => _controller.switchCamera(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showError(String msg) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
      Navigator.pop(context, false);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }
}
