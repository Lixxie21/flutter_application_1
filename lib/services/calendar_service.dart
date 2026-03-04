import 'package:google_sign_in/google_sign_in.dart';
import 'package:googleapis/calendar/v3.dart' as calendar;
import 'package:googleapis_auth/auth_io.dart' as auth;
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';

class CalendarService {
  static final GoogleSignIn _googleSignIn = GoogleSignIn(
    scopes: [calendar.CalendarApi.calendarScope],
  );

  // Crear evento en Google Calendar
  static Future<String?> createEvent({
    required String title,
    required String description,
    required DateTime startTime,
    String? location,
  }) async {
    try {
      final GoogleSignInAccount? account = await _googleSignIn.signIn();
      if (account == null) return null;

      final GoogleSignInAuthentication auth = await account.authentication;
      final client = http.Client();
      final calendarApi = calendar.CalendarApi(client);

      // Crear evento
      final event = calendar.Event();
      event.summary = title;
      event.description = description;
      event.location = location;
      event.start = calendar.EventDateTime()
        ..dateTime = startTime
        ..timeZone = DateTime.now().timeZoneName;
      event.end = calendar.EventDateTime()
        ..dateTime = startTime.add(const Duration(hours: 1))
        ..timeZone = DateTime.now().timeZoneName;

      // Agregar recordatorio
      event.reminders = calendar.EventReminders()
        ..useDefault = false
        ..overrides = [
          calendar.EventReminder()..method = 'popup'..minutes = 30,
          calendar.EventReminder()..method = 'email'..minutes = 60,
        ];

      final inserted = await calendarApi.events.insert(
        event,
        'primary',
      );

      return inserted.id;
    } catch (e) {
      print('Error creating calendar event: $e');
      return null;
    }
  }

  // Actualizar evento
  static Future<bool> updateEvent({
    required String eventId,
    String? title,
    String? description,
    DateTime? startTime,
  }) async {
    try {
      final GoogleSignInAccount? account = await _googleSignIn.signIn();
      if (account == null) return false;

      final GoogleSignInAuthentication auth = await account.authentication;
      final client = http.Client();
      final calendarApi = calendar.CalendarApi(client);

      // Obtener evento existente
      final event = await calendarApi.events.get(
        'primary',
        eventId,
      );

      // Actualizar campos
      if (title != null) event.summary = title;
      if (description != null) event.description = description;
      if (startTime != null) {
        event.start!.dateTime = startTime;
        event.end!.dateTime = startTime.add(const Duration(hours: 1));
      }

      await calendarApi.events.update(
        event,
        'primary',
        eventId,
      );

      return true;
    } catch (e) {
      print('Error updating calendar event: $e');
      return false;
    }
  }

  // Eliminar evento
  static Future<bool> deleteEvent(String eventId) async {
    try {
      final GoogleSignInAccount? account = await _googleSignIn.signIn();
      if (account == null) return false;

      final GoogleSignInAuthentication auth = await account.authentication;
      final client = http.Client();
      final calendarApi = calendar.CalendarApi(client);

      await calendarApi.events.delete(
        'primary',
        eventId,
      );

      return true;
    } catch (e) {
      print('Error deleting calendar event: $e');
      return false;
    }
  }
}