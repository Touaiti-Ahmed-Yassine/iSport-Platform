# US-33 — Recherche mobile (Flutter)

Fichiers à copier dans le projet Flutter de l'équipe (dossier `lib/` existant) :

```
lib/models/sport.dart
lib/models/event_summary.dart
lib/models/page_response.dart
lib/models/event_search_filters.dart
lib/services/api_config.dart
lib/services/event_search_service.dart
lib/utils/formatters.dart
lib/screens/event_search_screen.dart
test/event_search_models_test.dart
```

Si l'équipe a déjà un modèle `Sport` ou un client HTTP commun, réutiliser le sien
et supprimer le doublon (règle anti-conflits de la fiche).

## Dépendance

Le service utilise le paquet officiel `http` (à valider avec l'équipe avant ajout) :

```yaml
dependencies:
  http: ^1.2.2
```

## Brancher l'écran

```dart
EventSearchScreen(
  service: EventSearchService(
    // Renvoie le JWT stocké par l'écran de connexion de l'équipe.
    tokenProvider: () async => authStorage.readToken(),
  ),
  onOpenEvent: (event) => Navigator.pushNamed(context, '/events/${event.id}'),
)
```

## Adresse du backend

- Émulateur Android : `http://10.0.2.2:8080` (par défaut)
- Téléphone réel : `flutter run --dart-define=API_BASE_URL=http://IP_DE_L_ORDINATEUR:8080`
- En HTTP clair sur Android, autoriser le trafic en clair en développement
  (`android:usesCleartextTraffic="true"` dans `AndroidManifest.xml`, debug uniquement).

## Sélecteur de dates en français

`showDateRangePicker` s'affiche en français si l'application déclare
`flutter_localizations` et `locale: Locale('fr')` dans `MaterialApp`.
