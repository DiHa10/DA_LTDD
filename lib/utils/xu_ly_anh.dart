import 'dart:io';
import 'dart:ui';

/// Lật ngang ảnh như soi gương: đọc từ [duongDanGoc], ghi file PNG vào [duongDanMoi].
///
/// Cần hàm này vì khung ngắm của camera trước hiện như soi gương,
/// còn file ảnh camera trả về thì không.
Future<void> latAnhNhuGuong(String duongDanGoc, String duongDanMoi) async {
  // 1. Đọc file thành ảnh (hướng xoay của ảnh được tự xử lý ở bước này).
  final boGiaiMa = await instantiateImageCodec(
    await File(duongDanGoc).readAsBytes(),
  );
  final anhGoc = (await boGiaiMa.getNextFrame()).image;

  // 2. Vẽ lại ảnh lên khung vẽ đã lật trái sang phải.
  final banGhi = PictureRecorder();
  Canvas(banGhi)
    ..translate(anhGoc.width.toDouble(), 0)
    ..scale(-1, 1)
    ..drawImage(anhGoc, Offset.zero, Paint());
  final anhDaLat = await banGhi.endRecording().toImage(
    anhGoc.width,
    anhGoc.height,
  );

  // 3. Ghi ra file mới.
  final duLieuPng = await anhDaLat.toByteData(format: ImageByteFormat.png);
  await File(duongDanMoi)
      .writeAsBytes(duLieuPng!.buffer.asUint8List(), flush: true);

  // 4. Trả lại bộ nhớ.
  anhGoc.dispose();
  anhDaLat.dispose();
  boGiaiMa.dispose();
}
