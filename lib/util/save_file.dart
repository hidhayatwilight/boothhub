import 'dart:typed_data';

import 'save_file_stub.dart' if (dart.library.js_interop) 'save_file_web.dart' as impl;

/// Menyimpan berkas: diunduh di browser, lembar bagikan di HP.
/// Mengembalikan `false` bila batal disimpan.
Future<bool> saveFile(String name, Uint8List bytes, String mime) => impl.saveFile(name, bytes, mime);
