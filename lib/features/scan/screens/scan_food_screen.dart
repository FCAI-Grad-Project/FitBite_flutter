import 'dart:io';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'barcode_scan_result_screen.dart';
import 'detection_history_screen.dart';
import 'food_scan_result_screen.dart';

enum _ScanMode { food, barcode }

class ScanFoodScreen extends StatefulWidget {
  const ScanFoodScreen({super.key});

  @override
  State<ScanFoodScreen> createState() => _ScanFoodScreenState();
}

class _ScanFoodScreenState extends State<ScanFoodScreen> {
  _ScanMode _mode = _ScanMode.food;

  CameraController? _cameraController;
  double _minZoom = 1, _maxZoom = 1, _zoom = 1;
  bool _flashOn = false;
  bool _capturing = false;

  MobileScannerController? _scannerController;
  bool _handlingBarcode = false;

  bool _switchingMode = false;

  // Bumped by every activate/deactivate call so a slow _activateFoodCamera
  // from a previous call can tell it's been superseded and must dispose
  // the controller it just created instead of adopting it. Without this,
  // switching to Barcode mode while the initial food-camera init was still
  // pending let that init complete afterward and silently reassign
  // _cameraController out from under barcode mode, leaking the handle.
  int _cameraGeneration = 0;

  @override
  void initState() {
    super.initState();
    // Block _switchMode until the initial camera is ready, same as it
    // blocks itself between subsequent switches.
    _switchingMode = true;
    _activateFoodCamera().whenComplete(() {
      if (mounted) setState(() => _switchingMode = false);
    });
  }

  @override
  void dispose() {
    _cameraGeneration++;
    _cameraController?.dispose();
    _scannerController?.dispose();
    super.dispose();
  }

  Future<void> _activateFoodCamera() async {
    final myGeneration = ++_cameraGeneration;
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) return;
      final back = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );
      final controller = CameraController(back, ResolutionPreset.high, enableAudio: false);
      await controller.initialize();
      final maxZoom = await controller.getMaxZoomLevel();
      final minZoom = await controller.getMinZoomLevel();
      if (!mounted || myGeneration != _cameraGeneration) {
        // Superseded by a mode switch (or the screen was disposed) while
        // this was initializing — don't adopt it, just clean it up.
        await controller.dispose();
        return;
      }
      // Defensive: dispose any controller already sitting in
      // _cameraController before replacing it, so nothing leaks even if
      // this ever races with another activation that already assigned one.
      final old = _cameraController;
      setState(() {
        _cameraController = controller;
        _maxZoom = maxZoom;
        _minZoom = minZoom;
        _zoom = minZoom;
        _flashOn = false;
      });
      await old?.dispose();
    } catch (_) {
      // Camera unavailable (permission denied, no hardware, etc.) — preview
      // area falls back to its placeholder state.
    }
  }

  Future<void> _deactivateFoodCamera() async {
    _cameraGeneration++; // invalidate any in-flight _activateFoodCamera
    final controller = _cameraController;
    _cameraController = null;
    await controller?.dispose();
  }

  void _activateBarcodeScanner() {
    _scannerController ??= MobileScannerController(detectionSpeed: DetectionSpeed.noDuplicates);
  }

  Future<void> _deactivateBarcodeScanner() async {
    final controller = _scannerController;
    _scannerController = null;
    await controller?.dispose();
  }

  Future<void> _switchMode(_ScanMode mode) async {
    if (mode == _mode || _switchingMode) return;
    setState(() {
      _mode = mode;
      _switchingMode = true;
    });
    if (mode == _ScanMode.food) {
      await _deactivateBarcodeScanner();
      await _activateFoodCamera();
    } else {
      await _deactivateFoodCamera();
      _activateBarcodeScanner();
    }
    if (mounted) setState(() => _switchingMode = false);
  }

  Future<void> _toggleFlash() async {
    if (_mode == _ScanMode.food) {
      final controller = _cameraController;
      if (controller == null) return;
      final next = !_flashOn;
      await controller.setFlashMode(next ? FlashMode.torch : FlashMode.off);
      if (mounted) setState(() => _flashOn = next);
    } else {
      await _scannerController?.toggleTorch();
    }
  }

  Future<void> _cycleZoom() async {
    final controller = _cameraController;
    if (controller == null || _maxZoom <= _minZoom) return;
    final steps = <double>[_minZoom, if (_maxZoom >= 2) 2, if (_maxZoom >= 3) 3]
        .where((z) => z <= _maxZoom)
        .toSet()
        .toList()
      ..sort();
    final currentIndex = steps.indexWhere((z) => (z - _zoom).abs() < 0.05);
    final next = steps[(currentIndex + 1) % steps.length];
    await controller.setZoomLevel(next);
    if (mounted) setState(() => _zoom = next);
  }

  Future<void> _capturePhoto() async {
    final controller = _cameraController;
    if (controller == null || _capturing) return;
    setState(() => _capturing = true);
    try {
      final file = await controller.takePicture();
      if (!mounted) return;
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => FoodScanResultScreen(photo: File(file.path))),
      );
    } finally {
      if (mounted) setState(() => _capturing = false);
    }
  }

  Future<void> _pickFromGallery() async {
    final picked = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 85);
    if (picked == null || !mounted) return;

    if (_mode == _ScanMode.food) {
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => FoodScanResultScreen(photo: File(picked.path))),
      );
      return;
    }

    _activateBarcodeScanner();
    final capture = await _scannerController!.analyzeImage(picked.path);
    if (!mounted) return;
    final value = capture?.barcodes.firstOrNull?.rawValue;
    if (value == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No barcode found in that photo.')),
      );
      return;
    }
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => BarcodeScanResultScreen(barcode: value)),
    );
  }

  void _onBarcodeDetect(BarcodeCapture capture) {
    if (_handlingBarcode) return;
    final value = capture.barcodes.firstOrNull?.rawValue;
    if (value == null) return;
    _handlingBarcode = true;
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => BarcodeScanResultScreen(barcode: value)),
    ).then((_) => _handlingBarcode = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Column(
          children: [
            _topBar(),
            Expanded(child: _previewArea()),
            _modeSegmentedControl(),
            const SizedBox(height: 14),
            _bottomControls(),
            const SizedBox(height: 18),
          ],
        ),
      ),
    );
  }

  Widget _topBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 4, 8, 4),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 20),
          ),
          Expanded(
            child: Text(
              _mode == _ScanMode.food ? 'Scan food' : 'Scan barcode',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w700),
            ),
          ),
          _circleIconButton(
            icon: Icons.history_rounded,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const DetectionHistoryScreen()),
            ),
          ),
          const SizedBox(width: 8),
          _circleIconButton(
            icon: _flashOn ? Icons.flash_on_rounded : Icons.flash_off_rounded,
            onTap: _toggleFlash,
          ),
        ],
      ),
    );
  }

  Widget _circleIconButton({required IconData icon, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 40,
        height: 40,
        decoration: const BoxDecoration(color: Colors.white24, shape: BoxShape.circle),
        child: Icon(icon, color: Colors.white, size: 20),
      ),
    );
  }

  Widget _previewArea() {
    return Stack(
      alignment: Alignment.center,
      fit: StackFit.expand,
      clipBehavior: Clip.hardEdge,
      children: [
        Positioned.fill(child: _cameraPreview()),
        IgnorePointer(
          child: Center(
            child: AspectRatio(
              aspectRatio: 1,
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: CustomPaint(painter: _ScanFramePainter()),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _cameraPreview() {
    if (_switchingMode) {
      return const Center(child: CircularProgressIndicator(color: Colors.white));
    }
    if (_mode == _ScanMode.barcode) {
      final controller = _scannerController;
      if (controller == null) return const SizedBox.shrink();
      return MobileScanner(controller: controller, onDetect: _onBarcodeDetect);
    }
    final controller = _cameraController;
    if (controller == null || !controller.value.isInitialized) {
      return const Center(child: CircularProgressIndicator(color: Colors.white));
    }
    return ClipRect(
      child: FittedBox(
        fit: BoxFit.cover,
        child: SizedBox(
          width: controller.value.previewSize?.height ?? 1,
          height: controller.value.previewSize?.width ?? 1,
          child: CameraPreview(controller),
        ),
      ),
    );
  }

  Widget _modeSegmentedControl() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 24),
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: Colors.white12, borderRadius: BorderRadius.circular(30)),
      child: Row(
        children: [
          _segmentTab('Barcode', Icons.qr_code_scanner_rounded, _ScanMode.barcode),
          _segmentTab('Food', Icons.set_meal_rounded, _ScanMode.food),
        ],
      ),
    );
  }

  Widget _segmentTab(String label, IconData icon, _ScanMode mode) {
    final selected = _mode == mode;
    return Expanded(
      child: GestureDetector(
        onTap: () => _switchMode(mode),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: selected ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(26),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 17, color: selected ? Colors.black : Colors.white70),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: selected ? Colors.black : Colors.white70,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _bottomControls() {
    final showZoom = _mode == _ScanMode.food && _maxZoom > _minZoom;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 28),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          GestureDetector(
            onTap: _pickFromGallery,
            child: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(12)),
              child: const Icon(Icons.photo_library_outlined, color: Colors.white, size: 22),
            ),
          ),
          GestureDetector(
            onTap: _mode == _ScanMode.food ? _capturePhoto : null,
            child: Container(
              width: 70,
              height: 70,
              padding: const EdgeInsets.all(4),
              decoration: const BoxDecoration(color: Colors.white24, shape: BoxShape.circle),
              child: Container(
                decoration: BoxDecoration(
                  color: _mode == _ScanMode.food ? Colors.white : Colors.white38,
                  shape: BoxShape.circle,
                ),
                child: _capturing
                    ? const Padding(
                        padding: EdgeInsets.all(20),
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black54),
                      )
                    : null,
              ),
            ),
          ),
          GestureDetector(
            onTap: showZoom ? _cycleZoom : null,
            child: Container(
              width: 44,
              height: 44,
              alignment: Alignment.center,
              decoration: const BoxDecoration(color: Colors.white24, shape: BoxShape.circle),
              child: Text(
                showZoom ? '${_zoom.toStringAsFixed(1)}x' : '',
                style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ScanFramePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.85)
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    const len = 26.0;
    const r = 18.0;

    void corner(Offset origin, double dx, double dy) {
      final path = Path()
        ..moveTo(origin.dx, origin.dy + dy * len)
        ..lineTo(origin.dx, origin.dy + dy * r)
        ..quadraticBezierTo(origin.dx, origin.dy, origin.dx + dx * r, origin.dy)
        ..lineTo(origin.dx + dx * len, origin.dy);
      canvas.drawPath(path, paint);
    }

    corner(const Offset(0, 0), 1, 1);
    corner(Offset(size.width, 0), -1, 1);
    corner(Offset(0, size.height), 1, -1);
    corner(Offset(size.width, size.height), -1, -1);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

extension _FirstOrNull<T> on List<T> {
  T? get firstOrNull => isEmpty ? null : first;
}
