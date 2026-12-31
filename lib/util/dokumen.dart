import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:archive/archive.dart';
import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../widgets/common.dart';
import 'save_file.dart';

/// Pembuat PDF kecil (A4, banyak halaman) tanpa paket tambahan.
class Pdf {
  Pdf(this.judul, {this.sub = ''}) {
    _baru();
    _tulis('BoothHub', 48, 18, tebal: true);
    _y -= 30;
    paragraf(judul, ukuran: 15, tebal: true);
    if (sub.isNotEmpty) paragraf(sub, ukuran: 10);
    garis();
  }
  final String judul, sub;
  final _hal = <StringBuffer>[];
  double _y = 0;
  StringBuffer get _c => _hal.last;

  void _baru() {
    _hal.add(StringBuffer());
    _y = 790;
  }

  void _cukup(double t) {
    if (_y - t < 56) _baru();
  }

  static String _bersih(String s) => s
      .replaceAll(RegExp('[–—]'), '-')
      .replaceAll('•', '-')
      .replaceAll('×', 'x')
      .replaceAll('★', '*')
      .replaceAll('≥', '>=')
      .replaceAll(RegExp(r'[^\x20-\x7E]'), '');
  static String _esc(String s) => _bersih(s).replaceAllMapped(RegExp(r'[\\()]'), (m) => '\\${m[0]}');

  /// Lebar huruf Helvetica (perkiraan cukup untuk memenggal baris).
  static double _lebar(String s, double u) {
    var w = 0.0;
    for (final c in s.codeUnits) {
      final ch = String.fromCharCode(c);
      w += 'iljt.,;:!|\'I ()/-f'.contains(ch) ? .3 : ('mwMW@%'.contains(ch) ? .87 : (c >= 65 && c <= 90 ? .7 : .55));
    }
    return w * u;
  }

  static List<String> _penggal(String s, double lebar, double u) {
    final hasil = <String>[];
    var b = '';
    for (final k in _bersih(s).split(' ')) {
      final n = b.isEmpty ? k : '$b $k';
      if (_lebar(n, u) > lebar && b.isNotEmpty) {
        hasil.add(b);
        b = k;
      } else {
        b = n;
      }
    }
    return hasil..add(b);
  }

  void _tulis(String s, double x, double u, {bool tebal = false, double? y}) => _c.write('BT /${tebal ? 'F2' : 'F1'} $u Tf $x ${y ?? _y} Td (${_esc(s)}) Tj ET\n');

  void paragraf(String s, {double ukuran = 10.5, bool tebal = false, double inden = 0}) {
    for (final b in _penggal(s, 499 - inden, ukuran)) {
      _cukup(ukuran + 5);
      _tulis(b, 48 + inden, ukuran, tebal: tebal);
      _y -= ukuran + 4.5;
    }
    _y -= 3;
  }

  void judulBagian(String s) {
    _cukup(44);
    _y -= 8;
    paragraf(s, ukuran: 12.5, tebal: true);
  }

  void garis() {
    _c.write('0.8 G 48 $_y m 547 $_y l S\n');
    _y -= 16;
  }

  void baris(String k, String v) {
    final isi = _penggal(v, 320, 10.5);
    _cukup(16.0 * isi.length);
    _tulis(k, 48, 10.5);
    for (final b in isi) {
      _tulis(b, 220, 10.5, tebal: true);
      _y -= 16;
    }
  }

  void tabel(List<String> kepala, List<List<String>> isi, List<double> lebar) {
    void satu(List<String> sel, bool tebal) {
      final p = [for (var i = 0; i < sel.length; i++) _penggal(sel[i], 499 * lebar[i] - 8, 8.5)];
      final n = p.map((x) => x.length).reduce((a, b) => a > b ? a : b);
      final t = n * 11.0 + 7;
      _cukup(t + 4);
      if (tebal) _c.write('0.92 0.93 1 rg 48 ${_y - t + 9} 499 $t re f 0 g\n');
      var x = 52.0;
      for (var i = 0; i < p.length; i++) {
        for (var j = 0; j < p[i].length; j++) {
          _tulis(p[i][j], x, 8.5, tebal: tebal, y: _y - j * 11);
        }
        x += 499 * lebar[i];
      }
      _y -= t;
      _c.write('0.85 G 48 ${_y + 9} m 547 ${_y + 9} l S\n');
    }

    satu(kepala, true);
    for (final b in isi) {
      satu(b, false);
    }
    _y -= 8;
  }

  Uint8List simpan() {
    final obj = <String>['<< /Type /Catalog /Pages 2 0 R >>', '<< /Type /Pages /Kids [${[for (var i = 0; i < _hal.length; i++) '${5 + i * 2} 0 R'].join(' ')}] /Count ${_hal.length} >>', '<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>', '<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica-Bold >>'];
    for (var i = 0; i < _hal.length; i++) {
      final s = '${_hal[i]}BT /F1 8 Tf 48 32 Td (${_esc('BoothHub - $judul')}) Tj ET\nBT /F1 8 Tf 520 32 Td (${i + 1}/${_hal.length}) Tj ET\n';
      obj
        ..add('<< /Type /Page /Parent 2 0 R /MediaBox [0 0 595 842] /Contents ${6 + i * 2} 0 R /Resources << /Font << /F1 3 0 R /F2 4 0 R >> >> >>')
        ..add('<< /Length ${s.length} >>\nstream\n${s}endstream');
    }
    final out = StringBuffer('%PDF-1.4\n');
    final pos = <int>[];
    for (var i = 0; i < obj.length; i++) {
      pos.add(out.length);
      out.write('${i + 1} 0 obj\n${obj[i]}\nendobj\n');
    }
    final x = out.length;
    out.write('xref\n0 ${obj.length + 1}\n0000000000 65535 f \n');
    for (final o in pos) {
      out.write('${'$o'.padLeft(10, '0')} 00000 n \n');
    }
    out.write('trailer\n<< /Size ${obj.length + 1} /Root 1 0 R >>\nstartxref\n$x\n%%EOF\n');
    return latin1.encode(out.toString());
  }
}

/// Buku kerja Excel (.xlsx) sederhana: nama lembar -> baris sel.
/// Angka (num) ditulis sebagai angka supaya bisa dijumlahkan di Excel.
Uint8List buatXlsx(Map<String, List<List<Object>>> lembar) {
  String e(Object s) => const HtmlEscape(HtmlEscapeMode.element).convert('$s');
  String kol(int i) => i < 26 ? String.fromCharCode(65 + i) : '${String.fromCharCode(64 + i ~/ 26)}${String.fromCharCode(65 + i % 26)}';
  final a = Archive();
  void f(String n, String isi) {
    final b = utf8.encode('<?xml version="1.0" encoding="UTF-8" standalone="yes"?>\n$isi');
    a.addFile(ArchiveFile(n, b.length, b));
  }

  final nama = lembar.keys.toList();
  const ns = 'http://schemas.openxmlformats.org';
  f('[Content_Types].xml', '<Types xmlns="$ns/package/2006/content-types"><Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/><Default Extension="xml" ContentType="application/xml"/><Override PartName="/xl/workbook.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/><Override PartName="/xl/styles.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.styles+xml"/>${[for (var i = 1; i <= nama.length; i++) '<Override PartName="/xl/worksheets/sheet$i.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>'].join()}</Types>');
  f('_rels/.rels', '<Relationships xmlns="$ns/package/2006/relationships"><Relationship Id="rId1" Type="$ns/officeDocument/2006/relationships/officeDocument" Target="xl/workbook.xml"/></Relationships>');
  f('xl/workbook.xml', '<workbook xmlns="$ns/spreadsheetml/2006/main" xmlns:r="$ns/officeDocument/2006/relationships"><sheets>${[for (var i = 0; i < nama.length; i++) '<sheet name="${e(nama[i])}" sheetId="${i + 1}" r:id="rId${i + 1}"/>'].join()}</sheets></workbook>');
  f('xl/_rels/workbook.xml.rels', '<Relationships xmlns="$ns/package/2006/relationships">${[for (var i = 1; i <= nama.length; i++) '<Relationship Id="rId$i" Type="$ns/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet$i.xml"/>'].join()}<Relationship Id="rId${nama.length + 1}" Type="$ns/officeDocument/2006/relationships/styles" Target="styles.xml"/></Relationships>');
  f('xl/styles.xml', '<styleSheet xmlns="$ns/spreadsheetml/2006/main"><fonts count="2"><font><sz val="11"/><name val="Calibri"/></font><font><b/><sz val="11"/><name val="Calibri"/></font></fonts><fills count="2"><fill><patternFill patternType="none"/></fill><fill><patternFill patternType="gray125"/></fill></fills><borders count="1"><border/></borders><cellStyleXfs count="1"><xf/></cellStyleXfs><cellXfs count="3"><xf xfId="0"/><xf xfId="0" fontId="1" applyFont="1"/><xf xfId="0" numFmtId="3" applyNumberFormat="1"/></cellXfs></styleSheet>');
  for (var i = 0; i < nama.length; i++) {
    final b = lembar[nama[i]]!;
    final n = b.fold(1, (m, r) => r.length > m ? r.length : m);
    final s = StringBuffer('<worksheet xmlns="$ns/spreadsheetml/2006/main"><cols>');
    for (var c = 0; c < n; c++) {
      final w = b.fold(8, (m, r) => c < r.length && '${r[c]}'.length > m ? '${r[c]}'.length : m).clamp(8, 48);
      s.write('<col min="${c + 1}" max="${c + 1}" width="${w + 2}" customWidth="1"/>');
    }
    s.write('</cols><sheetData>');
    for (var r = 0; r < b.length; r++) {
      s.write('<row r="${r + 1}">');
      for (var c = 0; c < b[r].length; c++) {
        final v = b[r][c], ref = '${kol(c)}${r + 1}';
        s.write(v is num ? '<c r="$ref" s="2"><v>$v</v></c>' : '<c r="$ref" t="inlineStr"${r == 0 ? ' s="1"' : ''}><is><t xml:space="preserve">${e(v)}</t></is></c>');
      }
      s.write('</row>');
    }
    s.write('</sheetData></worksheet>');
    f('xl/worksheets/sheet${i + 1}.xml', s.toString());
  }
  return ZipEncoder().encodeBytes(a);
}

const mimePdf = 'application/pdf', mimeXlsx = 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet', mimePng = 'image/png';

/// Simpan berkas lalu beri tahu hasilnya.
Future<void> unduh(BuildContext context, String nama, Uint8List isi, String mime) async {
  final bersih = nama.replaceAll(RegExp(r'[^\w.\-]+'), '_');
  try {
    final ok = await saveFile(bersih, isi, mime);
    if (context.mounted && ok) showInfo(context, '$bersih sudah disimpan.');
  } catch (_) {
    if (context.mounted) showInfo(context, 'Berkas gagal disimpan. Coba lagi.');
  }
}

/// Gambar tiket (PNG) berisi QR dan keterangannya.
Future<Uint8List> gambarTiket({required String kode, required String judul, required List<String> baris}) async {
  const w = 800.0, h = 1080.0;
  final rec = ui.PictureRecorder();
  final c = Canvas(rec);
  c.drawRect(const Rect.fromLTWH(0, 0, w, h), Paint()..color = const Color(0xFFE9EAFF));
  c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(40, 40, w - 80, h - 80), const Radius.circular(40)), Paint()..color = Colors.white);
  void t(String s, double y, double u, {FontWeight b = FontWeight.w500, Color k = const Color(0xFF1A1936), String f = 'InstrumentSans'}) {
    final p = TextPainter(text: TextSpan(text: s, style: TextStyle(fontFamily: f, fontSize: u, fontWeight: b, color: k)), textDirection: TextDirection.ltr, textAlign: TextAlign.center, maxLines: 2)..layout(minWidth: w - 140, maxWidth: w - 140);
    p.paint(c, Offset(70, y));
  }

  t('BoothHub', 84, 34, b: FontWeight.w700, k: const Color(0xFF4A47D5), f: 'RedHatText');
  t(judul, 144, 38, b: FontWeight.w700, f: 'RedHatText');
  c.save();
  c.translate(170, 260);
  QrPainter(data: kode, version: QrVersions.auto, eyeStyle: const QrEyeStyle(eyeShape: QrEyeShape.square, color: Color(0xFF1A1936)), dataModuleStyle: const QrDataModuleStyle(dataModuleShape: QrDataModuleShape.square, color: Color(0xFF1A1936))).paint(c, const Size(460, 460));
  c.restore();
  t(kode, 752, 34, b: FontWeight.w600, k: const Color(0xFF4A47D5), f: 'SourceCodePro');
  for (var i = 0; i < baris.length; i++) {
    t(baris[i], 818 + i * 46, 28);
  }
  final img = await rec.endRecording().toImage(w.toInt(), h.toInt());
  final d = await img.toByteData(format: ui.ImageByteFormat.png);
  return d!.buffer.asUint8List();
}
