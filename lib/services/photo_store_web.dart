import 'package:flutter/widgets.dart';
import 'package:image_picker/image_picker.dart';

/// On web the picker returns a blob URL; it lives as long as the tab.
Future<String> persist(XFile file) async => file.path;

ImageProvider provider(String path) => NetworkImage(path);

Future<void> delete(String path) async {}
