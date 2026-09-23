import 'dart:convert';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import '../models/note_model.dart';
import '../../core/utils/quill_helper.dart';
import 'note_image_service.dart';

class ExportResult {
  final bool success;
  final bool canceled;
  final String filePath;
  final String? errorMessage;

  ExportResult({
    required this.success,
    this.canceled = false,
    required this.filePath,
    this.errorMessage,
  });
}

class MarkdownExportService {
  /// Converts a note (title + rich text description) into a clean Markdown string formatted like a README.md.
  static String convertToMarkdown(NoteModel note) {
    final buffer = StringBuffer();

    // Title as Top-level Heading 1
    final titleText = note.title.trim().isNotEmpty ? note.title.trim() : 'Untitled Note';
    buffer.writeln('# $titleText');
    buffer.writeln();

    // Convert Quill description to Markdown
    final doc = QuillHelper.parseDescription(note.description);
    final deltaOps = doc.toDelta().toJson();

    final bodyMarkdown = _deltaOpsToMarkdown(deltaOps);
    buffer.write(bodyMarkdown);

    return '${buffer.toString().trim()}\n';
  }

  /// Converts Quill Delta ops into clean Markdown string.
  static String _deltaOpsToMarkdown(List<dynamic> ops) {
    final buffer = StringBuffer();
    var currentLineText = StringBuffer();

    for (var op in ops) {
      if (op is! Map) continue;
      final insert = op['insert'];
      final attrs = op['attributes'] as Map<String, dynamic>?;

      if (insert is String) {
        final lines = insert.split('\n');
        for (int i = 0; i < lines.length; i++) {
          final lineSegment = lines[i];
          if (lineSegment.isNotEmpty) {
            currentLineText.write(_formatInlineText(lineSegment, attrs));
          }

          // A newline indicates end of a line or block
          if (i < lines.length - 1) {
            final lineStr = currentLineText.toString();
            final blockAttr = attrs; // Attributes on \n apply to the line block

            if (blockAttr != null && blockAttr.containsKey('header')) {
              final level = blockAttr['header'] as int? ?? 1;
              final prefix = '#' * level;
              buffer.writeln('$prefix $lineStr');
            } else if (blockAttr != null && blockAttr.containsKey('list')) {
              final listType = blockAttr['list'];
              if (listType == 'bullet') {
                buffer.writeln('- $lineStr');
              } else if (listType == 'ordered') {
                buffer.writeln('1. $lineStr');
              } else if (listType == 'checked') {
                buffer.writeln('- [x] $lineStr');
              } else if (listType == 'unchecked') {
                buffer.writeln('- [ ] $lineStr');
              } else {
                buffer.writeln('- $lineStr');
              }
            } else if (blockAttr != null && blockAttr.containsKey('blockquote')) {
              buffer.writeln('> $lineStr');
            } else if (blockAttr != null && blockAttr.containsKey('code-block')) {
              buffer.writeln('```');
              buffer.writeln(lineStr);
              buffer.writeln('```');
            } else {
              buffer.writeln(lineStr);
            }

            currentLineText.clear();
          }
        }
      } else if (insert is Map && insert['image'] != null) {
        // Embedded images are exported as a Markdown image pointing at the
        // file on this device.
        final source = NoteImageService.resolvePath('${insert['image']}');
        currentLineText.write('![image]($source)');
      }
    }

    // Flush any remaining text
    if (currentLineText.isNotEmpty) {
      buffer.writeln(currentLineText.toString());
    }

    return buffer.toString();
  }

  /// Applies inline Markdown formatting (bold, italic, strike, link, code)
  static String _formatInlineText(String text, Map<String, dynamic>? attrs) {
    if (attrs == null || attrs.isEmpty) return text;

    var formatted = text;

    if (attrs['code'] == true) {
      return '`$formatted`';
    }

    if (attrs['bold'] == true) {
      formatted = '**$formatted**';
    }
    if (attrs['italic'] == true) {
      formatted = '*$formatted*';
    }
    if (attrs['strike'] == true) {
      formatted = '~~$formatted~~';
    }
    if (attrs.containsKey('link') && attrs['link'] is String) {
      final url = attrs['link'];
      formatted = '[$formatted]($url)';
    }

    return formatted;
  }

  /// Sanitizes note title for safe file naming.
  static String sanitizeFilename(String title) {
    var clean = title.trim().toLowerCase();
    clean = clean.replaceAll(RegExp(r'[^\w\s-]'), '');
    clean = clean.replaceAll(RegExp(r'\s+'), '_');
    if (clean.isEmpty) {
      clean = 'note';
    }
    return clean;
  }

  /// Prompts system File Picker allowing the user to select destination folder & filename.
  static Future<ExportResult> exportNote(NoteModel note) async {
    try {
      final baseName = sanitizeFilename(note.title);
      final fileName = '$baseName.md';
      final content = convertToMarkdown(note);
      final bytes = utf8.encode(content);

      final String? outputFile = await FilePicker.platform.saveFile(
        dialogTitle: 'Select where to save README.md',
        fileName: fileName,
        type: FileType.custom,
        allowedExtensions: ['md'],
        bytes: bytes,
      );

      if (outputFile == null) {
        return ExportResult(
          success: false,
          canceled: true,
          filePath: '',
        );
      }

      final file = File(outputFile);
      if (!await file.exists()) {
        await file.writeAsString(content, encoding: utf8);
      }

      return ExportResult(
        success: true,
        filePath: outputFile,
      );
    } catch (e) {
      return ExportResult(
        success: false,
        filePath: '',
        errorMessage: e.toString(),
      );
    }
  }
}
