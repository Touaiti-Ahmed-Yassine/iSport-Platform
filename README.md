# iSport — Sports Event Management Platform

**Discover sports events. Connect with players. Play together.**

iSport is a full-stack sports event management platform designed to bring sports enthusiasts together. It allows users to discover sporting events, organize activities, join events with other participants, communicate through real-time chat, and manage their personal profiles.

The project provides a web application and a Flutter mobile application, supported by a centralized Spring Boot REST API and PostgreSQL database.

---

## Table of Contents

- [Overview](#overview)
- [Features](#features)
- [Technology Stack](#technology-stack)
- [System Architecture](#system-architecture)
- [Project Structure](#project-structure)
- [Getting Started](#getting-started)
- [Running the Applications](#running-the-applications)
- [Testing](#testing)
- [API Documentation](#api-documentation)
- [Team](#team)

---

## Overview

Finding people to play sports with, organizing activities, and managing participants can be challenging.

iSport provides a centralized solution where users can:

- Explore available sporting events.
- Create and manage their own events.
- Join or leave events.
- Follow event updates and cancellations.
- Communicate with other participants.
- Track their sporting activity and participation statistics.

The platform is built around a shared backend, ensuring that web and mobile users interact with the same application data and services.

## Features

### Authentication and User Management
- User registration and login.
- JWT-based authentication.
- Profile information management.
- Password management.
- Protected endpoints and authenticated user sessions.

### Sports Event Management
- Create sporting events.
- Browse and search available events.
- View event details.
- Update or cancel events.
- Manage event participation.
- Track event status and participant availability.

### Event Participation
- Join available events.
- Leave events.
- Track participation status.
- Receive notifications about relevant event activity.

### Notifications
- Notifications for new messages.
- Notifications when events are updated.
- Notifications when events are cancelled.
- Notifications related to event participation.
- Read/unread notification management.

### Real-Time Chat
- Communication between event participants.
- WebSocket communication using STOMP.
- Message history and conversation updates.

### Personal Profile and Statistics
- View and update profile information.
- View personal sporting statistics:
  - Events created.
  - Events joined.
  - Upcoming participations.
  - Completed participations.
- View personal event history.

### Mobile Application
- Flutter-based mobile application.
- Authentication and profile management.
- Event discovery and participation.
- Event creation and details.
- Shared backend services with the web application.

---

## Technology Stack

| Layer | Technologies |
|---|---|
| Frontend | React, JavaScript, Vite |
| Backend | Java 21, Spring Boot |
| Security | Spring Security, JWT |
| Database | PostgreSQL |
| ORM | Spring Data JPA, Hibernate |
| Real-Time Communication | WebSocket, STOMP |
| API Documentation | SpringDoc / OpenAPI |
| Mobile | Flutter, Dart |
| Build Tools | Maven, npm |

---

## System Architecture

iSport follows a client-server architecture.

```text
              ┌──────────────────────┐
              │      iSport Users    │
              └──────────┬───────────┘
                         │
              ┌──────────┴───────────┐
              │                      │
       ┌──────▼──────┐        ┌──────▼──────┐
       │ Web Client  │        │ Mobile App  │
       │ React/Vite  │        │   Flutter   │
       └──────┬──────┘        └──────┬──────┘
              │                     │
              └──────────┬──────────┘
                         │
                  REST API / STOMP
                         │
                ┌────────▼────────┐
                │  Spring Boot    │
                │    Backend      │
                └────────┬────────┘
                         │
                ┌────────▼────────┐
                │   PostgreSQL    │
                │    Database     │
                └─────────────────┘
```

Both clients communicate with the same Spring Boot backend. REST endpoints handle standard application operations, while WebSocket/STOMP supports real-time messaging.

---

## Project Structure

```text
iSport-Platform/
│
├── backend/
│   ├── src/
│   │   ├── main/
│   │   │   ├── java/
│   │   │   └── resources/
│   │   └── test/
│   └── pom.xml
│
├── frontend/
│   ├── public/
│   ├── src/
│   ├── package.json
│   └── vite.config.js
│
├── mobile/
│   ├── lib/
│   │   ├── models/
│   │   ├── screens/
│   │   ├── services/
│   │   └── ...
│   └── pubspec.yaml
│
└── README.md
```

---

## Getting Started

### Prerequisites

Install the following tools before running the project:

- Java Development Kit 21.
- Maven (or use the included Maven Wrapper).
- Node.js and npm.
- Flutter SDK and Dart.
- PostgreSQL 17 or a compatible PostgreSQL version.
- Android Studio or another supported Flutter development environment, if running the mobile application on Android.

### 1. Clone the Repository

```bash
git clone <REPOSITORY_URL>
cd iSport-Platform
```

### 2. Configure the Database

Create a PostgreSQL database for the application.

```sql
CREATE DATABASE isport_db;
```

Configure the backend database connection and authentication settings in the appropriate application configuration or environment variables.

Do not commit database passwords, JWT secrets, or other credentials to Git.

### 3. Run the Backend

```bash
cd backend
./mvnw spring-boot:run
```

On Windows:

```bash
mvnw.cmd spring-boot:run
```

The backend runs on:

```text
http://localhost:8080
```

### 4. Run the Web Application

Open another terminal:

```bash
cd frontend
npm install
npm run dev
```

The Vite development server displays the local URL in the terminal, normally:

```text
http://localhost:5173
```

Configure the frontend API URL using the project's environment configuration when necessary:

```env
VITE_API_URL=http://localhost:8080
```

### 5. Run the Mobile Application

Open another terminal:

```bash
cd mobile
flutter pub get
flutter run
```

For an Android emulator, configure the API base URL to reach the host machine through:

```text
http://10.0.2.2:8080
```

For a physical device, use the host machine's reachable local network address instead of `localhost`.

---

## Testing

### Backend Tests

From the backend directory:

```bash
./mvnw test
```

On Windows:

```bash
mvnw.cmd test
```

### Frontend Build

From the frontend directory:

```bash
npm run build
```

### Mobile Analysis and Tests

From the mobile directory:

```bash
flutter analyze
flutter test
```

To generate a debug Android APK:

```bash
flutter build apk --debug
```

---

## API Documentation

The backend exposes REST endpoints under:

```text
/api
```

API documentation is provided through SpringDoc/OpenAPI when enabled in the backend configuration.

Once the backend is running, the Swagger UI is typically available at:

```text
http://localhost:8080/swagger-ui/index.html
```

---

## Security

The application uses JWT-based authentication to protect user-specific resources.

Sensitive configuration values should be provided through environment variables or local configuration files that are excluded from version control.

---

## Team

iSport is developed as a collaborative software engineering project.

The project brings together backend development, frontend development, mobile application development, database management, and software testing.

---

## Project Goal

Our goal is to make organizing and joining sporting activities easier by connecting people through a unified digital platform.

**iSport — Find your game. Find your team.**
