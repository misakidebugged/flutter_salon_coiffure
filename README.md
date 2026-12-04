# 💇‍♀️ Salon de Coiffure — Application de Gestion

> Application mobile Flutter + API REST PHP/MySQL pour la gestion complète d'un salon de coiffure.
> **Projet académique — Groupe 41**

---

## 📖 Présentation

Cette application permet au personnel d'un salon de coiffure de gérer :

- ✂️ **Le catalogue** des services et des tarifs
- 📅 **Les rendez-vous** (création, modification, suivi du statut)
- 👥 **Les coiffeurs** (avec filtre « actifs seulement »)
- 💳 **Les clients** et leur programme de **fidélité** (Bronze / Silver / Gold)
- 📊 **Un tableau de bord** avec statistiques et export **PDF**

Trois rôles utilisateurs sont gérés : **administrateur**, **coiffeur**, **client**.

---

## 🏗️ Architecture

```
┌─────────────────────┐         HTTP/JSON         ┌─────────────────────┐
│                     │  ◄──────────────────────►  │                     │
│   Flutter (mobile)  │    Authorization: Bearer   │   API REST (PHP)    │
│                     │                            │                     │
└─────────────────────┘                            └──────────┬──────────┘
                                                              │
                                                              ▼
                                                   ┌─────────────────────┐
                                                   │   MySQL (XAMPP)     │
                                                   └─────────────────────┘
```

- **Frontend** : Flutter (Dart), architecture en couches (`pages` / `services` / `models`)
- **Backend** : PHP 8 natif (sans framework), exposé via Apache (XAMPP)
- **Base de données** : MySQL — 7 tables, contraintes de clés étrangères
- **Authentification** : token Bearer stocké en base, valide 24 h

---

## 📂 Structure du projet

### Backend Avec le [Salon API](https://github.com/misakidebugged/flutter_salon_coiffure_api)

| Fichier | Rôle |
|---|---|
| `db.php` | Connexion PDO (préparée, anti-injection SQL) |
| `auth.php` | Login / register / me / logout |
| `services.php` | CRUD des services |
| `coiffeurs.php` | CRUD des coiffeurs |
| `clients.php` | CRUD des clients + recherche |
| `rendezvous.php` | CRUD des rendez-vous + filtres |
| `stats.php` | Statistiques du tableau de bord |
| `hash.php` | Utilitaire de génération de hash (développement) |

### Frontend (`lib/`)

```
lib/
├── main.dart                 → point d'entrée, AuthGate, HomeShell
├── config.dart               → URL de l'API (ignoré par git)
├── services/
│   ├── api_service.dart      → toutes les requêtes HTTP
│   └── pdf_service.dart      → génération du rapport PDF
├── models/                   → classes typées (User, Service, …)
└── pages/
    ├── login_page.dart
    ├── dashboard_page.dart
    ├── rendezvous_page.dart
    ├── services_page.dart
    ├── coiffeurs_page.dart
    └── clients_page.dart
```

---

## 🗄️ Base de données

**Nom** : `salon_db` — **7 tables**

| Table | Rôle | Relations |
|---|---|---|
| `users` | Comptes utilisateurs (3 rôles) | — |
| `tokens` | Sessions actives | → `users` (CASCADE) |
| `services` | Catalogue des prestations | — |
| `coiffeurs` | Personnel du salon | — |
| `clients` | Fiche client + fidélité | — |
| `rendezvous` | Rendez-vous | → `users`, `coiffeurs`, `services` |

### Choix de conception

- **Clés étrangères explicites** sur `rendezvous` → garantit l'intégrité référentielle.
- **`ON DELETE CASCADE` uniquement sur `tokens`** : les sessions sont jetables, mais un rendez-vous est un **enregistrement métier** qu'il ne faut pas effacer silencieusement.
- **`ENUM` pour les rôles et les statuts** : validation au niveau du schéma, pas seulement du code.
- **`DECIMAL(10,2)` pour les montants** : évite les erreurs d'arrondi du type `FLOAT`.

---

## 🔌 API REST — Endpoints

En utilisant cette [API](https://github.com/misakidebugged/flutter_salon_coiffure_api),
Toutes les réponses sont en **JSON**. Les routes protégées attendent l'en-tête `Authorization: Bearer <token>`.

### Authentification (`auth.php`)

| Méthode | Route | Description |
|---|---|---|
| `POST` | `auth.php?action=login` | Connexion → renvoie un token |
| `POST` | `auth.php?action=register` | Inscription (rôle `client`) |
| `GET`  | `auth.php?action=me` | Infos de l'utilisateur courant |
| `POST` | `auth.php?action=logout` | Invalide le token |

### Services (`services.php`)

| Méthode | Route | Description |
|---|---|---|
| `GET`    | `services.php` | Liste des services |
| `POST`   | `services.php` | Créer un service |
| `PUT`    | `services.php?id=X` | Modifier |
| `DELETE` | `services.php?id=X` | Supprimer |

### Coiffeurs (`coiffeurs.php`) — idem, avec filtre `?actif=1`

### Clients (`clients.php`) — idem, avec recherche `?search=...`

### Rendez-vous (`rendezvous.php`)

| Méthode | Route | Description |
|---|---|---|
| `GET`    | `rendezvous.php?statut=planifie` | Filtrer par statut |
| `GET`    | `rendezvous.php?date=2025-06-15` | Filtrer par date |
| `GET`    | `rendezvous.php?coiffeur_id=2` | Filtrer par coiffeur |
| `POST` / `PUT` / `DELETE` | — | CRUD classique |

### Statistiques (`stats.php`)

| Méthode | Route | Description |
|---|---|---|
| `GET` | `stats.php` | Totaux, CA du mois, top services, RDV du jour |

---

## 🔐 Sécurité

Les mesures suivantes ont été appliquées de manière systématique :

- ✅ **Mots de passe hashés** avec `password_hash()` / `password_verify()` (algorithme bcrypt, jamais en clair).
- ✅ **Requêtes préparées PDO** partout — aucune concaténation SQL dans les paramètres utilisateur (protection contre les injections).
- ✅ **Tokens aléatoires** (`random_bytes(32)`) avec **date d'expiration** en base.
- ✅ **Séparation des rôles** : chaque route vérifie le rôle attendu (à renforcer en production).
- ✅ **Validation systématique** des entrées (`empty()`, `intval`, `floatval`).
- ✅ **Messages d'erreur génériques** côté client : « identifiants invalides » plutôt que « cet email existe ».

---

## 🚀 Installation

### Prérequis

- **XAMPP** (Apache + MySQL)
- **Flutter SDK** ≥ 3.0
- Un téléphone Android **et** un PC sur le **même réseau Wi-Fi** (ou partage de connexion)

### 1. Démarrer XAMPP

Lancer **Apache** et **MySQL** depuis le panneau XAMPP.

### 2. Base de données

1. Ouvrir `http://localhost/phpmyadmin`
2. Créer la base `salon_db` (utf8mb4)
3. Exécuter le script `sql/salon.sql` (structure + données de démonstration)
4. Générer les hashs de mot de passe via `http://localhost/salon_api/hash.php?p=admin123`, puis les insérer dans la table `users`.

### 3. Backend

Copier le dossier `salon_api/` dans `C:\xampp\htdocs\`.

Tester : `http://localhost/salon_api/services.php` → doit renvoyer du JSON.

### 4. Frontend

```bash
# 1. Copier la config et renseigner l'IP du PC sur le réseau local
cp lib/config.example.dart lib/config.dart
# Éditer lib/config.dart avec l'IP du PC (ex: 192.168.43.5)

# 2. Installer les dépendances
flutter pub get

# 3. Lancer sur le téléphone branché
flutter run
```

> ⚠️ **Important** : `localhost` ne fonctionne **pas** depuis un téléphone. Il faut utiliser l'IP locale du PC.
> Tester d'abord dans le navigateur du téléphone : `http://<IP-DU-PC>/salon_api/services.php` — si ça renvoie du JSON, Flutter fonctionnera.

---

## 👥 Comptes de démonstration

| Rôle | Email | Mot de passe |
|---|---|---|
| Administrateur | `admin@salon.com` | `admin123` |
| Coiffeur | `amine@salon.com` | `coiffeur123` |
| Client | `jean@mail.com` | `client123` |

---

## 🧪 Fonctionnalités en détail

### Tableau de bord
- 4 KPI : nombre de services, de coiffeurs actifs, de clients, de rendez-vous du jour
- Chiffre d'affaires du mois (calculé sur les rendez-vous **terminés**)
- Liste des rendez-vous du jour
- Top 5 des services les plus demandés
- **Export PDF** du rapport complet (via le partage système Android)

### Rendez-vous
- Création avec sélection guidée (client / coiffeur / service via menus déroulants)
- Choix date + heure via les sélecteurs natifs
- Filtrage par statut (planifié / terminé / annulé)
- Changement rapide de statut depuis la liste


### Services & Coiffeurs
- CRUD complet
- Recherche côté client (services) ou côté serveur (clients)
- Filtre « actifs seulement » sur les coiffeurs

### Clients
- Fiche avec points de fidélité et total dépensé
- Badge de niveau : **Bronze** (< 50 pts), **Silver** (50–99 pts), **Gold** (≥ 100 pts)
- Recherche par nom ou téléphone (endpoint dédié)

---

## 🛠️ Choix techniques notables

| Sujet | Décision | Justification |
|---|---|---|
| Authentification | Token opaque en base | Simple, sans dépendance externe (pas de JWT à configurer) |
| Sérialisation | `fromJson` / `toJson` manuels | Contrôle total, pas de génération de code, facile à expliquer |
| Parsing défensif | Helpers `asInt` / `asDouble` | MySQL renvoie parfois `null` ou des chaînes — robustesse garantie |
| État Flutter | `setState` natif | Aucune dépendance à un state manager, adapté à la démo |
| Config IP | `config.dart` ignoré par git | Chaque développeur utilise sa propre IP sans conflit |
| PDF | `pdf` + `printing` | Partagé via l'API système Android — zéro permission à gérer |

---

## 🎯 Ce que ce projet démontre

- Une **architecture en couches** propre : UI / services / modèles / API
- Une **API REST** cohérente, avec un contrat de données strict
- Une **base de données** normalisée avec intégrité référentielle
- Une **sécurité** de base appliquée partout (hashage, requêtes préparées, tokens)
- Une **expérience utilisateur** soignée : filtre, badges, export PDF

---

## 📄 Licence

Projet académique — libre d'utilisation à des fins pédagogiques.

---

*Réalisé avec ❤️ par le Groupe 41*
