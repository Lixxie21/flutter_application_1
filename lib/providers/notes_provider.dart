import 'package:flutter/material.dart';
import '../models/note.dart';
import '../services/firebase_service.dart';

class NotesProvider extends ChangeNotifier {
  List<Note> _notes = [];
  bool _isLoading = false;
  String? _error;
  String _currentFilter = 'Todas';

  List<Note> get notes {
    // Aplicar filtros
    switch (_currentFilter) {
      case 'Privadas':
        return _notes.where((n) => n.isPrivate).toList();
      case 'Públicas':
        return _notes.where((n) => !n.isPrivate).toList();
      case 'Con recordatorio':
        return _notes.where((n) => n.reminder != null).toList();
      default:
        return _notes;
    }
  }

  bool get isLoading => _isLoading;
  String? get error => _error;
  String get currentFilter => _currentFilter;

  // Cargar notas desde Firestore
  Future<void> loadNotes() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _notes = await FirebaseService.getNotes().first;
      _error = null;
    } catch (e) {
      _error = 'Error al cargar notas: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Agregar nota
  Future<void> addNote(Note note) async {
    try {
      await FirebaseService.createNote(note);
      // No necesitamos actualizar _notes manualmente porque el stream de Firestore lo hará
    } catch (e) {
      _error = 'Error al agregar nota: $e';
      notifyListeners();
    }
  }

  // Actualizar nota
  Future<void> updateNote(Note note) async {
    try {
      await FirebaseService.updateNote(note);
    } catch (e) {
      _error = 'Error al actualizar nota: $e';
      notifyListeners();
    }
  }

  // Eliminar nota
  Future<void> deleteNote(String noteId) async {
    try {
      await FirebaseService.deleteNote(noteId);
    } catch (e) {
      _error = 'Error al eliminar nota: $e';
      notifyListeners();
    }
  }

  // Cambiar filtro
  void setFilter(String filter) {
    _currentFilter = filter;
    notifyListeners();
  }

  // Limpiar error
  void clearError() {
    _error = null;
    notifyListeners();
  }
}