import 'package:flutter/widgets.dart';
import 'package:flutter_quill/flutter_quill.dart';

/// Document level operations for images embedded in a note description.
///
/// Every image is kept alone on its own line. That keeps the delta readable,
/// lets flutter_quill render the image as a full width block, and makes
/// moving an image a simple line swap.
class QuillImageHelper {
  /// Share of the editor width an image takes when it is first inserted.
  static const double defaultWidthFactor = 1.0;
  static const double minWidthFactor = 0.2;
  static const double maxWidthFactor = 1.0;

  /// Quill only accepts the css `style` attribute on an embed, so the width
  /// is kept as a percentage of the editor width inside that string.
  static final RegExp _widthPattern = RegExp(r'width\s*:\s*([\d.]+)%');

  /// Reads the stored width of [node] as a fraction of the editor width.
  static double widthFactorOf(Embed node) {
    final style = node.style.attributes[Attribute.style.key]?.value;
    if (style == null) return defaultWidthFactor;

    final match = _widthPattern.firstMatch(style.toString());
    final percent = double.tryParse(match?.group(1) ?? '');
    if (percent == null) return defaultWidthFactor;

    return (percent / 100).clamp(minWidthFactor, maxWidthFactor);
  }

  /// Stores the width of the image at [offset] as a percentage of the
  /// editor width.
  static void setWidthFactor(
    QuillController controller,
    int offset,
    double factor,
  ) {
    if (offset < 0 || offset >= controller.document.length) return;

    final percent =
        (factor.clamp(minWidthFactor, maxWidthFactor) * 100).round();
    controller
      ..skipRequestKeyboard = true
      ..formatText(offset, 1, StyleAttribute('width: $percent%;'));
  }

  /// The editor asks for the keyboard on every document change, and consumes
  /// [QuillController.skipRequestKeyboard] the first time it does. Each edit
  /// below therefore has to re-arm it, otherwise inserting, moving or removing
  /// an image pops the keyboard up.
  static void _edit(
    QuillController controller,
    int index,
    int length,
    Object? data,
    TextSelection? selection,
  ) {
    controller
      ..skipRequestKeyboard = true
      ..replaceText(index, length, data, selection);
  }

  static void _select(QuillController controller, int offset) {
    controller
      ..skipRequestKeyboard = true
      ..updateSelection(
        TextSelection.collapsed(offset: offset),
        ChangeSource.local,
      );
  }

  /// Inserts [source] as a new image line at the current cursor position.
  static void insertImage(QuillController controller, String source) {
    var index = controller.selection.start;
    final selectionLength = controller.selection.end - index;

    if (index < 0 || index >= controller.document.length) {
      index = controller.document.length - 1;
    }
    if (selectionLength > 0) {
      _edit(
        controller,
        index,
        selectionLength,
        '',
        TextSelection.collapsed(offset: index),
      );
    }

    // Break out of the current line so the image never shares it with text.
    final text = controller.document.toPlainText();
    if (index > 0 && index < text.length && text[index - 1] != '\n') {
      _edit(controller, index, 0, '\n', null);
      index += 1;
    }

    _insertImageLine(controller, index, source);
  }

  /// Whether the image at [offset] can still be moved in the given direction.
  static bool canMove(
    QuillController controller,
    int offset, {
    required bool up,
  }) {
    final text = controller.document.toPlainText();
    if (!_ownsLine(text, offset)) return false;

    return up ? offset > 0 : offset + 2 < text.length;
  }

  /// Moves the image line at [offset] one line up or down.
  /// Returns the offset the image ended up at, or null when it did not move.
  static int? moveImage(
    QuillController controller,
    int offset, {
    required bool up,
  }) {
    if (!canMove(controller, offset, up: up)) return null;

    final source = sourceAt(controller, offset);
    if (source == null) return null;

    _edit(controller, offset, 2, '', TextSelection.collapsed(offset: offset));

    final text = controller.document.toPlainText();
    final int target;
    if (up) {
      target = _lineStartOf(text, offset - 1);
    } else {
      final nextBreak = text.indexOf('\n', offset);
      target = nextBreak < 0 ? text.length : nextBreak + 1;
    }

    return _insertImageLine(controller, target, source);
  }

  /// Removes the image at [offset], together with the line it was sitting on.
  static void removeImage(QuillController controller, int offset) {
    final text = controller.document.toPlainText();
    if (offset < 0 || offset >= text.length) return;

    final length =
        _ownsLine(text, offset) && controller.document.length > 2 ? 2 : 1;

    _edit(
      controller,
      offset,
      length,
      '',
      TextSelection.collapsed(offset: offset),
    );
  }

  /// The image source stored at [offset], or null when there is no image there.
  static String? sourceAt(QuillController controller, int offset) {
    if (offset < 0 || offset >= controller.document.length) return null;

    final node = controller.queryNode(offset);
    if (node is! Embed || node.value.type != BlockEmbed.imageType) return null;

    return '${node.value.data}';
  }

  /// Inserts an image followed by a line break at [target].
  /// Returns the offset of the inserted image.
  static int _insertImageLine(
    QuillController controller,
    int target,
    String source,
  ) {
    // A Quill document always ends with a newline and nothing can be inserted
    // past it, so append an empty line first and put the image on it instead.
    if (target >= controller.document.length) {
      final lastIndex = controller.document.length - 1;
      _edit(controller, lastIndex, 0, '\n', null);
      _edit(
        controller,
        lastIndex + 1,
        0,
        BlockEmbed.image(source),
        TextSelection.collapsed(offset: lastIndex + 2),
      );
      return lastIndex + 1;
    }

    // The image only needs a line break of its own when it would otherwise
    // share the line with existing text, or when it would end up as the last
    // line and leave nowhere to keep writing.
    final text = controller.document.toPlainText();
    final needsLineBreak = text[target] != '\n' || target + 1 >= text.length;

    _edit(controller, target, 0, BlockEmbed.image(source), null);
    if (needsLineBreak) {
      _edit(
        controller,
        target + 1,
        0,
        '\n',
        TextSelection.collapsed(offset: target + 2),
      );
    } else {
      _select(controller, target + 2);
    }
    return target;
  }

  /// True when [offset] holds an image that is the only content of its line.
  static bool _ownsLine(String text, int offset) {
    if (offset < 0 || offset >= text.length) return false;
    return _lineStartOf(text, offset) == offset &&
        text.indexOf('\n', offset) == offset + 1;
  }

  static int _lineStartOf(String text, int offset) {
    if (offset <= 0) return 0;
    return text.lastIndexOf('\n', offset - 1) + 1;
  }
}
