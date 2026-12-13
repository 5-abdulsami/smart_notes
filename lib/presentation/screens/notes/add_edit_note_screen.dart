import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:get/get.dart';
import '../../controllers/note_controller.dart';
import '../../controllers/category_controller.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/quill_helper.dart';
import '../../../core/utils/quill_image_helper.dart';
import '../../../data/models/note_model.dart';
import '../../../data/services/note_image_service.dart';
import '../../widgets/note_image_embed_builder.dart';

class AddEditNoteScreen extends StatefulWidget {
  final NoteModel? note;

  const AddEditNoteScreen({super.key, this.note});

  @override
  State<AddEditNoteScreen> createState() => _AddEditNoteScreenState();
}

class _AddEditNoteScreenState extends State<AddEditNoteScreen> {
  final NoteController controller = Get.find<NoteController>();
  final CategoryController categoryController = Get.find<CategoryController>();
  late TextEditingController titleController;
  late QuillController quillController;
  final FocusNode editorFocusNode = FocusNode();
  final ScrollController editorScrollController = ScrollController();
  String? selectedCategoryId;

  /// The note being edited. Starts as [AddEditNoteScreen.note] and is set
  /// after the first save of a new note, so later saves update it.
  NoteModel? _note;
  bool _isSaving = false;

  /// Bumped when the editor's content size changes, so the jump buttons
  /// appear or hide even when nothing scrolled.
  final ValueNotifier<int> _editorMetricsChanged = ValueNotifier(0);

  @override
  void initState() {
    super.initState();
    _note = widget.note;
    titleController = TextEditingController(text: widget.note?.title ?? '');

    final doc = QuillHelper.parseDescription(widget.note?.description);
    quillController = QuillController(
      document: doc,
      selection: const TextSelection.collapsed(offset: 0),
    );

    if (widget.note != null) {
      selectedCategoryId = widget.note!.categoryId;
    } else {
      if (controller.selectedCategoryId.value != 'all') {
        selectedCategoryId = controller.selectedCategoryId.value;
      }
    }
  }

  @override
  void dispose() {
    titleController.dispose();
    quillController.dispose();
    editorFocusNode.dispose();
    editorScrollController.dispose();
    _editorMetricsChanged.dispose();
    super.dispose();
  }

  Future<void> _saveNote() async {
    if (_isSaving) return;
    if (titleController.text.trim().isEmpty) {
      Get.snackbar('Error', 'Please enter a note title');
      return;
    }

    final descriptionJson = QuillHelper.documentToJson(
      quillController.document,
    );

    _isSaving = true;
    try {
      final note = _note;
      if (note == null) {
        final created = await controller.addNote(
          titleController.text.trim(),
          descriptionJson,
          categoryId: selectedCategoryId,
        );
        if (mounted) setState(() => _note = created);
      } else {
        note.title = titleController.text.trim();
        note.description = descriptionJson;
        note.categoryId = selectedCategoryId;
        await controller.updateNote(note);
      }
    } finally {
      _isSaving = false;
    }
  }

  void _scrollEditorTo({required bool bottom}) {
    if (!editorScrollController.hasClients) return;
    final position = editorScrollController.position;
    editorScrollController.animateTo(
      bottom ? position.maxScrollExtent : 0,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOut,
    );
  }

  Widget _buildScrollButtons() {
    return ListenableBuilder(
      listenable: Listenable.merge([
        editorScrollController,
        _editorMetricsChanged,
      ]),
      builder: (context, _) {
        if (!editorScrollController.hasClients ||
            !editorScrollController.position.hasContentDimensions) {
          return const SizedBox.shrink();
        }
        final position = editorScrollController.position;
        final canGoUp = position.pixels > 0;
        final canGoDown = position.pixels < position.maxScrollExtent;
        if (!canGoUp && !canGoDown) return const SizedBox.shrink();

        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (canGoUp)
              FloatingActionButton.small(
                heroTag: 'note_scroll_top',
                onPressed: () => _scrollEditorTo(bottom: false),
                tooltip: 'Jump to top',
                child: const Icon(Icons.keyboard_double_arrow_up),
              ),
            if (canGoUp && canGoDown) SizedBox(height: Responsive.spacing8),
            if (canGoDown)
              FloatingActionButton.small(
                heroTag: 'note_scroll_bottom',
                onPressed: () => _scrollEditorTo(bottom: true),
                tooltip: 'Jump to bottom',
                child: const Icon(Icons.keyboard_double_arrow_down),
              ),
          ],
        );
      },
    );
  }

  Widget _buildToolbar() {
    final divider = SizedBox(
      height: kDefaultToolbarSize * 1.4,
      child: const QuillToolbarDivider(Axis.horizontal),
    );

    return Row(
      children: [
        QuillToolbarHistoryButton(controller: quillController, isUndo: true),
        QuillToolbarHistoryButton(controller: quillController, isUndo: false),
        divider,
        QuillToolbarToggleStyleButton(
          controller: quillController,
          attribute: Attribute.ol,
        ),
        QuillToolbarToggleStyleButton(
          controller: quillController,
          attribute: Attribute.ul,
        ),
        QuillToolbarToggleCheckListButton(controller: quillController),
        divider,
        QuillToolbarFontSizeButton(controller: quillController),
        QuillToolbarToggleStyleButton(
          controller: quillController,
          attribute: Attribute.bold,
        ),
        QuillToolbarToggleStyleButton(
          controller: quillController,
          attribute: Attribute.italic,
        ),
        QuillToolbarToggleStyleButton(
          controller: quillController,
          attribute: Attribute.underline,
        ),
        QuillToolbarToggleStyleButton(
          controller: quillController,
          attribute: Attribute.strikeThrough,
        ),
        QuillToolbarColorButton(
          controller: quillController,
          isBackground: false,
        ),
        QuillToolbarColorButton(
          controller: quillController,
          isBackground: true,
        ),
        QuillToolbarClearFormatButton(controller: quillController),
        divider,
        for (final alignment in const [
          Attribute.leftAlignment,
          Attribute.centerAlignment,
          Attribute.rightAlignment,
          Attribute.justifyAlignment,
        ])
          QuillToolbarToggleStyleButton(
            controller: quillController,
            attribute: alignment,
          ),
        divider,
        QuillToolbarSelectHeaderStyleDropdownButton(
          controller: quillController,
        ),
        divider,
        QuillToolbarToggleStyleButton(
          controller: quillController,
          attribute: Attribute.blockQuote,
        ),
        QuillToolbarIndentButton(controller: quillController, isIncrease: true),
        QuillToolbarIndentButton(
          controller: quillController,
          isIncrease: false,
        ),
        divider,
        QuillToolbarLinkStyleButton(controller: quillController),
      ],
    );
  }

  Future<void> _insertImages() async {
    // Picking an image is not typing, so let the keyboard go before the
    // system picker takes over and focus comes back with it.
    FocusManager.instance.primaryFocus?.unfocus();

    final fileNames = await NoteImageService.pickImages();
    for (final fileName in fileNames) {
      QuillImageHelper.insertImage(quillController, fileName);
    }
  }

  void _copyDescription() {
    final plainText = QuillHelper.stripEmbedPlaceholders(
      quillController.document.toPlainText(),
    ).trim();
    if (plainText.isNotEmpty) {
      Clipboard.setData(ClipboardData(text: plainText));
      Get.snackbar(
        'Copied',
        'Description copied to clipboard',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: AppTheme.secondaryColor,
        colorText: AppTheme.textPrimary,
      );
    }
  }

  void _exportNote() {
    if (titleController.text.trim().isEmpty) {
      Get.snackbar('Error', 'Please enter a note title before exporting');
      return;
    }

    final descriptionJson = QuillHelper.documentToJson(
      quillController.document,
    );
    final noteToExport =
        _note ??
        NoteModel(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          title: titleController.text.trim(),
          description: descriptionJson,
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
          categoryId: selectedCategoryId,
        );

    if (_note != null) {
      noteToExport.title = titleController.text.trim();
      noteToExport.description = descriptionJson;
    }

    controller.exportNote(noteToExport);
  }

  void _deleteNote() {
    Get.dialog(
      AlertDialog(
        backgroundColor: AppTheme.secondaryColor,
        title: const Text('Delete Note'),
        content: const Text('Are you sure you want to delete this note?'),
        actions: [
          TextButton(onPressed: () => Get.back(), child: const Text('Cancel')),
          TextButton(
            onPressed: () {
              Get.back();
              controller.deleteNote(_note!.id);
            },
            child: const Text(
              'Delete',
              style: TextStyle(color: AppTheme.errorColor),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_note == null ? 'Add Note' : 'Edit Note'),
        actions: [
          IconButton(
            icon: const Icon(Icons.file_download_outlined),
            onPressed: _exportNote,
            tooltip: 'Export as README.md',
          ),
          IconButton(
            icon: const Icon(Icons.copy_rounded),
            onPressed: _copyDescription,
            tooltip: 'Copy text',
          ),
          if (_note != null)
            IconButton(
              icon: Icon(Icons.delete, size: Responsive.iconSize24),
              onPressed: _deleteNote,
            ),
          IconButton(
            icon: Icon(Icons.check, size: Responsive.iconSize24),
            onPressed: _saveNote,
            tooltip: 'Save',
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: EdgeInsets.all(Responsive.spacing16),
            child: TextField(
              controller: titleController,
              decoration: const InputDecoration(
                labelText: 'Title',
                hintText: 'Enter note title',
              ),
              style: TextStyle(
                fontSize: Responsive.fontSize18,
                fontWeight: FontWeight.w600,
              ),
              maxLines: 1,
            ),
          ),
          Obx(() {
            final categories = categoryController.categories;
            if (categories.isEmpty) return const SizedBox.shrink();

            return Container(
              height: Responsive.spacing40,
              margin: EdgeInsets.only(bottom: Responsive.spacing8),
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: EdgeInsets.symmetric(horizontal: Responsive.spacing16),
                children: [
                  ChoiceChip(
                    label: const Text('Uncategorized'),
                    selected: selectedCategoryId == null,
                    onSelected: (selected) {
                      setState(() => selectedCategoryId = null);
                    },
                  ),
                  SizedBox(width: Responsive.spacing8),
                  ...categories.map((category) {
                    return Padding(
                      padding: EdgeInsets.only(right: Responsive.spacing8),
                      child: ChoiceChip(
                        label: Text(category.name),
                        selected: selectedCategoryId == category.id,
                        onSelected: (selected) {
                          setState(
                            () => selectedCategoryId = selected
                                ? category.id
                                : null,
                          );
                        },
                        selectedColor: AppTheme.accentColor.withValues(
                          alpha: 0.3,
                        ),
                        checkmarkColor: AppTheme.accentColor,
                      ),
                    );
                  }),
                ],
              ),
            );
          }),
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              color: AppTheme.secondaryColor,
            ),
            margin: EdgeInsets.symmetric(horizontal: Responsive.spacing16),
            padding: EdgeInsets.symmetric(
              horizontal: Responsive.spacing4,
              vertical: Responsive.spacing4,
            ),
            child: Row(
              children: [
                IconButton(
                  icon: Icon(
                    Icons.add_photo_alternate_outlined,
                    size: Responsive.iconSize24,
                    color: AppTheme.accentColor,
                  ),
                  onPressed: _insertImages,
                  tooltip: 'Insert image',
                ),
                Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: _buildToolbar(),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: Responsive.spacing8),
          Expanded(
            child: Stack(
              children: [
                Positioned.fill(
                  child: NotificationListener<ScrollMetricsNotification>(
                    onNotification: (notification) {
                      if (notification.depth == 0) {
                        _editorMetricsChanged.value++;
                      }
                      return false;
                    },
                    child: Container(
                      color: AppTheme.primaryColor,
                      padding: EdgeInsets.symmetric(
                        horizontal: Responsive.spacing16,
                        vertical: Responsive.spacing8,
                      ),
                      child: QuillEditor(
                        controller: quillController,
                        scrollController: editorScrollController,
                        focusNode: editorFocusNode,
                        config: QuillEditorConfig(
                          embedBuilders: const [NoteImageEmbedBuilder()],
                          placeholder: 'Start writing...',
                          scrollable: true,
                          autoFocus: false,
                          expands: true,
                          padding: EdgeInsets.zero,
                          customStyles: DefaultStyles(
                            paragraph: DefaultTextBlockStyle(
                              TextStyle(
                                fontSize: Responsive.fontSize16,
                                color: AppTheme.textPrimary,
                                height: 1.5,
                              ),
                              const HorizontalSpacing(0, 0),
                              const VerticalSpacing(0, 0),
                              const VerticalSpacing(0, 0),
                              null,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  right: Responsive.spacing16,
                  bottom: Responsive.spacing16,
                  child: _buildScrollButtons(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
