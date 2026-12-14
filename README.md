# SonelgazRéclamation

## Description

SonelgazRéclamation est une application cloud moderne conçue pour moderniser la gestion des réclamations clients et des demandes de raccordement chez Sonelgaz. Cette solution remplace le système papier traditionnel par une plateforme numérique intégrée composée d'une application mobile pour les clients.

## Objectifs Principaux

- Centralisation complète des données de réclamations
- Suivi transparent en temps réel pour les clients
- Génération automatique de rapports PDF
- Amélioration de la satisfaction client
- Traçabilité exhaustive de chaque dossier

## Fonctionnalités Principales

### Application Mobile Client

- **Authentification sécurisée** : Création de compte, connexion, vérification OTP, Google Sign-In
- **Gestion des réclamations** : Création, édition, consultation, suivi en temps réel
- **Demandes de raccordement** : Soumission et suivi des demandes électrique/gaz
- **Notifications** : Alertes push instantanées via Firebase Cloud Messaging
- **Profil utilisateur** : Gestion des données personnelles, changement de mot de passe
- **Annonces** : Consultation des communications officielles
- **Historique** : Accès complet à l'historique des réclamations et demandes
- **Support multilingue** : Français, Anglais, Arabe

## Installation

```bash
# Cloner le projet
git clone <repository-url>
cd SonelgazReclamation

# Installer les dépendances
flutter pub get

# Configurer Firebase
flutterfire configure

# Lancer l'application
flutter run
```

## Build

```bash
# Android
flutter build apk --release



## Technologie

- **Frontend** : Flutter (Dart)
- **Backend** : Firebase (Firestore, Auth, Cloud Messaging)
- **Authentification** : Firebase Auth + JWT + bcrypt
- **Notifications** : Firebase Cloud Messaging (FCM)

## Licence

© 2026 Sonelgaz. Tous droits réservés.

## Développé par

DOUAKHA Lina

## Encadré par

M. BELDJOUDI Mohammed Reda