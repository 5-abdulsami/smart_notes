import 'package:flutter/widgets.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:notes_app/core/utils/quill_helper.dart';
import 'package:notes_app/core/utils/quill_image_helper.dart';

/// Renders the document as a readable layout string where `[name]` marks an
/// image line, so the expectations below stay easy to follow.
String layout(QuillController controller) {
  final buffer = StringBuffer();
  for (final op in controller.document.toDelta().toJson()) {
    final insert = op['insert'];
    if (insert is Map && insert['image'] != null) {
      buffer.write('[${insert['image']}]');
    } else {
      buffer.write(insert);
    }
  }
  return buffer.toString();
}

QuillController controllerWith(String text) {
  final controller = QuillController.basic();
  if (text.isNotEmpty) {
    controller.document.insert(0, text);
  }
  return controller;
}

int imageOffset(QuillController controller, String source) {
  final plain = controller.document.toPlainText();
  var index = 0;
  for (final op in controller.document.toDelta().toJson()) {
    final insert = op['insert'];
    if (insert is Map) {
      if (insert['image'] == source) return index;
      index += 1;
    } else {
      index += (insert as String).length;
    }
  }
  return plain.length;
}

void main() {
  group('QuillImageHelper insertion', () {
    test('an image always ends up alone on its own line', () {
      final controller = controllerWith('abcdef');
      controller.updateSelection(
        const TextSelection.collapsed(offset: 3),
        ChangeSource.local,
      );

      QuillImageHelper.insertImage(controller, 'a.jpg');

      expect(layout(controller), equals('abc\n[a.jpg]\ndef\n'));
    });

    test('inserting into an empty note works', () {
      final controller = controllerWith('');

      QuillImageHelper.insertImage(controller, 'a.jpg');

      expect(layout(controller), equals('[a.jpg]\n\n'));
    });

    test('inserting at the end of the note works', () {
      final controller = controllerWith('abc');
      controller.updateSelection(
        const TextSelection.collapsed(offset: 3),
        ChangeSource.local,
      );

      QuillImageHelper.insertImage(controller, 'a.jpg');

      expect(layout(controller), equals('abc\n[a.jpg]\n\n'));
    });

    test('a selection is replaced by the image', () {
      final controller = controllerWith('abcdef');
      controller.updateSelection(
        const TextSelection(baseOffset: 3, extentOffset: 6),
        ChangeSource.local,
      );

      QuillImageHelper.insertImage(controller, 'a.jpg');

      expect(layout(controller), equals('abc\n[a.jpg]\n\n'));
    });
  });

  group('QuillImageHelper moving', () {
    QuillController threeLines() {
      final controller = controllerWith('one\ntwo\nthree');
      controller.updateSelection(
        const TextSelection.collapsed(offset: 7),
        ChangeSource.local,
      );
      QuillImageHelper.insertImage(controller, 'a.jpg');
      return controller;
    }

    test('the fixture starts with the image between two and three', () {
      expect(layout(threeLines()), equals('one\ntwo\n[a.jpg]\nthree\n'));
    });

    test('moving up swaps with the line above', () {
      final controller = threeLines();
      final offset = imageOffset(controller, 'a.jpg');

      final moved = QuillImageHelper.moveImage(controller, offset, up: true);

      expect(moved, isNotNull);
      expect(layout(controller), equals('one\n[a.jpg]\ntwo\nthree\n'));
      expect(moved, equals(imageOffset(controller, 'a.jpg')));
    });

    test('moving up repeatedly reaches the top and then stops', () {
      final controller = threeLines();

      var offset = QuillImageHelper.moveImage(
        controller,
        imageOffset(controller, 'a.jpg'),
        up: true,
      );
      offset = QuillImageHelper.moveImage(controller, offset!, up: true);

      expect(layout(controller), equals('[a.jpg]\none\ntwo\nthree\n'));
      expect(QuillImageHelper.canMove(controller, offset!, up: true), isFalse);
      expect(QuillImageHelper.moveImage(controller, offset, up: true), isNull);
    });

    test('moving down swaps with the line below', () {
      final controller = threeLines();
      final offset = imageOffset(controller, 'a.jpg');

      final moved = QuillImageHelper.moveImage(controller, offset, up: false);

      expect(layout(controller), equals('one\ntwo\nthree\n[a.jpg]\n'));
      expect(moved, equals(imageOffset(controller, 'a.jpg')));
    });

    test('an image on the last line cannot move down', () {
      final controller = threeLines();
      final offset =
          QuillImageHelper.moveImage(controller, imageOffset(controller, 'a.jpg'),
              up: false)!;

      expect(QuillImageHelper.canMove(controller, offset, up: false), isFalse);
      expect(QuillImageHelper.moveImage(controller, offset, up: false), isNull);
    });

    test('two images keep their order while swapping', () {
      final controller = controllerWith('one');
      controller.updateSelection(
        const TextSelection.collapsed(offset: 3),
        ChangeSource.local,
      );
      QuillImageHelper.insertImage(controller, 'a.jpg');
      QuillImageHelper.insertImage(controller, 'b.jpg');
      expect(layout(controller), equals('one\n[a.jpg]\n[b.jpg]\n\n'));

      QuillImageHelper.moveImage(
        controller,
        imageOffset(controller, 'a.jpg'),
        up: false,
      );

      expect(layout(controller), equals('one\n[b.jpg]\n[a.jpg]\n\n'));
    });
  });

  group('QuillImageHelper width and removal', () {
    test('the width is stored and read back as a fraction', () {
      final controller = controllerWith('one');
      QuillImageHelper.insertImage(controller, 'a.jpg');
      final offset = imageOffset(controller, 'a.jpg');

      QuillImageHelper.setWidthFactor(controller, offset, 0.5);

      final node = controller.queryNode(offset)! as Embed;
      expect(QuillImageHelper.widthFactorOf(node), equals(0.5));
    });

    test('an image without a stored width falls back to full width', () {
      final controller = controllerWith('one');
      QuillImageHelper.insertImage(controller, 'a.jpg');

      final node = controller.queryNode(imageOffset(controller, 'a.jpg'))!;
      expect(
        QuillImageHelper.widthFactorOf(node as Embed),
        equals(QuillImageHelper.defaultWidthFactor),
      );
    });

    test('removing takes the empty line with it', () {
      final controller = controllerWith('one\ntwo');
      controller.updateSelection(
        const TextSelection.collapsed(offset: 3),
        ChangeSource.local,
      );
      QuillImageHelper.insertImage(controller, 'a.jpg');
      expect(layout(controller), equals('one\n[a.jpg]\ntwo\n'));

      QuillImageHelper.removeImage(
        controller,
        imageOffset(controller, 'a.jpg'),
      );

      expect(layout(controller), equals('one\ntwo\n'));
    });

    test('image and width survive a save and reload', () {
      final controller = controllerWith('one');
      QuillImageHelper.insertImage(controller, 'a.jpg');
      QuillImageHelper.setWidthFactor(
        controller,
        imageOffset(controller, 'a.jpg'),
        0.4,
      );

      final stored = QuillHelper.documentToJson(controller.document);
      final reloaded = QuillController(
        document: QuillHelper.parseDescription(stored),
        selection: const TextSelection.collapsed(offset: 0),
      );

      expect(layout(reloaded), equals(layout(controller)));
      final node = reloaded.queryNode(imageOffset(reloaded, 'a.jpg'))! as Embed;
      expect(QuillImageHelper.widthFactorOf(node), equals(0.4));
    });

    test('the placeholder character is kept out of note previews', () {
      final controller = controllerWith('one');
      QuillImageHelper.insertImage(controller, 'a.jpg');

      final stored = QuillHelper.documentToJson(controller.document);

      expect(QuillHelper.toPlainText(stored), equals('one'));
    });

    test('removing the only content leaves an empty document', () {
      final controller = controllerWith('');
      QuillImageHelper.insertImage(controller, 'a.jpg');

      QuillImageHelper.removeImage(
        controller,
        imageOffset(controller, 'a.jpg'),
      );

      expect(layout(controller), equals('\n'));
    });
  });
}
