import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';

/// Stores the images embedded in note descriptions.
///
/// Picked images are copied into a dedicated folder inside the app documents
/// directory. Only the resulting file name is written into the note's Quill
/// delta, never an absolute path, so notes keep working even when the app
/// documents directory changes between installs or OS upgrades.
class NoteImageService {
  static const String folderName = 'note_images';

  static String? _rootPath;
  static int _counter = 0;

  /// Prepares the image folder. Must be awaited once during app start-up.
  static Future<void> init() async {
    final documentsDir = await getApplicationDocumentsDirectory();
    final imagesDir = Directory('${documentsDir.path}/$folderName');
    if (!await imagesDir.exists()) {
      await imagesDir.create(recursive: true);
    }
    _rootPath = imagesDir.path;
  }

  /// Strips any directory part so every note resolves images the same way.
  static String fileNameOf(String source) {
    final normalized = source.replaceAll(r'\', '/');
    return normalized.substring(normalized.lastIndexOf('/') + 1);
  }

  /// Absolute location of a stored image.
  static String resolvePath(String source) {
    final fileName = fileNameOf(source);
    if (_rootPath == null) return fileName;
    return '$_rootPath/$fileName';
  }

  /// Opens the system image picker and copies the selection into storage.
  /// Returns the stored file names, in the order they were picked.
  static Future<List<String>> pickImages() async {
    if (_rootPath == null) return const [];

    final result = await FilePicker.platform.pickFiles(
      type: FileType.image,
      allowMultiple: true,
    );
    if (result == null) return const [];

    final storedNames = <String>[];
    for (final picked in result.files) {
      final sourcePath = picked.path;
      if (sourcePath == null) continue;
      try {
        storedNames.add(await _copyIntoStorage(sourcePath));
      } catch (_) {
        // Skip images that cannot be read instead of failing the whole pick
      }
    }
    return storedNames;
  }

  static Future<String> _copyIntoStorage(String sourcePath) async {
    final name = fileNameOf(sourcePath);
    final dotIndex = name.lastIndexOf('.');
    final extension = dotIndex > 0 ? name.substring(dotIndex) : '.jpg';
    final unique =
        'img_${DateTime.now().microsecondsSinceEpoch}_${_counter++}$extension';

    await File(sourcePath).copy('$_rootPath/$unique');
    return unique;
  }
}
