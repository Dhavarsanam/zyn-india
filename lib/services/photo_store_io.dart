import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

/// Copies a picked photo into the app documents folder, since the picker's
/// temp/cache file can be cleaned up by the OS.
Future<String> persist(XFile file) async {
  final docs = await getApplicationDocumentsDirectory();
  final dir = Directory('${docs.path}/photos');
  if (!dir.existsSync()) dir.createSync(recursive: true);
  final ext = file.name.contains('.') ? file.name.split('.').last : 'jpg';
  final target = '${dir.path}/${DateTime.now().microsecondsSinceEpoch}.$ext';
  await file.saveTo(target);
  return target;
}

ImageProvider provider(String path) =>
    path.startsWith('http') ? DiskCachedImage(path) : FileImage(File(path));

Future<void> delete(String path) async {
  if (path.startsWith('http')) return;
  final f = File(path);
  if (f.existsSync()) await f.delete();
}

/// Network image that is saved to the app cache folder after the first
/// download, so it still shows without internet.
@immutable
class DiskCachedImage extends ImageProvider<DiskCachedImage> {
  const DiskCachedImage(this.url);

  final String url;

  @override
  Future<DiskCachedImage> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture(this);

  @override
  ImageStreamCompleter loadImage(
    DiskCachedImage key,
    ImageDecoderCallback decode,
  ) {
    return MultiFrameImageStreamCompleter(
      codec: _load(decode),
      scale: 1,
      debugLabel: url,
    );
  }

  Future<ui.Codec> _load(ImageDecoderCallback decode) async {
    final bytes = await _bytes();
    return decode(await ui.ImmutableBuffer.fromUint8List(bytes));
  }

  Future<Uint8List> _bytes() async {
    File? file;
    try {
      final dir = await getApplicationCacheDirectory();
      file = File('${dir.path}/photo_cache/${_fileName(url)}');
      if (await file.exists()) return await file.readAsBytes();
    } catch (_) {
      file = null; // No cache folder (e.g. in tests) — just download.
    }

    final client = HttpClient()..userAgent = 'ZYN/1.0 (Flutter app)';
    try {
      final response = await (await client.getUrl(Uri.parse(url))).close();
      if (response.statusCode != HttpStatus.ok) {
        throw HttpException('HTTP ${response.statusCode}', uri: Uri.parse(url));
      }
      final bytes = await consolidateHttpClientResponseBytes(response);
      if (file != null) {
        await file.parent.create(recursive: true);
        await file.writeAsBytes(bytes, flush: true);
      }
      return bytes;
    } finally {
      client.close();
    }
  }

  /// Stable file name for a URL (FNV-1a hash), keeping the extension.
  static String _fileName(String url) {
    var h = 0xcbf29ce484222325;
    for (final c in url.codeUnits) {
      h ^= c;
      h = (h * 0x100000001b3) & 0xFFFFFFFFFFFFFFFF;
    }
    final path = Uri.parse(url).path.toLowerCase();
    final ext = path.endsWith('.png') ? 'png' : 'jpg';
    return '${h.toUnsigned(64).toRadixString(16)}.$ext';
  }

  @override
  bool operator ==(Object other) =>
      other is DiskCachedImage && other.url == url;

  @override
  int get hashCode => url.hashCode;
}
