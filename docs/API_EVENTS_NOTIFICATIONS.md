# iSport Platform — Documentation API (Événements & Notifications)

> **Tâche technique : T-05** (collaboration avec **Amine** — responsable principal)  
> **Périmètre documenté : Werfeli Aymen** — `US-09`, `US-10`, `US-22`, `US-24` (+ contrat `US-34` push device tokens)  
> **Base URL locale :** `http://localhost:8080`  
> **Authentification :** JWT Bearer token (`Authorization: Bearer <JWT>`) obtenu via `POST /api/auth/login`.

---

## 1. Conventions & sécurité

- Toutes les routes `/api/events/**` et `/api/notifications/**` nécessitent un JWT valide (`SecurityConfig.anyRequest().authenticated()`).
- En l'absence de token ou si le token est invalide/expiré :
  - **HTTP `401 Unauthorized`**
  ```json
  {
    "error": "Unauthorized",
    "message": "Valid authentication token required"
  }
  ```
- Format d'erreur standard des contrôleurs d'événements et de notifications :
  ```json
  {
    "message": "Description claire de l'erreur"
  }
  ```

---

## 2. Notifications (`NotificationController` — `/api/notifications`)

> **ASSUMPTION — à confirmer avec le responsable US-23 et Amine :**  
> Les URLs ci-dessous, le format JSON et la règle de destinataires (créateur + participants inscrits, hors expéditeur) constituent la proposition la plus cohérente avec le dépôt existant.  
> Aucun WebSocket/SSE n'étant configuré dans le dépôt, la livraison web repose sur REST + rafraîchissement périodique.

### 2.1 Lister les notifications de l'utilisateur connecté (`US-22`)

- **URL :** `GET /api/notifications`
- **Auth :** Bearer JWT requis
- **Requête :** aucun corps
- **Réponse `200 OK` :** tableau trié par `createdAt` décroissant
  ```json
  [
    {
      "id": 12,
      "type": "NEW_MESSAGE",
      "eventId": 5,
      "eventTitle": "Match du Samedi",
      "senderId": 3,
      "senderLogin": "amine",
      "messagePreview": "On se retrouve à 17h45 devant l'entrée principale !",
      "read": false,
      "createdAt": "2026-12-19T14:15:30"
    }
  ]
  ```
- **Erreurs :**
  - `401 Unauthorized` — JWT absent ou invalide

### 2.2 Récupérer le compteur de notifications non lues (`US-24`)

- **URL :** `GET /api/notifications/unread-count`
- **Auth :** Bearer JWT requis
- **Requête :** aucun corps
- **Réponse `200 OK` :**
  ```json
  {
    "unreadCount": 3
  }
  ```
- **Erreurs :**
  - `401 Unauthorized` — JWT absent ou invalide

### 2.3 Marquer une notification comme lue (`US-24`)

- **URL :** `PATCH /api/notifications/{id}/read`
- **Auth :** Bearer JWT requis (**destinataire uniquement**, vérifié côté backend)
- **Paramètre de chemin :** `id` (Long) — identifiant de la notification
- **Réponse `200 OK` :**
  ```json
  {
    "id": 12,
    "type": "NEW_MESSAGE",
    "eventId": 5,
    "eventTitle": "Match du Samedi",
    "senderId": 3,
    "senderLogin": "amine",
    "messagePreview": "On se retrouve à 17h45 devant l'entrée principale !",
    "read": true,
    "createdAt": "2026-12-19T14:15:30"
  }
  ```
- **Erreurs :**
  - `401 Unauthorized` — JWT absent ou invalide
  - `403 Forbidden` — la notification appartient à un autre utilisateur
  - `404 Not Found` — notification introuvable

### 2.4 Marquer toutes les notifications comme lues (`US-24`)

- **URL :** `PATCH /api/notifications/read-all`
- **Auth :** Bearer JWT requis
- **Requête :** aucun corps
- **Réponse `200 OK` :**
  ```json
  {
    "updatedCount": 3
  }
  ```
- **Erreurs :**
  - `401 Unauthorized` — JWT absent ou invalide

### 2.5 Déclenchement interne lors d'un nouveau message (`US-22`)

Le module messagerie (`US-19`/`US-20`, responsable **Amine**) doit publier l'événement Spring suivant après enregistrement d'un message :

```java
applicationEventPublisher.publishEvent(
    new NewMessageNotificationEvent(eventId, sender, content)
);
```

Ou appeler directement :

```java
notificationService.notifyNewMessage(eventId, sender, content);
```

**Comportement :**
- Destinataires = `creator` + tous les `participants` de l'événement (dédupliqués).
- L'expéditeur (`sender`) ne reçoit **jamais** de notification pour son propre message.
- `messagePreview` est nettoyé et tronqué à 120 caractères (`...` si plus long).
- Validation : `400 Bad Request` si `eventId`, `sender` ou `content` est vide/null ; `404 Not Found` si l'événement n'existe pas.

---

## 3. Événements (`EventController` — `/api/events`)

### 3.1 Consulter les détails d'un événement (`US-07`)

- **URL :** `GET /api/events/{id}`
- **Auth :** Bearer JWT requis
- **Réponse `200 OK` :** objet `Event` (incluant `id`, `titre`, `description`, `sport`, `date`, `heure`, `dureeMinutes`, `lieu`, `latitude`, `longitude`, `maxParticipants`, `status`, `creator`, `participantsCount`, `participantLogins`).
- **Erreurs :** `401`, `404`

### 3.2 Modifier un événement (`US-09`)

- **URL :** `PUT /api/events/{id}`
- **Auth :** Bearer JWT requis (**créateur uniquement**)
- **Corps JSON (`EventUpdateRequest`) :** champs optionnels/modifiables (`titre`, `description`, `sportId`, `date`, `heure`, `dureeMinutes`, `lieu`, `latitude`, `longitude`, `maxParticipants`).
- **Réponse `200 OK` :** objet `Event` mis à jour.
- **Erreurs :** `400`, `401`, `403`, `404`

### 3.3 Annuler un événement — soft cancel (`US-10`)

- **URL :** `PATCH /api/events/{id}/cancel`
- **Auth :** Bearer JWT requis (**créateur uniquement**)
- **Réponse `200 OK` :** objet `Event` avec `"status": "ANNULE"`.
- **Erreurs :** `401`, `403`, `404`

### 3.4 Supprimer un événement (`US-10`)

- **URL :** `DELETE /api/events/{id}`
- **Auth :** Bearer JWT requis (**créateur uniquement**)
- **Réponse `204 No Content`**
- **Erreurs :** `401`, `403`, `404`

### 3.5 Participation (`US-11` / `US-12` / `US-13`)

- `POST /api/events/{id}/join` — Rejoindre un événement (`200 OK` / `401` / `404` / `409`).
- `POST /api/events/{id}/leave` — Quitter un événement (`200 OK` / `401` / `404` / `409`).

---

## 4. Push mobile — Enregistrement des tokens (`US-34`)

> **ASSUMPTION — à confirmer avec Ahmed Yassine (push) et Amine (chat) :**  
> Contrat REST proposé pour l'enregistrement des tokens d'appareils mobiles (FCM par défaut, sans dépendance Firebase ajoutée tant que les identifiants réels ne sont pas décidés).

### 4.1 Enregistrer un token d'appareil

- **URL :** `POST /api/notifications/device-tokens`
- **Auth :** Bearer JWT requis
- **Corps JSON :**
  ```json
  {
    "token": "<FCM_DEVICE_TOKEN_PLACEHOLDER>",
    "platform": "ANDROID"
  }
  ```
  (`platform` : `ANDROID`, `IOS` ou `WEB`)
- **Réponse `200 OK` :**
  ```json
  {
    "id": 1,
    "token": "<FCM_DEVICE_TOKEN_PLACEHOLDER>",
    "platform": "ANDROID",
    "active": true
  }
  ```
- **Erreurs :** `400 Bad Request`, `401 Unauthorized`

### 4.2 Désactiver un token d'appareil (déconnexion / révocation)

- **URL :** `DELETE /api/notifications/device-tokens/{token}`
- **Auth :** Bearer JWT requis (**propriétaire uniquement**)
- **Réponse `204 No Content`**
- **Erreurs :** `401 Unauthorized`, `403 Forbidden`, `404 Not Found`

---

## 5. Contrat chat mobile attendu (`US-34` — dépendance `US-19`/`US-20`/`US-21`)

> **ASSUMPTION — à confirmer avec Amine :**  
> Le module backend de messagerie n'est pas encore présent sur `main`. Le client Flutter `mobile/lib/services/chat_service.dart` est isolé derrière une interface propre utilisant par défaut :
> - `GET /api/events/{eventId}/messages` → liste de `{ id, eventId, senderId, senderLogin, content, createdAt }`
> - `POST /api/events/{eventId}/messages` → corps `{ "content": "..." }`
