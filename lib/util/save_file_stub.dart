import 'dart:typed_data';

import 'package:share_plus/share_plus.dart';

/// Di HP: buka lembar bagikan, tempat berkas bisa disimpan atau dikirim.
Future<bool> saveFile(String name, Uint8List bytes, String mime) async {
  final res = await SharePlus.instance.share(ShareParams(files: [XFile.fromData(bytes, name: name, mimeType: mime)], fileNameOverrides: [name]));
  return res.status == ShareResultStatus.success;
}
