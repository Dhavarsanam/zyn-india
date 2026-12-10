import 'package:flutter/widgets.dart';
import 'package:image_picker/image_picker.dart';

import 'photo_store_io.dart'
    if (dart.library.js_interop) 'photo_store_web.dart'
    as store;

/// Picks photos from the camera / gallery and keeps a durable copy.
class PhotoService {
  PhotoService._();

  static final _picker = ImagePicker();

  /// Lets widget tests supply photos without the platform picker.
  @visibleForTesting
  static Future<List<String>> Function(int limit)? testPicker;

  static Future<List<String>> pickFromGallery({int limit = 12}) async {
    if (limit <= 0) return [];
    final fake = testPicker;
    if (fake != null) return fake(limit);
    final files = limit == 1
        ? [
            ?await _picker.pickImage(
              source: ImageSource.gallery,
              maxWidth: 1600,
              imageQuality: 80,
            ),
          ]
        : await _picker.pickMultiImage(
            maxWidth: 1600,
            imageQuality: 80,
            limit: limit,
          );
    return [for (final f in files.take(limit)) await store.persist(f)];
  }

  static Future<String?> takePhoto() async {
    final f = await _picker.pickImage(
      source: ImageSource.camera,
      maxWidth: 1600,
      imageQuality: 80,
    );
    return f == null ? null : store.persist(f);
  }

  /// Bundled pictures start with assets/; the rest are files or URLs.
  static ImageProvider provider(String path) =>
      path.startsWith('assets/') ? AssetImage(path) : store.provider(path);

  static Future<void> delete(String path) => store.delete(path);
}
