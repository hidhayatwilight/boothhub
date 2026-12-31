import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../widgets/common.dart';

/// Nomor Indonesia ke format wa.me, mis. `0812-3456` menjadi `628123456`.
String waNumber(String phone) => phone.replaceAll(RegExp(r'[^0-9]'), '').replaceFirst(RegExp(r'^0'), '62');

/// Buka chat WhatsApp. Kalau tidak bisa dibuka, nomornya disalin.
Future<void> openWhatsApp(BuildContext context, String? phone, {String text = ''}) async {
  final number = waNumber(phone ?? '');
  if (number.length < 9) return showInfo(context, 'Nomor WhatsApp belum tersedia.');
  if (await _open(Uri.https('wa.me', '/$number', text.isEmpty ? null : {'text': text}))) return;
  await Clipboard.setData(ClipboardData(text: phone!));
  if (context.mounted) showInfo(context, 'WhatsApp tidak bisa dibuka. Nomor $phone sudah disalin.');
}

/// Bagikan teks lewat WhatsApp; penerimanya dipilih di sana.
Future<void> shareText(BuildContext context, String text) async {
  if (await _open(Uri.https('wa.me', '/', {'text': text}))) return;
  await Clipboard.setData(ClipboardData(text: text));
  if (context.mounted) showInfo(context, 'WhatsApp tidak bisa dibuka. Isinya sudah disalin.');
}

Future<bool> _open(Uri uri) async {
  try {
    return await launchUrl(uri, mode: LaunchMode.externalApplication);
  } catch (_) {
    return false;
  }
}

/// Telepon biasa.
Future<void> telepon(BuildContext context, String hp) async {
  if (await _open(Uri(scheme: 'tel', path: hp.replaceAll(RegExp(r'[^0-9+]'), '')))) return;
  await Clipboard.setData(ClipboardData(text: hp));
  if (context.mounted) showInfo(context, 'Nomor $hp sudah disalin.');
}

/// Buka lokasi di Google Maps.
Future<void> bukaPeta(BuildContext context, String tempat) async {
  if (await _open(Uri.https('www.google.com', '/maps/search/', {'api': '1', 'query': tempat}))) return;
  if (context.mounted) showInfo(context, 'Peta tidak bisa dibuka. Cek koneksi internet.');
}

/// Buka tautan web (hanya https/http).
Future<void> bukaTautan(BuildContext context, String url) async {
  final u = Uri.tryParse(url.trim());
  if (u != null && (u.scheme == 'https' || u.scheme == 'http') && await _open(u)) return;
  if (context.mounted) showInfo(context, 'Tautan tidak bisa dibuka.');
}
