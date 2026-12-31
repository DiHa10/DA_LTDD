import 'dart:async';
import 'dart:io';

import 'package:camera_platform_interface/camera_platform_interface.dart';
import 'package:flutter/widgets.dart';

/// Camera giả thay camera thật khi chạy test:
/// có một camera sau, một camera trước, chụp ra bản sao của [fileAnhMau].
class CameraGia extends CameraPlatform {
  final String fileAnhMau;

  /// Hình hiện trong khung ngắm.
  final Widget hinhKhungNgam;

  CameraGia(this.fileAnhMau, {this.hinhKhungNgam = const SizedBox()});

  /// Các mức zoom app đã yêu cầu, để test kiểm tra lại.
  final cacMucZoomDaChon = <double>[];

  /// File của lần chụp gần nhất.
  String? fileVuaChup;
  int _soLanChup = 0;
  int _soCamera = 0;

  @override
  Future<List<CameraDescription>> availableCameras() async => const [
    CameraDescription(
      name: 'sau',
      lensDirection: CameraLensDirection.back,
      sensorOrientation: 90,
    ),
    CameraDescription(
      name: 'truoc',
      lensDirection: CameraLensDirection.front,
      sensorOrientation: 270,
    ),
  ];

  @override
  Future<int> createCameraWithSettings(
    CameraDescription cameraDescription,
    MediaSettings? mediaSettings,
  ) async => ++_soCamera;

  @override
  Future<void> initializeCamera(
    int cameraId, {
    ImageFormatGroup imageFormatGroup = ImageFormatGroup.unknown,
  }) async {}

  @override
  Stream<CameraInitializedEvent> onCameraInitialized(int cameraId) =>
      Stream.value(
        CameraInitializedEvent(
          cameraId,
          1280,
          720,
          ExposureMode.auto,
          false,
          FocusMode.auto,
          false,
        ),
      );

  // Các luồng sự kiện không bao giờ phát gì.
  @override
  Stream<CameraErrorEvent> onCameraError(int cameraId) =>
      StreamController<CameraErrorEvent>().stream;

  @override
  Stream<CameraClosingEvent> onCameraClosing(int cameraId) =>
      StreamController<CameraClosingEvent>().stream;

  @override
  Stream<DeviceOrientationChangedEvent> onDeviceOrientationChanged() =>
      StreamController<DeviceOrientationChangedEvent>().stream;

  @override
  Future<void> setFlashMode(int cameraId, FlashMode mode) async {}

  @override
  Future<double> getMaxZoomLevel(int cameraId) async => 8;

  @override
  Future<void> setZoomLevel(int cameraId, double zoom) async =>
      cacMucZoomDaChon.add(zoom);

  @override
  Future<XFile> takePicture(int cameraId) async {
    fileVuaChup = '$fileAnhMau.${++_soLanChup}.png';
    File(fileAnhMau).copySync(fileVuaChup!);
    return XFile(fileVuaChup!);
  }

  @override
  Widget buildPreview(int cameraId) => hinhKhungNgam;

  @override
  Future<void> dispose(int cameraId) async {}
}
