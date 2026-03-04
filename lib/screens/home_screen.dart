import 'package:flutter/material.dart';
import 'package:flutter_application_1/models/note.dart';
import 'package:flutter_application_1/services/firebase_service.dart';
import 'package:flutter_application_1/services/biometric_auth_service.dart';
import 'package:flutter_application_1/services/storage_service.dart';
import 'package:flutter_application_1/services/ai_service.dart';
import 'package:flutter_application_1/services/calendar_service.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final BiometricAuthService _biometricAuth = BiometricAuthService();
  bool _showPrivateNotes = false;
  String? _selectedFilter = 'Todas';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Mis Notas'),
        actions: [
          // Filtro de notas
          PopupMenuButton<String>(
            icon: const Icon(Icons.filter_list),
            onSelected: (value) {
              setState(() {
                _selectedFilter = value;
              });
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'Todas',
                child: Text('Todas las notas'),
              ),
              const PopupMenuItem(
                value: 'Privadas',
                child: Text('Solo privadas'),
              ),
              const PopupMenuItem(
                value: 'Públicas',
                child: Text('Solo públicas'),
              ),
              const PopupMenuItem(
                value: 'Con recordatorio',
                child: Text('Con recordatorio'),
              ),
            ],
          ),
          // Botón de logout
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await FirebaseService.signOut();
              if (mounted) {
                Navigator.pushReplacementNamed(context, '/login');
              }
            },
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _addNote(context),
        child: const Icon(Icons.add),
      ),
      body: StreamBuilder<List<Note>>(
        stream: FirebaseService.getNotes(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          var notes = snapshot.data ?? [];

          // Aplicar filtros
          if (_selectedFilter == 'Privadas') {
            notes = notes.where((n) => n.isPrivate).toList();
          } else if (_selectedFilter == 'Públicas') {
            notes = notes.where((n) => !n.isPrivate).toList();
          } else if (_selectedFilter == 'Con recordatorio') {
            notes = notes.where((n) => n.reminder != null).toList();
          }

          if (notes.isEmpty) {
            return const Center(
              child: Text(
                'No tienes notas aún. ¡Agrega una!',
                style: TextStyle(fontSize: 18),
              ),
            );
          }

          return ListView.builder(
            itemCount: notes.length,
            itemBuilder: (context, index) {
              final note = notes[index];
              return Card(
                margin: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 4,
                ),
                child: ListTile(
                  leading: note.imageUrl != null
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: Image.network(
                            note.imageUrl!,
                            width: 50,
                            height: 50,
                            fit: BoxFit.cover,
                          ),
                        )
                      : note.isPrivate
                          ? const Icon(Icons.lock, color: Colors.grey)
                          : const Icon(Icons.note),
                  title: Text(
                    note.title,
                    style: TextStyle(
                      fontWeight: note.summary != null
                          ? FontWeight.bold
                          : FontWeight.normal,
                    ),
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (note.summary != null)
                        Text(
                          note.summary!,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12),
                        ),
                      if (note.reminder != null)
                        Row(
                          children: [
                            const Icon(
                              Icons.alarm,
                              size: 14,
                              color: Colors.red,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '${note.reminder!.day}/${note.reminder!.month} ${note.reminder!.hour}:${note.reminder!.minute.toString().padLeft(2, '0')}',
                              style: const TextStyle(color: Colors.red),
                            ),
                          ],
                        ),
                    ],
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.delete),
                        onPressed: () async {
                          await FirebaseService.deleteNote(note.id);
                        },
                      ),
                      const SizedBox(width: 8),
                      Icon(
                        note.isPrivate ? Icons.lock : Icons.lock_open,
                        size: 16,
                        color: note.isPrivate ? Colors.orange : Colors.green,
                      ),
                    ],
                  ),
                  onTap: () => _editNote(context, note),
                ),
              );
            },
          );
        },
      ),
    );
  }

  void _addNote(BuildContext context) async {
    final titleController = TextEditingController();
    final contentController = TextEditingController();
    DateTime? reminder;
    XFile? selectedImage;
    bool isPrivate = false;
    String? summary;
    bool isGeneratingSummary = false;

    await showDialog(
      context: context,
      builder: (_) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: const Text('Nueva Nota'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: titleController,
                      decoration: const InputDecoration(
                        labelText: 'Título',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: contentController,
                      decoration: const InputDecoration(
                        labelText: 'Contenido',
                        border: OutlineInputBorder(),
                      ),
                      maxLines: 5,
                    ),
                    const SizedBox(height: 12),
                    
                    // Botón para generar resumen con IA
                    if (contentController.text.length > 100)
                      ElevatedButton.icon(
                        onPressed: isGeneratingSummary
                            ? null
                            : () async {
                                setState(() => isGeneratingSummary = true);
                                final result = await AIService.summarizeNote(
                                  contentController.text,
                                );
                                setState(() {
                                  summary = result;
                                  isGeneratingSummary = false;
                                });
                              },
                        icon: isGeneratingSummary
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.auto_awesome),
                        label: Text(
                          isGeneratingSummary
                              ? 'Generando...'
                              : 'Generar resumen con IA',
                        ),
                      ),
                    
                    if (summary != null) ...[
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.blue.shade50,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Resumen generado:',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(summary!),
                          ],
                        ),
                      ),
                    ],

                    const SizedBox(height: 12),
                    
                    // Opciones de recordatorio
                    ElevatedButton.icon(
                      onPressed: () async {
                        final date = await showDatePicker(
                          context: context,
                          firstDate: DateTime.now(),
                          lastDate: DateTime(2100),
                          initialDate: reminder ?? DateTime.now(),
                        );

                        if (date == null) return;

                        final time = await showTimePicker(
                          context: context,
                          initialTime: TimeOfDay.now(),
                        );

                        if (time == null) return;

                        setState(() {
                          reminder = DateTime(
                            date.year,
                            date.month,
                            date.day,
                            time.hour,
                            time.minute,
                          );
                        });
                      },
                      icon: const Icon(Icons.alarm),
                      label: Text(
                        reminder == null
                            ? 'Agregar recordatorio'
                            : 'Recordatorio: ${reminder!.day}/${reminder!.month} ${reminder!.hour}:${reminder!.minute}',
                      ),
                    ),
                    
                    const SizedBox(height: 12),
                    
                    // Opción de imagen
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () async {
                              final image = await StorageService.pickImage();
                              if (image != null) {
                                setState(() => selectedImage = image);
                              }
                            },
                            icon: const Icon(Icons.photo),
                            label: const Text('Galería'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () async {
                              final image = await StorageService.takePhoto();
                              if (image != null) {
                                setState(() => selectedImage = image);
                              }
                            },
                            icon: const Icon(Icons.camera_alt),
                            label: const Text('Cámara'),
                          ),
                        ),
                      ],
                    ),
                    
                    if (selectedImage != null) ...[
                      const SizedBox(height: 8),
                      Image.file(
                        File(selectedImage!.path),
                        height: 100,
                        fit: BoxFit.cover,
                      ),
                    ],
                    
                    const SizedBox(height: 12),
                    
                    // Opción de nota privada
                    SwitchListTile(
                      title: const Text('Nota privada'),
                      subtitle: const Text('Requerirá autenticación biométrica'),
                      value: isPrivate,
                      onChanged: (value) async {
                        if (value) {
                          // Verificar disponibilidad biométrica
                          final available = await _biometricAuth
                              .isBiometricAvailable();
                          if (!available) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Biometría no disponible en este dispositivo'
                                ),
                              ),
                            );
                            return;
                          }
                        }
                        setState(() => isPrivate = value);
                      },
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancelar'),
                ),
                ElevatedButton(
                  onPressed: () async {
                    if (titleController.text.isEmpty) return;

                    // Subir imagen si existe
                    String? imageUrl;
                    if (selectedImage != null) {
                      imageUrl = await StorageService.uploadImage(
                        image: selectedImage!,
                        noteId: DateTime.now().toString(),
                      );
                    }

                    // Crear evento en calendario si hay recordatorio
                    String? calendarEventId;
                    if (reminder != null) {
                      calendarEventId = await CalendarService.createEvent(
                        title: titleController.text,
                        description: contentController.text,
                        startTime: reminder!,
                      );
                    }

                    final note = Note(
                      id: DateTime.now().toString(),
                      title: titleController.text,
                      content: contentController.text,
                      reminder: reminder,
                      createdAt: DateTime.now(),
                      imageUrl: imageUrl,
                      summary: summary,
                      isPrivate: isPrivate,
                      calendarEventId: calendarEventId,
                    );

                    await FirebaseService.createNote(note);

                    if (mounted) Navigator.pop(context);
                  },
                  child: const Text('Guardar'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _editNote(BuildContext context, Note note) async {
    // Si la nota es privada, pedir autenticación biométrica
    if (note.isPrivate) {
      final authenticated = await _biometricAuth.authenticateWithBiometrics();
      if (!authenticated) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('No se pudo autenticar'),
          ),
        );
        return;
      }
    }

    final titleController = TextEditingController(text: note.title);
    final contentController = TextEditingController(text: note.content);
    DateTime? reminder = note.reminder;
    XFile? selectedImage;
    String? summary = note.summary;
    bool isPrivate = note.isPrivate;
    bool isGeneratingSummary = false;

    await showDialog(
      context: context,
      builder: (_) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: const Text('Editar Nota'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: titleController,
                      decoration: const InputDecoration(
                        labelText: 'Título',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: contentController,
                      decoration: const InputDecoration(
                        labelText: 'Contenido',
                        border: OutlineInputBorder(),
                      ),
                      maxLines: 5,
                    ),
                    
                    if (contentController.text.length > 100)
                      ElevatedButton.icon(
                        onPressed: isGeneratingSummary
                            ? null
                            : () async {
                                setState(() => isGeneratingSummary = true);
                                final result = await AIService.summarizeNote(
                                  contentController.text,
                                );
                                setState(() {
                                  summary = result;
                                  isGeneratingSummary = false;
                                });
                              },
                        icon: isGeneratingSummary
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.auto_awesome),
                        label: Text(
                          isGeneratingSummary
                              ? 'Generando...'
                              : 'Generar resumen con IA',
                        ),
                      ),
                    
                    if (summary != null) ...[
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.blue.shade50,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Resumen:',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                            Text(summary!),
                          ],
                        ),
                      ),
                    ],

                    if (note.imageUrl != null) ...[
                      const SizedBox(height: 8),
                      Image.network(
                        note.imageUrl!,
                        height: 100,
                        fit: BoxFit.cover,
                      ),
                    ],
                    
                    const SizedBox(height: 12),
                    
                    ElevatedButton.icon(
                      onPressed: () async {
                        final date = await showDatePicker(
                          context: context,
                          firstDate: DateTime.now(),
                          lastDate: DateTime(2100),
                          initialDate: reminder ?? DateTime.now(),
                        );

                        if (date == null) return;

                        final time = await showTimePicker(
                          context: context,
                          initialTime: TimeOfDay.now(),
                        );

                        if (time == null) return;

                        setState(() {
                          reminder = DateTime(
                            date.year,
                            date.month,
                            date.day,
                            time.hour,
                            time.minute,
                          );
                        });
                      },
                      icon: const Icon(Icons.alarm),
                      label: Text(
                        reminder == null
                            ? 'Agregar recordatorio'
                            : 'Actualizar recordatorio',
                      ),
                    ),
                    
                    const SizedBox(height: 12),
                    
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () async {
                              final image = await StorageService.pickImage();
                              if (image != null) {
                                setState(() => selectedImage = image);
                              }
                            },
                            icon: const Icon(Icons.photo),
                            label: const Text('Cambiar imagen'),
                          ),
                        ),
                      ],
                    ),
                    
                    SwitchListTile(
                      title: const Text('Nota privada'),
                      value: isPrivate,
                      onChanged: (value) {
                        setState(() => isPrivate = value);
                      },
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancelar'),
                ),
                ElevatedButton(
                  onPressed: () async {
                    if (titleController.text.isEmpty) return;

                    String? imageUrl = note.imageUrl;
                    if (selectedImage != null) {
                      // Eliminar imagen anterior si existe
                      if (note.imageUrl != null) {
                        await StorageService.deleteImage(note.imageUrl!);
                      }
                      imageUrl = await StorageService.uploadImage(
                        image: selectedImage!,
                        noteId: note.id,
                      );
                    }

                    // Actualizar evento en calendario si existe
                    if (note.calendarEventId != null && reminder != null) {
                      await CalendarService.updateEvent(
                        eventId: note.calendarEventId!,
                        title: titleController.text,
                        description: contentController.text,
                        startTime: reminder,
                      );
                    } else if (reminder != null) {
                      // Crear nuevo evento en calendario
                      final eventId = await CalendarService.createEvent(
                        title: titleController.text,
                        description: contentController.text,
                        startTime: reminder!,
                      );
                      if (eventId != null) {
                        note.calendarEventId = eventId;
                      }
                    }

                    final updatedNote = Note(
                      id: note.id,
                      title: titleController.text,
                      content: contentController.text,
                      reminder: reminder,
                      createdAt: note.createdAt,
                      updatedAt: DateTime.now(),
                      imageUrl: imageUrl,
                      summary: summary,
                      isPrivate: isPrivate,
                      calendarEventId: note.calendarEventId,
                    );

                    await FirebaseService.updateNote(updatedNote);

                    if (mounted) Navigator.pop(context);
                  },
                  child: const Text('Actualizar'),
                ),
              ],
            );
          },
        );
      },
    );
  }
}