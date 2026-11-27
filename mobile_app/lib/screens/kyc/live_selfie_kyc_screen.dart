import 'dart:async';
import 'dart:io';
import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import '../../core/theme/app_theme.dart';

enum _LivenessStep {
  centerFace,
  turnLeft,
  turnRight,
  lookUp,
  holdStillCountdown,
}

class LiveSelfieKycScreen extends StatefulWidget {
  const LiveSelfieKycScreen({super.key});

  @override
  State<LiveSelfieKycScreen> createState() => _LiveSelfieKycScreenState();
}

class _LiveSelfieKycScreenState extends State<LiveSelfieKycScreen> {
  CameraController? _cameraController;
  CameraDescription? _frontCamera;
  late final FaceDetector _faceDetector;

  bool _isInitialized = false;
  bool _isProcessingFrame = false;
  bool _isCapturing = false;
  String? _cameraError;

  _LivenessStep _step = _LivenessStep.centerFace;
  String _instructionText = 'Mete vizaj ou byen nan mitan sèk la';
  String _subHintText = 'Asire w gen bon limyè sou vizaj ou';
  Color _ringColor = AppTheme.goldPrimary;
  int _countdown = 2;
  Timer? _countdownTimer;

  @override
  void initState() {
    super.initState();
    _faceDetector = FaceDetector(
      options: FaceDetectorOptions(
        enableTracking: true,
        performanceMode: FaceDetectorMode.fast,
        minFaceSize: 0.22,
      ),
    );
    _initFrontCamera();
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _cameraController?.dispose();
    _faceDetector.close();
    super.dispose();
  }

  Future<void> _initFrontCamera() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        setState(() => _cameraError = 'Pa gen okenn kamera ki detekte sou telefòn sa a.');
        return;
      }

      _frontCamera = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.front,
        orElse: () => cameras.first,
      );

      final controller = CameraController(
        _frontCamera!,
        ResolutionPreset.medium,
        enableAudio: false,
        imageFormatGroup: Platform.isAndroid ? ImageFormatGroup.nv21 : ImageFormatGroup.bgra8888,
      );

      await controller.initialize();
      if (!mounted) {
        return;
      }

      _cameraController = controller;
      setState(() => _isInitialized = true);

      await controller.startImageStream(_processCameraImage);
    } catch (e) {
      if (mounted) {
        setState(() => _cameraError = 'Erè ouvèti kamera devan an: $e');
      }
    }
  }

  InputImage? _buildInputImage(CameraImage image) {
    if (_frontCamera == null) {
      return null;
    }

    final rotation = InputImageRotationValue.fromRawValue(_frontCamera!.sensorOrientation);
    if (rotation == null) {
      return null;
    }

    final format = InputImageFormatValue.fromRawValue(image.format.raw);
    if (format == null) {
      return null;
    }

    if (image.planes.isEmpty) {
      return null;
    }

    final WriteBuffer allBytes = WriteBuffer();
    for (final Plane plane in image.planes) {
      allBytes.putUint8List(plane.bytes);
    }
    final bytes = allBytes.done().buffer.asUint8List();

    return InputImage.fromBytes(
      bytes: bytes,
      metadata: InputImageMetadata(
        size: Size(image.width.toDouble(), image.height.toDouble()),
        rotation: rotation,
        format: format,
        bytesPerRow: image.planes.first.bytesPerRow,
      ),
    );
  }

  Future<void> _processCameraImage(CameraImage image) async {
    if (_isProcessingFrame || _isCapturing || !mounted) {
      return;
    }
    _isProcessingFrame = true;

    try {
      final inputImage = _buildInputImage(image);
      if (inputImage == null) {
        _isProcessingFrame = false;
        return;
      }

      final faces = await _faceDetector.processImage(inputImage);
      if (!mounted) {
        return;
      }

      if (faces.isEmpty) {
        _cancelCountdownIfRunning();
        setState(() {
          _ringColor = AppTheme.ludoRed;
          _instructionText = 'Vizaj ou pa parèt nan kad la';
          _subHintText = 'Rapproché telefòn nan epi mete vizaj ou anndan sèk la';
        });
        _isProcessingFrame = false;
        return;
      }

      if (faces.length > 1) {
        _cancelCountdownIfRunning();
        setState(() {
          _ringColor = AppTheme.ludoRed;
          _instructionText = 'Plizyè vizaj detekte!';
          _subHintText = 'Fòk se ou menm sèl ki devan kamera a';
        });
        _isProcessingFrame = false;
        return;
      }

      final face = faces.first;
      final bbox = face.boundingBox;
      final imgW = image.width.toDouble();
      final imgH = image.height.toDouble();

      // Verifye si vizaj la pa twò lwen ni koupe sou kote yo
      final faceAreaRatio = (bbox.width * bbox.height) / (imgW * imgH);
      final centerX = bbox.center.dx / imgW;
      final centerY = bbox.center.dy / imgH;

      final isWellFramed = faceAreaRatio >= 0.06 &&
          centerX > 0.20 &&
          centerX < 0.80 &&
          centerY > 0.18 &&
          centerY < 0.82;

      if (!isWellFramed) {
        _cancelCountdownIfRunning();
        setState(() {
          _ringColor = Colors.orangeAccent;
          _instructionText = 'Vizaj ou pa byen kadre';
          _subHintText = faceAreaRatio < 0.06
              ? 'Pwoche vizaj ou pi pre kamera a'
              : 'Santre vizaj ou byen anndan sèk la';
        });
        _isProcessingFrame = false;
        return;
      }

      final yaw = face.headEulerAngleY ?? 0.0;   // Gòch / Dwat
      final pitch = face.headEulerAngleX ?? 0.0; // Anlè / Anba

      _evaluateLivenessStep(yaw, pitch);
    } catch (_) {
      // Inyore erè frame izole
    } finally {
      _isProcessingFrame = false;
    }
  }

  void _evaluateLivenessStep(double yaw, double pitch) {
    switch (_step) {
      case _LivenessStep.centerFace:
        if (yaw.abs() < 12 && pitch.abs() < 12) {
          setState(() {
            _step = _LivenessStep.turnLeft;
            _ringColor = AppTheme.goldPrimary;
            _instructionText = 'Fè yon ti vire tèt ou sou bò gòch';
            _subHintText = 'Vire tèt ou dousman sou gòch pandan w ap gade ekran an';
          });
        } else {
          setState(() {
            _ringColor = AppTheme.goldPrimary;
            _instructionText = 'Gade dwat devan kamera a';
            _subHintText = 'Kenbe tèt ou dwat pou kòmanse';
          });
        }
        break;

      case _LivenessStep.turnLeft:
        // Sou kamera devan Android, vire tèt sou gòch bay yaw > 16 oswa < -16 selon miwa detèktè a
        if (yaw.abs() > 16) {
          setState(() {
            _step = _LivenessStep.turnRight;
            _ringColor = AppTheme.ludoGreen;
            _instructionText = 'Trè byen! Kounye a vire tèt ou sou bò dwat';
            _subHintText = 'Vire tèt ou nan lòt sans lan';
          });
        }
        break;

      case _LivenessStep.turnRight:
        if (yaw.abs() > 16) {
          setState(() {
            _step = _LivenessStep.lookUp;
            _ringColor = AppTheme.goldPrimary;
            _instructionText = 'Monte tèt ou yon ti kras anlè';
            _subHintText = 'Leve manton w tou piti epi rete byen kadre';
          });
        }
        break;

      case _LivenessStep.lookUp:
        if (pitch > 10) {
          setState(() {
            _step = _LivenessStep.holdStillCountdown;
            _ringColor = AppTheme.ludoGreen;
            _instructionText = 'Vizaj ou byen kadre! Pa bouje...';
            _subHintText = 'Foto a ap pran otomatikman';
          });
          _startAutoCaptureCountdown();
        }
        break;

      case _LivenessStep.holdStillCountdown:
        if (yaw.abs() > 18 || pitch < -15) {
          _cancelCountdownIfRunning();
          setState(() {
            _ringColor = Colors.orangeAccent;
            _instructionText = 'Rete dwat epi pa bouje!';
            _subHintText = 'Gade kamera a pou foto a ka pran';
          });
        } else if (_countdownTimer == null || !_countdownTimer!.isActive) {
          _startAutoCaptureCountdown();
        }
        break;
    }
  }

  void _cancelCountdownIfRunning() {
    if (_countdownTimer != null && _countdownTimer!.isActive) {
      _countdownTimer!.cancel();
    }
  }

  void _startAutoCaptureCountdown() {
    if (_isCapturing || (_countdownTimer != null && _countdownTimer!.isActive)) {
      return;
    }
    setState(() => _countdown = 2);
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) async {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_countdown > 1) {
        setState(() => _countdown--);
      } else {
        timer.cancel();
        await _capturePhotoAutomatically();
      }
    });
  }

  Future<void> _capturePhotoAutomatically() async {
    if (_isCapturing || _cameraController == null || !_cameraController!.value.isInitialized) {
      return;
    }
    setState(() {
      _isCapturing = true;
      _instructionText = 'N ap pran foto a...';
    });

    try {
      await _cameraController!.stopImageStream();
      final XFile shot = await _cameraController!.takePicture();
      if (!mounted) {
        return;
      }
      Navigator.pop(context, File(shot.path));
    } catch (e) {
      if (mounted) {
        setState(() {
          _isCapturing = false;
          _instructionText = 'Erè pandan priz foto a, eseye ankò';
        });
      }
    }
  }

  double get _progressValue {
    switch (_step) {
      case _LivenessStep.centerFace:
        return 0.2;
      case _LivenessStep.turnLeft:
        return 0.45;
      case _LivenessStep.turnRight:
        return 0.70;
      case _LivenessStep.lookUp:
        return 0.90;
      case _LivenessStep.holdStillCountdown:
        return 1.0;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        title: const Text('Verifikasyon Vizaj an Dirèk'),
      ),
      body: _cameraError != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(_cameraError!, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white)),
              ),
            )
          : !_isInitialized || _cameraController == null
              ? const Center(child: CircularProgressIndicator(color: AppTheme.goldPrimary))
              : Column(
                  children: [
                    LinearProgressIndicator(
                      value: _progressValue,
                      minHeight: 6,
                      backgroundColor: Colors.white12,
                      color: AppTheme.ludoGreen,
                    ),
                    const SizedBox(height: 18),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppTheme.cardNavy,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: _ringColor, width: 1.5),
                        ),
                        child: Column(
                          children: [
                            Text(
                              _instructionText,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: _ringColor,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              _subHintText,
                              textAlign: TextAlign.center,
                              style: const TextStyle(fontSize: 13, color: Colors.white70),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Expanded(
                      child: Center(
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            Container(
                              width: 280,
                              height: 350,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(180),
                                border: Border.all(color: _ringColor, width: 5),
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(175),
                                child: FittedBox(
                                  fit: BoxFit.cover,
                                  child: SizedBox(
                                    width: _cameraController!.value.previewSize?.height ?? 280,
                                    height: _cameraController!.value.previewSize?.width ?? 350,
                                    child: CameraPreview(_cameraController!),
                                  ),
                                ),
                              ),
                            ),
                            if (_step == _LivenessStep.holdStillCountdown && !_isCapturing)
                              Container(
                                padding: const EdgeInsets.all(18),
                                decoration: BoxDecoration(
                                  color: Colors.black54,
                                  shape: BoxShape.circle,
                                  border: Border.all(color: AppTheme.ludoGreen, width: 2),
                                ),
                                child: Text(
                                  '$_countdown',
                                  style: const TextStyle(
                                    fontSize: 42,
                                    fontWeight: FontWeight.w900,
                                    color: AppTheme.ludoGreen,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                    const Padding(
                      padding: EdgeInsets.only(bottom: 24, left: 24, right: 24),
                      child: Text(
                        'Deklanchè a ap pran foto a otomatikman depi mouvman yo fini.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.white60, fontSize: 12),
                      ),
                    ),
                  ],
                ),
    );
  }
}