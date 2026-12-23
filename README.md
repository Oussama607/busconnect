# BusConnect

Projet de fin d'études : application de transport par bus.

- `mobile/` : application mobile Flutter (stations, lignes, horaires, carte, tickets, notifications, assistant).
- `admin-dashboard/` : tableau de bord d'administration en React (bus, lignes, stations, horaires, tickets, utilisateurs).

Les deux parties communiquent avec une API HTTP sur le port 4000, qui n'est pas incluse dans ce dépôt.

## Clés à renseigner

Les clés ont été retirées du code. Remplacez les valeurs suivantes par vos propres clés, sans les publier :

| Valeur | Fichiers |
| --- | --- |
| `VOTRE_CLE_GOOGLE_MAPS` | `mobile/lib/config.dart`, `mobile/lib/screens/map_screen.dart`, `mobile/lib/screens/station_details_screen.dart`, `mobile/lib/utils/web_dependencies.dart`, `mobile/android/app/src/main/AndroidManifest.xml`, `admin-dashboard/src/app/components/GoogleMapPicker.jsx` |
| `VOTRE_CLE_GEMINI` | `mobile/lib/api_keys.dart` |

## Lancer l'application mobile

Indiquez l'adresse de l'API dans `mobile/lib/config.dart`, puis :

```
cd mobile
flutter pub get
flutter run
```

## Lancer le tableau de bord

L'adresse de l'API se trouve dans `admin-dashboard/src/api/config.js`.

```
cd admin-dashboard
npm install
npm start
```
