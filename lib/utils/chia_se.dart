import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pinmo/data/co_so_du_lieu.dart';
import 'package:pinmo/models/mo_hinh.dart';
import 'package:pinmo/utils/ngon_ngu.dart';
import 'package:pinmo/utils/tien_ich.dart';
import 'package:share_plus/share_plus.dart';

/// Nút ⭐ cho ảnh ('khoanh_khac') hoặc bài nhật ký ('nhat_ky').
class NutYeuThich extends StatelessWidget {
  final String bang;
  final int id;
  final bool yeuThich;
  const NutYeuThich(this.bang, this.id, this.yeuThich, {super.key});

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: yeuThich ? tr('Bỏ yêu thích') : tr('Yêu thích'),
    isSelected: yeuThich,
    onPressed: () => thu(context, () => csdl.datYeuThich(bang, id, !yeuThich)),
    icon: const Icon(Icons.star_border),
    selectedIcon: const Icon(Icons.star, color: Color(0xFFFFB300)),
  );
}

/// Cắt giữa ảnh [nguon] thành hình vuông cạnh tối đa [canh] px, lưu PNG vào [dich].
Future<void> catVuong(String nguon, String dich, {int canh = 1080}) async {
  final buf = await ui.ImmutableBuffer.fromUint8List(
    await File(nguon).readAsBytes(),
  );
  final d = await ui.ImageDescriptor.encoded(buf);
  final ti = min(1.0, canh / min(d.width, d.height));
  final codec = await d.instantiateCodec(
    targetWidth: (d.width * ti).round(),
    targetHeight: (d.height * ti).round(),
  );
  final anh = (await codec.getNextFrame()).image;
  final s = min(anh.width, anh.height);
  final ghi = ui.PictureRecorder();
  Canvas(ghi).drawImageRect(
    anh,
    Rect.fromLTWH(
      (anh.width - s) / 2,
      (anh.height - s) / 2,
      s.toDouble(),
      s.toDouble(),
    ),
    Rect.fromLTWH(0, 0, s.toDouble(), s.toDouble()),
    Paint()..filterQuality = FilterQuality.high,
  );
  final vuong = await ghi.endRecording().toImage(s, s);
  final png = await vuong.toByteData(format: ui.ImageByteFormat.png);
  await File(dich).writeAsBytes(png!.buffer.asUint8List(), flush: true);
  anh.dispose();
  vuong.dispose();
  codec.dispose();
  d.dispose();
  buf.dispose();
}

String _dongChuyen(int chuyenId, DateTime luc) {
  final c = csdl.timChuyen(chuyenId);
  return [?c?.ten, dinhDangNgay(luc)].join(' · ');
}

/// Gửi ảnh đã cắt vuông kèm ghi chú qua ứng dụng khác.
Future<void> chiaSeKhoanhKhac(BuildContext context, KhoanhKhac k) =>
    thu(context, () async {
      final dich = p.join(
        (await getTemporaryDirectory()).path,
        'pinmo_${k.id}.png',
      );
      await catVuong(csdl.duongDanAnh(k.anh), dich);
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(dich, mimeType: 'image/png')],
          text: [
            if (k.ghiChu.isNotEmpty) k.ghiChu,
            if (k.diaDiem.isNotEmpty) '📍 ${k.diaDiem}',
            _dongChuyen(k.chuyenId, k.thoiGian),
          ].join('\n'),
        ),
      );
    });

/// Gửi nội dung bài nhật ký kèm các ảnh trong bài.
Future<void> chiaSeNhatKy(BuildContext context, NhatKy n) =>
    thu(context, () async {
      await SharePlus.instance.share(
        ShareParams(
          subject: n.tieuDe,
          text: [
            n.tieuDe,
            [
              _dongChuyen(n.chuyenId, n.thoiGian),
              if (n.diaDiem.isNotEmpty) '📍 ${n.diaDiem}',
              ?n.tamTrang,
              ?n.thoiTiet,
            ].join(' · '),
            '',
            n.noiDung,
          ].join('\n'),
          files: [for (final a in n.anh) XFile(csdl.duongDanAnh(a))],
        ),
      );
    });
