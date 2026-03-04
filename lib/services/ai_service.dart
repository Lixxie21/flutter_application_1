import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:cloud_functions/cloud_functions.dart';

class AIService {
  // Usando Firebase Functions para llamar a una API de IA
  static Future<String?> summarizeNote(String content) async {
    try {
      // Obtener instancia de Cloud Functions
      final functions = FirebaseFunctions.instance;
      
      // Crear callable function
      final HttpsCallable callable = functions.httpsCallable('summarizeNote');
      
      // Llamar a la función
      final result = await callable.call({
        'content': content,
      });
      
      return result.data['summary'];
    } catch (e) {
      print('Error summarizing note: $e');
      return null;
    }
  }

  static Future<String?> _callOpenAI(String content) async {
    const apiKey = 'TU_API_KEY_OPENAI'; // En producción, usar variables de entorno
    final url = Uri.parse('https://api.openai.com/v1/chat/completions');

    final response = await http.post(
      url,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $apiKey',
      },
      body: jsonEncode({
        'model': 'gpt-3.5-turbo',
        'messages': [
          {
            'role': 'system',
            'content': 'Resume el siguiente texto en 2-3 oraciones:',
          },
          {
            'role': 'user',
            'content': content,
          },
        ],
        'max_tokens': 150,
      }),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return data['choices'][0]['message']['content'];
    }

    return null;
  }

  // Generar título automático
  static Future<String?> generateTitle(String content) async {
    try {
      final HttpsCallable callable = FirebaseFunctions.instance.httpsCallable(
        'generateTitle',
      );

      final result = await callable.call({
        'content': content,
      });

      return result.data['title'];
    } catch (e) {
      print('Error generating title: $e');
      return null;
    }
  }
}