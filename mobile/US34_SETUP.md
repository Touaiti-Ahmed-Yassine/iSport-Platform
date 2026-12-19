# US-34 — Configuration Mobile Chat & Push Notifications (Flutter)

> **Statut :** Couche chat & push préparée derrière des interfaces propres (`ChatService`, `PushNotificationProvider`).  
> **Aucune dépendance Firebase ni fichier secret n'a été ajouté** tant que l'équipe n'a pas validé le fournisseur push (Ahmed Yassine) et le contrat backend chat US-19/20/21 (Amine).

---

## 1. Intégration avec la branche `feature/sprint2-maram-us32`

Quand la PR mobile `US-32` sera fusionnée dans la branche d'intégration :
1. Instancier `ChatService` avec `ApiService.baseUrl` et le token JWT courant.
2. Ajouter un bouton **« Discussion »** dans `event_details_screen.dart` qui ouvre `EventChatScreen`.
3. Initialiser `PushNotificationCoordinator` après le login (`ApiService.saveSession(...)`), et appeler `retryPendingRegistration()` lors d'une reconnexion réseau.
4. Appeler `unregisterOnLogout()` lors de `ApiService.logout()`.

---

## 2. Placeholders FCM (si Firebase Cloud Messaging est retenu)

### Dépendances à approuver par l'équipe (non ajoutées)
- **Flutter (`mobile/pubspec.yaml`) :** `firebase_core`, `firebase_messaging`
- **Backend (`backend/pom.xml`) :** `com.google.firebase:firebase-admin` (ou client HTTP v1)

### Variables d'environnement / fichiers à fournir localement (NE PAS committer)
- **Backend :**
  - `FCM_CREDENTIALS_PATH=/chemin/local/service-account.json`
  - `FCM_PROJECT_ID=<YOUR_FIREBASE_PROJECT_ID>`
- **Flutter Android :** `mobile/android/app/google-services.json` (à placer dans `.gitignore`)
- **Flutter iOS :** `mobile/ios/Runner/GoogleService-Info.plist` (à placer dans `.gitignore`)

### Branchement backend
Créer un bean implémentant `com.isport.backend.service.PushNotificationService` (qui remplacera `NoOpPushNotificationService`) pour envoyer le payload vers les tokens actifs retournés par `DeviceTokenService.getActiveTokensForUser(recipientId)`.

---

## 3. Ce qui reste à confirmer avant activation complète
- **Amine (`US-19`/`US-20`/`US-21`) :** URLs exactes et format JSON du chat (`GET/POST /api/events/{eventId}/messages`).
- **Ahmed Yassine (`US-34` push) :** choix définitif du fournisseur push (FCM / OneSignal / autre) et création du projet Firebase partagé.
