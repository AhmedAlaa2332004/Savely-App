import 'storage_service.dart';

class AppState {
  // ================= DATA =================
  static String? userFullName;
  static final List<Map<String, dynamic>> passwords = [];
  static final List<Map<String, dynamic>> notes = [];
  static final List<Map<String, dynamic>> cards = [];
  static final List<Map<String, dynamic>> files = [];

  // ================= LOAD ALL =================
  static Future<void> loadAll() async {
    userFullName = await StorageService.loadFullName();

    final loadedPasswords = await StorageService.loadPasswords();
    final loadedNotes = await StorageService.loadNotes();
    final loadedCards = await StorageService.loadCards();
    final loadedFiles = await StorageService.loadFiles();

    passwords
      ..clear()
      ..addAll(loadedPasswords);

    notes
      ..clear()
      ..addAll(loadedNotes);

    cards
      ..clear()
      ..addAll(loadedCards);

    files
      ..clear()
      ..addAll(loadedFiles);
  }

  // ================= SAVE =================
  static Future<void> savePasswords() async {
    await StorageService.savePasswords(passwords);
  }

  static Future<void> saveNotes() async {
    await StorageService.saveNotes(notes);
  }

  static Future<void> saveCards() async {
    await StorageService.saveCards(cards);
  }

  static Future<void> saveFiles() async {
    await StorageService.saveFiles(files);
  }

  // ================= CLEAR (ON LOCK ONLY) =================
  static void clear() {
    userFullName = null;
    passwords.clear();
    notes.clear();
    cards.clear();
    files.clear();
  }
}
