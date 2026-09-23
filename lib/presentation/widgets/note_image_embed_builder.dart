import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_quill/flutter_quill.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/quill_image_helper.dart';
import '../../core/utils/responsive.dart';
import '../../data/services/note_image_service.dart';

/// Renders the images embedded in a note description and, while editing,
/// exposes the move / resize / remove actions through a bottom sheet.
class NoteImageEmbedBuilder extends EmbedBuilder {
  const NoteImageEmbedBuilder();

  @override
  String get key => BlockEmbed.imageType;

  @override
  Widget build(BuildContext context, EmbedContext embedContext) {
    final source = '${embedContext.node.value.data}';
    final widthFactor = QuillImageHelper.widthFactorOf(embedContext.node);

    return Padding(
      padding: EdgeInsets.symmetric(vertical: Responsive.spacing8),
      child: LayoutBuilder(
        builder: (context, constraints) {
          // The editor gives block embeds a bounded width. Fall back to the
          // screen width for the rare inline case, which is unbounded.
          final available = constraints.maxWidth.isFinite
              ? constraints.maxWidth
              : Responsive.screenWidth;

          return Align(
            alignment: Alignment.centerLeft,
            child: GestureDetector(
              onTap: embedContext.readOnly
                  ? null
                  : () => _showOptions(context, embedContext),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(Responsive.radius8),
                child: _NoteImage(
                  source: source,
                  width: available * widthFactor,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  void _showOptions(BuildContext context, EmbedContext embedContext) {
    final offset = embedContext.node.documentOffset;
    if (offset < 0) return;

    // Keep the keyboard down: swallow the editor's own request for the tap
    // that opened the sheet, and drop focus before the sheet takes it so
    // there is nothing to restore when it closes.
    embedContext.controller.skipRequestKeyboard = true;
    FocusManager.instance.primaryFocus?.unfocus();

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppTheme.secondaryColor,
      shape: RoundedRectangleBorder(
        borderRadius:
            BorderRadius.vertical(top: Radius.circular(Responsive.radius16)),
      ),
      builder: (_) => NoteImageOptionsSheet(
        controller: embedContext.controller,
        offset: offset,
        widthFactor: QuillImageHelper.widthFactorOf(embedContext.node),
      ),
    );
  }
}

class _NoteImage extends StatelessWidget {
  final String source;
  final double width;

  const _NoteImage({required this.source, required this.width});

  @override
  Widget build(BuildContext context) {
    return Image.file(
      File(NoteImageService.resolvePath(source)),
      width: width,
      fit: BoxFit.contain,
      gaplessPlayback: true,
      errorBuilder: (context, error, stackTrace) => Container(
        width: width,
        padding: EdgeInsets.symmetric(vertical: Responsive.spacing24),
        color: AppTheme.cardColor,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.broken_image_outlined,
              size: Responsive.iconSize28,
              color: AppTheme.textSecondary,
            ),
            SizedBox(height: Responsive.spacing8),
            Text(
              'Image unavailable',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: Responsive.fontSize12,
                color: AppTheme.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Move, resize and remove actions for a single embedded image.
class NoteImageOptionsSheet extends StatefulWidget {
  final QuillController controller;
  final int offset;
  final double widthFactor;

  const NoteImageOptionsSheet({
    super.key,
    required this.controller,
    required this.offset,
    required this.widthFactor,
  });

  @override
  State<NoteImageOptionsSheet> createState() => _NoteImageOptionsSheetState();
}

class _NoteImageOptionsSheetState extends State<NoteImageOptionsSheet> {
  late int _offset = widget.offset;
  late double _widthFactor = widget.widthFactor;

  void _move({required bool up}) {
    final newOffset =
        QuillImageHelper.moveImage(widget.controller, _offset, up: up);
    if (newOffset == null) return;
    setState(() => _offset = newOffset);
  }

  void _remove() {
    QuillImageHelper.removeImage(widget.controller, _offset);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final canMoveUp =
        QuillImageHelper.canMove(widget.controller, _offset, up: true);
    final canMoveDown =
        QuillImageHelper.canMove(widget.controller, _offset, up: false);

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.all(Responsive.spacing16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Image',
              style: TextStyle(
                fontSize: Responsive.fontSize18,
                fontWeight: FontWeight.w600,
                color: AppTheme.textPrimary,
              ),
            ),
            SizedBox(height: Responsive.spacing16),
            Row(
              children: [
                Text(
                  'Size',
                  style: TextStyle(
                    fontSize: Responsive.fontSize14,
                    color: AppTheme.textSecondary,
                  ),
                ),
                const Spacer(),
                Text(
                  '${(_widthFactor * 100).round()}%',
                  style: TextStyle(
                    fontSize: Responsive.fontSize14,
                    color: AppTheme.textPrimary,
                  ),
                ),
              ],
            ),
            Slider(
              value: _widthFactor,
              min: QuillImageHelper.minWidthFactor,
              max: QuillImageHelper.maxWidthFactor,
              divisions: 16,
              onChanged: (value) {
                setState(() => _widthFactor = value);
                QuillImageHelper.setWidthFactor(
                  widget.controller,
                  _offset,
                  value,
                );
              },
            ),
            SizedBox(height: Responsive.spacing8),
            Row(
              children: [
                Expanded(
                  child: _ActionButton(
                    icon: Icons.arrow_upward_rounded,
                    label: 'Move up',
                    onPressed: canMoveUp ? () => _move(up: true) : null,
                  ),
                ),
                SizedBox(width: Responsive.spacing8),
                Expanded(
                  child: _ActionButton(
                    icon: Icons.arrow_downward_rounded,
                    label: 'Move down',
                    onPressed: canMoveDown ? () => _move(up: false) : null,
                  ),
                ),
                SizedBox(width: Responsive.spacing8),
                Expanded(
                  child: _ActionButton(
                    icon: Icons.delete_outline_rounded,
                    label: 'Remove',
                    color: AppTheme.errorColor,
                    onPressed: _remove,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
  final Color? color;

  const _ActionButton({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final foreground = onPressed == null
        ? AppTheme.textSecondary.withValues(alpha: 0.4)
        : (color ?? AppTheme.accentColor);

    return TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        foregroundColor: foreground,
        padding: EdgeInsets.symmetric(vertical: Responsive.spacing12),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: Responsive.iconSize24, color: foreground),
          SizedBox(height: Responsive.spacing4),
          Text(
            label,
            style: TextStyle(
              fontSize: Responsive.fontSize12,
              color: foreground,
            ),
          ),
        ],
      ),
    );
  }
}
