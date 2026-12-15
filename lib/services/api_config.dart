import 'package:flutter/foundation.dart' show kIsWeb;

/// URL base das rotas /api da Vercel.
/// No web usa a própria origem; no app nativo (iOS/Android) Uri.base é
/// file:///, então usamos o domínio de produção.
String apiBaseUrl() {
  if (kIsWeb) {
    final uri = Uri.base;
    return '${uri.scheme}://${uri.host}${uri.hasPort ? ':${uri.port}' : ''}';
  }
  return 'https://autonomojp.vercel.app';
}
