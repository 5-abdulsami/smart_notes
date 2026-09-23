import 'dart:convert';
import 'dart:io';
import 'package:hive/hive.dart';
import 'package:file_picker/file_picker.dart';
import 'package:get/get.dart';
import '../models/category_model.dart';
import '../models/task_model.dart';
import '../models/note_model.dart';
import '../models/calendar_event_model.dart';

class StorageService extends GetxService {
  static const String tasksBox = 'tasks';
  static const String notesBox = 'notes';
  static const String eventsBox = 'events';
  static const String categoriesBox = 'categories';

  Box<TaskModel>? _tasksBox;
  Box<NoteModel>? _notesBox;
  Box<CalendarEventModel>? _eventsBox;
  Box<CategoryModel>? _categoriesBox;

  Box<TaskModel> get tasks => _tasksBox!;
  Box<NoteModel> get notes => _notesBox!;
  Box<CalendarEventModel> get events => _eventsBox!;
  Box<CategoryModel> get categories => _categoriesBox!;

  Future<void> init() async {
    _tasksBox = await Hive.openBox<TaskModel>(tasksBox);
    _notesBox = await Hive.openBox<NoteModel>(notesBox);
    _eventsBox = await Hive.openBox<CalendarEventModel>(eventsBox);
    _categoriesBox = await Hive.openBox<CategoryModel>(categoriesBox);
  }

  // Backup all data to JSON with Custom Location
  Future<String?> backupData() async {
    try {
      final Map<String, dynamic> backup = {
        'version': '1.1',
        'timestamp': DateTime.now().toIso8601String(),
        'tasks': tasks.values.map((task) => task.toJson()).toList(),
        'notes': notes.values.map((note) => note.toJson()).toList(),
        'events': events.values.map((event) => event.toJson()).toList(),
        'categories': categories.values
            .map((category) => category.toJson())
            .toList(),
      };
      // ... (rest of backupData remains similar)
      final jsonString = const JsonEncoder.withIndent('  ').convert(backup);
      final fileName =
          'notes_app_backup_${DateTime.now().millisecondsSinceEpoch}.json';

      // Let user choose where to save the file
      String? outputFile = await FilePicker.platform.saveFile(
        dialogTitle: 'Please select where to save your backup',
        fileName: fileName,
        type: FileType.custom,
        allowedExtensions: ['json'],
        bytes: utf8.encode(jsonString),
      );

      if (outputFile == null) return null; // User canceled

      // On some platforms the picker already wrote the bytes it was given.
      final file = File(outputFile);
      if (!await file.exists()) {
        await file.writeAsString(jsonString);
      }

      Get.snackbar(
        'Success',
        'Backup saved successfully',
        snackPosition: SnackPosition.BOTTOM,
        duration: const Duration(seconds: 4),
      );

      return outputFile;
    } catch (e) {
      Get.snackbar(
        'Error',
        'Failed to create backup: $e',
        snackPosition: SnackPosition.BOTTOM,
      );
      return null;
    }
  }

  // Restore data from JSON file
  Future<bool> restoreData() async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['json'],
      );

      if (result == null || result.files.single.path == null) return false;

      final file = File(result.files.single.path!);
      final jsonString = await file.readAsString();
      final Map<String, dynamic> backup = jsonDecode(jsonString);

      // Parse the whole backup before touching the boxes, so a damaged or
      // unrelated file can never leave the app with half of its data.
      final restoredTasks = _parseAll(backup['tasks'], TaskModel.fromJson);
      final restoredNotes = _parseAll(backup['notes'], NoteModel.fromJson);
      final restoredEvents =
          _parseAll(backup['events'], CalendarEventModel.fromJson);
      final restoredCategories =
          _parseAll(backup['categories'], CategoryModel.fromJson);

      // Clear existing data
      await tasks.clear();
      await notes.clear();
      await events.clear();
      await categories.clear();

      for (final task in restoredTasks) {
        await tasks.put(task.id, task);
      }
      for (final note in restoredNotes) {
        await notes.put(note.id, note);
      }
      for (final event in restoredEvents) {
        await events.put(event.id, event);
      }
      for (final category in restoredCategories) {
        await categories.put(category.id, category);
      }

      Get.snackbar(
        'Success',
        'Data restored successfully!',
        snackPosition: SnackPosition.BOTTOM,
      );

      return true;
    } catch (e) {
      Get.snackbar(
        'Error',
        'Failed to restore data: $e',
        snackPosition: SnackPosition.BOTTOM,
      );
      return false;
    }
  }

  /// Builds every model in a backup section up front. Throws on the first
  /// malformed entry, which keeps [restoreData] all-or-nothing.
  List<T> _parseAll<T>(
    dynamic section,
    T Function(Map<String, dynamic>) fromJson,
  ) {
    if (section is! List) return <T>[];
    return section
        .whereType<Map>()
        .map((item) => fromJson(Map<String, dynamic>.from(item)))
        .toList();
  }

  // Category operations
  Future<void> addCategory(CategoryModel category) async =>
      await categories.put(category.id, category);
  Future<void> updateCategory(CategoryModel category) async =>
      await categories.put(category.id, category);
  Future<void> deleteCategory(String id) async => await categories.delete(id);

  // Task operations
  Future<void> addTask(TaskModel task) async => await tasks.put(task.id, task);
  Future<void> updateTask(TaskModel task) async =>
      await tasks.put(task.id, task);
  Future<void> deleteTask(String id) async => await tasks.delete(id);

  // Note operations
  Future<void> addNote(NoteModel note) async => await notes.put(note.id, note);
  Future<void> updateNote(NoteModel note) async =>
      await notes.put(note.id, note);
  Future<void> deleteNote(String id) async => await notes.delete(id);

  // Event operations
  Future<void> addEvent(CalendarEventModel event) async =>
      await events.put(event.id, event);
  Future<void> updateEvent(CalendarEventModel event) async =>
      await events.put(event.id, event);
  Future<void> deleteEvent(String id) async => await events.delete(id);
}
