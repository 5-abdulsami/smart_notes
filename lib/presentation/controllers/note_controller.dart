import 'package:get/get.dart';
import '../../data/models/note_model.dart';
import '../../data/services/storage_service.dart';
import '../../data/services/markdown_export_service.dart';
import '../../core/utils/quill_helper.dart';

class NoteController extends GetxController {
  final StorageService _storage = Get.find<StorageService>();

  final RxList<NoteModel> notes = <NoteModel>[].obs;
  final RxString searchQuery = ''.obs;
  final RxString selectedCategoryId = 'all'.obs;

  @override
  void onInit() {
    super.onInit();
    loadNotes();
  }

  void loadNotes() {
    final allNotes = _storage.notes.values.toList();
    // Sort: Pinned first, then by order
    allNotes.sort((a, b) {
      if (a.isPinned != b.isPinned) {
        return b.isPinned ? 1 : -1;
      }
      return a.order.compareTo(b.order);
    });
    notes.value = allNotes;
  }

  List<NoteModel> get filteredNotes {
    var filtered = notes.toList();

    // Category Filter
    if (selectedCategoryId.value != 'all') {
      filtered = filtered
          .where((note) => note.categoryId == selectedCategoryId.value)
          .toList();
    }

    // Search Filter
    if (searchQuery.isNotEmpty) {
      filtered = filtered.where((note) {
        final plainTextDescription = QuillHelper.toPlainText(note.description);
        return note.title.toLowerCase().contains(
              searchQuery.value.toLowerCase(),
            ) ||
            plainTextDescription.toLowerCase().contains(
              searchQuery.value.toLowerCase(),
            );
      }).toList();
    }

    return filtered;
  }

  /// Saves a new note and returns it. The editor stays open, so later saves
  /// of the same note go through [updateNote].
  Future<NoteModel> addNote(
    String title,
    String description, {
    double fontSize = 16.0,
    bool isBold = false,
    bool isUnderline = false,
    String? categoryId,
  }) async {
    final note = NoteModel(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      title: title,
      description: description,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
      order: 0,
      fontSize: fontSize,
      isBold: isBold,
      isUnderline: isUnderline,
      categoryId: categoryId,
    );

    // Shift all existing notes' orders
    for (var n in notes) {
      n.order++;
      await _storage.updateNote(n);
    }

    await _storage.addNote(note);
    loadNotes();
    _showSavedSnackbar();
    return note;
  }

  Future<void> updateNote(NoteModel note) async {
    note.updatedAt = DateTime.now();
    await _storage.updateNote(note);
    loadNotes();
    _showSavedSnackbar();
  }

  void _showSavedSnackbar() {
    Get.closeAllSnackbars();
    Get.snackbar(
      'Saved',
      'Note saved',
      snackPosition: SnackPosition.BOTTOM,
      duration: const Duration(seconds: 1),
    );
  }

  void setCategory(String categoryId) {
    selectedCategoryId.value = categoryId;
  }

  Future<void> togglePin(NoteModel note) async {
    note.isPinned = !note.isPinned;
    await _storage.updateNote(note);
    loadNotes();
  }

  Future<void> deleteNote(String id) async {
    await _storage.deleteNote(id);
    loadNotes();
    Get.back();
    Get.snackbar('Success', 'Note deleted successfully');
  }

  Future<void> reorderNotes(int oldIndex, int newIndex) async {
    if (newIndex > oldIndex) {
      newIndex -= 1;
    }

    final note = notes.removeAt(oldIndex);
    notes.insert(newIndex, note);

    // Update order for all notes
    for (int i = 0; i < notes.length; i++) {
      notes[i].order = i;
      await _storage.updateNote(notes[i]);
    }

    loadNotes();
  }

  Future<void> exportNote(NoteModel note) async {
    final result = await MarkdownExportService.exportNote(note);
    if (result.success) {
      Get.snackbar(
        'Export Successful',
        'Saved to ${result.filePath}',
        snackPosition: SnackPosition.BOTTOM,
        duration: const Duration(seconds: 4),
      );
    } else if (!result.canceled) {
      Get.snackbar(
        'Export Failed',
        result.errorMessage ?? 'Failed to export note',
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }

  void updateSearchQuery(String query) {
    searchQuery.value = query;
  }
}
