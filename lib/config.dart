/// Réglages fixes de l'application (aucun secret ici : ni adresse, ni jeton).
class AppConfig {
  AppConfig._();

  static const String appName = 'Vigie';

  /// Dépôt GitHub utilisé pour la recherche de mises à jour (OTA).
  static const String updateRepository = 'Windgui2771/vigie';

  /// Préfixe du nom de fichier APK publié.
  static const String apkPrefix = 'vigie';
}
