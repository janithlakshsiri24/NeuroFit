import 'dart:math';
import 'dart:typed_data';
import 'dart:ui';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart'
    hide PoseLandmark;

import 'pose_analysis.dart';

export 'pose_analysis.dart';

/// Runs on-device pose estimation using ML Kit's MediaPipe-backed pose model.
/// Camera frames remain on the device; only normalized landmark values can be
/// sent to the optional analysis service.
class MediaPipeService {
  final PoseDetector _detector = PoseDetector(
    options: PoseDetectorOptions(
      mode: PoseDetectionMode.stream,
      model: PoseDetectionModel.base,
    ),
  );

  List<PoseLandmark>? _currentLandmarks;
  List<PoseLandmark>? get currentLandmarks => _currentLandmarks;

  Future<void> initialize() async {}

  Future<List<PoseLandmark>> processFrame(
    CameraImage image, {
    required CameraDescription camera,
    required int sensorOrientation,
    DeviceOrientation? deviceOrientation,
  }) async {
    final rotation = InputImageRotationValue.fromRawValue(
      rotationForCamera(camera, sensorOrientation, deviceOrientation),
    );
    if (rotation == null) return const [];
    final input = _inputImageFromCameraImage(image, rotation: rotation);
    if (input == null) return const [];

    final poses = await _detector.processImage(input);
    if (poses.isEmpty) {
      _currentLandmarks = null;
      return const [];
    }

    // ML Kit reports landmarks in the upright (rotated) frame. When the image
    // is rotated by 90 or 270 degrees the axes swap, so the raw camera
    // dimensions must be swapped as well.
    final frameWidth = image.width;
    final frameHeight = image.height;

    final pose = poses.first;
    final landmarks = List<PoseLandmark>.generate(33, (index) {
      final type = PoseLandmarkType.values[index];
      final point = pose.landmarks[type];
      if (point == null) {
        return const PoseLandmark(x: 0, y: 0, z: 0, visibility: 0);
      }
      final normalized = PoseFrameGeometry.normalize(
        x: point.x,
        y: point.y,
        imageWidth: frameWidth,
        imageHeight: frameHeight,
        rotationDegrees: rotation.rawValue,
      );
      return PoseLandmark(
        x: normalized.x,
        y: normalized.y,
        z: point.z / max(frameWidth, frameHeight),
        visibility: point.likelihood.clamp(0.0, 1.0),
      );
    });
    _currentLandmarks = landmarks;
    return landmarks;
  }

  /// The camera plugin emits NV21/YUV420 on Android and BGRA8888 on iOS.
  /// Both are converted here; unsupported layouts return null instead of
  /// throwing inside the image stream callback.
  InputImage? _inputImageFromCameraImage(
    CameraImage image, {
    required InputImageRotation rotation,
  }) {
    final format = InputImageFormatValue.fromRawValue(image.format.raw);
    if (format == null || image.planes.isEmpty) {
      return null;
    }

    final size = Size(image.width.toDouble(), image.height.toDouble());
    switch (format) {
      case InputImageFormat.nv21:
        return InputImage.fromBytes(
          bytes: image.planes.first.bytes,
          metadata: InputImageMetadata(
            size: size,
            rotation: rotation,
            format: format,
            bytesPerRow: image.planes.first.bytesPerRow,
          ),
        );
      case InputImageFormat.yuv_420_888:
        return InputImage.fromBytes(
          bytes: _yuv420ToNv21(image),
          metadata: InputImageMetadata(
            size: size,
            rotation: rotation,
            format: InputImageFormat.nv21,
            bytesPerRow: image.width,
          ),
        );
      case InputImageFormat.bgra8888:
        return InputImage.fromBytes(
          bytes: image.planes.first.bytes,
          metadata: InputImageMetadata(
            size: size,
            rotation: rotation,
            format: format,
            bytesPerRow: image.planes.first.bytesPerRow,
          ),
        );
      default:
        return null;
    }
  }

  /// Interleaves the V and U planes behind Y so ML Kit can consume the frame
  /// as NV21. Strides are respected because some devices pad every row.
  Uint8List _yuv420ToNv21(CameraImage image) {
    final width = image.width;
    final height = image.height;
    final ySize = width * height;
    final output = Uint8List(ySize + ySize ~/ 2);
    final yPlane = image.planes[0];
    var position = 0;
    for (var row = 0; row < height; row++) {
      output.setRange(
          position, position + width, yPlane.bytes, row * yPlane.bytesPerRow);
      position += width;
    }
    final uPlane = image.planes[1];
    final vPlane = image.planes[2];
    final uStride = uPlane.bytesPerPixel ?? 1;
    final vStride = vPlane.bytesPerPixel ?? 1;
    for (var row = 0; row < height ~/ 2; row++) {
      for (var column = 0; column < width ~/ 2; column++) {
        final uIndex = row * uPlane.bytesPerRow + column * uStride;
        final vIndex = row * vPlane.bytesPerRow + column * vStride;
        output[position++] = vPlane.bytes[vIndex];
        output[position++] = uPlane.bytes[uIndex];
      }
    }
    return output;
  }

  /// ML Kit expects the rotation needed to bring a frame upright. The sensor
  /// orientation is relative to the device, so the current display orientation
  /// has to be folded in; front cameras add the mirrored sensor rotation.
  int rotationForCamera(
    CameraDescription camera,
    int sensorOrientation,
    DeviceOrientation? deviceOrientation,
  ) {
    if (defaultTargetPlatform != TargetPlatform.android) {
      return (sensorOrientation + 360) % 360;
    }
    final compensation = switch (deviceOrientation) {
      DeviceOrientation.landscapeLeft => 90,
      DeviceOrientation.portraitDown => 180,
      DeviceOrientation.landscapeRight => 270,
      _ => 0,
    };
    final rotation = camera.lensDirection == CameraLensDirection.front
        ? sensorOrientation + compensation
        : sensorOrientation - compensation;
    return (rotation + 360) % 360;
  }

  double calculateJointAngle(PoseLandmark a, PoseLandmark b, PoseLandmark c) =>
      PoseAnalyzer.jointAngle(a, b, c);

  FormCorrection? checkForm(String exerciseName, List<PoseLandmark> landmarks) =>
      PoseAnalyzer.evaluateForm(exerciseName, landmarks);

  void dispose() {
    _currentLandmarks = null;
    _detector.close();
  }
}
