import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../auth/application/auth_providers.dart';

final propertyTranslationServiceProvider = Provider<PropertyTranslationService>((ref) {
  return PropertyTranslationService(ref.watch(supabaseClientProvider));
});

class PropertyTranslationService {
  final SupabaseClient _client;

  const PropertyTranslationService(this._client);

  Future<String> translate({
    required String text,
    required String targetLanguage,
    String sourceLanguage = 'auto',
  }) async {
    final response = await _client.functions.invoke(
      'translate-text',
      body: {
        'text': text,
        'sourceLanguage': sourceLanguage,
        'targetLanguage': targetLanguage,
      },
    );
    final data = response.data;
    if (data is Map && data['translatedText'] is String) {
      return data['translatedText'] as String;
    }
    return text;
  }
}
