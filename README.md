# iSport — Sports Community Platform

**Discover. Connect. Play.**

iSport is a full-stack sports community platform that brings sports enthusiasts together. It allows users to discover sporting events, organize matches, connect with other players, and participate in local sports activities through a unified web and mobile experience.

The project combines a modern web application, a Flutter mobile application, and a RESTful backend powered by Spring Boot.

---

## Table of Contents

1. [Project Overview](#project-overview)
2. [Main Features](#main-features)
3. [Technology Stack](#technology-stack)
4. [System Architecture](#system-architecture)
5. [Project Structure](#project-structure)
6. [Getting Started](#getting-started)
7. [Running the Applications](#running-the-applications)
8. [API Documentation](#api-documentation)
9. [Testing](#testing)
10. [Project Objectives](#project-objectives)
11. [Conclusion](#conclusion)

---

## Project Overview

Finding players, organizing matches, and coordinating sporting activities can be difficult without a dedicated platform.

iSport addresses this problem by providing a centralized environment where users can:

- Create and manage sporting events.
- Discover available matches.
- Join and leave events.
- Find other players based on sporting interests.
- Communicate with other participants.
- Receive notifications about important activities.
- Get assistance through an integrated FAQ chatbot.

The platform is designed around accessibility, usability, and communication, offering a consistent experience across web and mobile.

---

## Main Features

### 1. Authentication and User Management

- User registration and login.
- Secure authentication using JWT.
- User profile management.
- Password management.
- Participation history.
- Role-based authorization (`USER` and `ADMIN`).
- Account activation and deactivation.
- Restricted access to administrative operations.

### 2. Sports Event Management

- Create sporting events.
- Browse and search available matches.
- View event details.
- Update and cancel events.
- Manage event participation.
- Track available places and participant capacity.
- Discover matches with missing players.

### 3. Search and Discovery

- Search for sporting events.
- Filter and discover available activities.
- Explore matches based on their characteristics.

### 4. Real-Time Communication

- Private messaging between users.
- Event-related communication.
- WebSocket communication using STOMP.

### 5. Notification System

Users receive notifications for important platform activities, including:

- New messages.
- Event participation.
- Event updates.
- Event cancellations.

### 6. AI-Assisted FAQ Chatbot

iSport includes an integrated FAQ assistant accessible through the web and mobile applications.

Its purpose is to help users understand the platform and find answers to common questions.

Features include:

- Conversational interface.
- Multilingual question handling.
- Conversation history.
- Suggested questions.
- Centralized FAQ knowledge base.
- Dedicated backend API.

### 7. Responsive User Experience

The platform provides:

- A modern web interface.
- A dedicated Flutter mobile application.
- Consistent branding and visual identity.
- User-friendly navigation.
- Responsive layouts and reusable UI components.

### 8. Admin Dashboard and Platform Management

iSport includes a dedicated administration interface for managing platform activity and user accounts.

Features include:

- Admin dashboard with platform statistics.
- Overview of registered users, administrators, and sporting events.
- User listing and management.
- Search and filtering by user role.
- Promotion and demotion of user roles.
- Account activation and deactivation.
- Role-based access control to protect administrative operations.
- Protection against administrators modifying their own administrative privileges or deactivating their own accounts.

Administrative operations are restricted to authenticated users with the `ADMIN` role.

---

## Technology Stack

| Component | Technologies |
|---|---|
| Web Frontend | React, JavaScript, Vite |
| Mobile Application | Flutter, Dart |
| Backend | Java 21, Spring Boot |
| Database | PostgreSQL |
| Authentication | JWT, Spring Security |
| Authorization | Role-Based Access Control (RBAC) |
| Real-Time Communication | WebSocket, STOMP |
| API Documentation | SpringDoc / OpenAPI |
| Build Tools | Maven, npm, Flutter |
| Version Control | Git, GitHub |

---

## System Architecture

iSport follows a client-server architecture.

```text
                 iSport Platform
                       |
             +---------+---------+
             |                   |
         Web Client         Mobile Client
           React               Flutter
             |                   |
             +---------+---------+
                       |
                   REST API
                       |
                 Spring Boot
                       |
          +------------+------------+
          |            |            |
       Security     Services     WebSocket
          |            |            |
          +------------+------------+
                       |
                   PostgreSQL
```

The frontend applications communicate with the backend through REST APIs, while WebSocket technology supports real-time messaging.

The backend centralizes business logic, authentication, authorization, data management, and communication between application components.

---

## Project Structure

```text
iSport-Platform/
│
├── backend/
│   ├── src/
│   │   ├── main/
│   │   │   ├── java/
│   │   │   │   └── com/isport/backend/
│   │   │   │       ├── config/
│   │   │   │       ├── controller/
│   │   │   │       ├── dto/
│   │   │   │       ├── entity/
│   │   │   │       ├── repository/
│   │   │   │       ├── security/
│   │   │   │       └── service/
│   │   │   └── resources/
│   │   └── test/
│   └── pom.xml
│
├── frontend/
│   ├── src/
│   │   ├── assets/
│   │   ├── components/
│   │   ├── pages/
│   │   │   ├── AdminDashboard.jsx
│   │   │   └── AdminUsers.jsx
│   │   └── services/
│   │       └── adminService.js
│   └── package.json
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

Make sure the following tools are installed:

- Java 21 or later.
- Maven (or use the included Maven Wrapper).
- Node.js and npm.
- Flutter SDK.
- Dart SDK.
- PostgreSQL 17 or compatible version.
- Git.

### 1. Clone the Repository

```bash
git clone https://github.com/Touaiti-Ahmed-Yassine/iSport-Platform.git

cd iSport-Platform
```

### 2. Configure the Database

Create a PostgreSQL database named:

```sql
CREATE DATABASE isport_db;
```

Configure the database connection in the backend application properties.

Make sure the database credentials match your local PostgreSQL configuration.

### 3. Start the Backend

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

### 4. Start the Web Application

Open another terminal:

```bash
cd frontend

npm install

npm run dev
```

Vite will display the local development URL in the terminal.

### 5. Start the Mobile Application

Open another terminal:

```bash
cd mobile

flutter pub get

flutter run
```

For an Android emulator, the API base URL must point to:

```text
http://10.0.2.2:8080/api
```

For web or desktop development:

```text
http://localhost:8080/api
```

---

## API Documentation

The backend exposes REST endpoints for authentication, users, sports, events, participation, messaging, notifications, administration, and FAQ assistance.

### Authentication and User Management

Authentication endpoints support registration, login, profile management, and password operations.

### Event Management

Event endpoints support creating, browsing, updating, cancelling, and managing participation in sporting events.

### Notifications and Messaging

The platform provides notification and messaging functionality through REST APIs and WebSocket communication.

### Administration API

The administration API provides dedicated endpoints for platform statistics and user account management.

| Method | Endpoint | Description |
|---|---|---|
| GET | `/api/admin/dashboard` | Retrieve platform statistics |
| GET | `/api/admin/users` | Retrieve users |
| PUT | `/api/admin/users/{id}/role` | Update a user's role |
| PATCH | `/api/admin/users/{id}/status` | Activate or deactivate an account |

**Security:** All administrative endpoints require authentication and the `ADMIN` role. Unauthorized users cannot access administrative operations.

### FAQ Chatbot

The FAQ chatbot endpoint is:

```http
POST /api/faq/chat
```

Example request:

```json
{
  "question": "How can I join a match?",
  "history": []
}
```

The backend returns a structured response containing the assistant's answer and suggested questions.

### OpenAPI Documentation

For the complete API specification, consult the OpenAPI documentation exposed by the running backend:

[http://localhost:8080/swagger-ui/index.html](http://localhost:8080/swagger-ui/index.html)

---

## Testing

### Backend

```bash
cd backend

./mvnw test
```

### Frontend

```bash
cd frontend

npm run build
```

### Mobile

```bash
cd mobile

flutter analyze
```

These commands validate backend tests, frontend production compilation, and Flutter code analysis.

---

## Project Objectives

The development of iSport aimed to:

- Build a complete full-stack application.
- Integrate web and mobile technologies.
- Design and implement RESTful APIs.
- Apply secure authentication and authorization.
- Manage relational data using PostgreSQL.
- Implement real-time communication.
- Develop an intuitive user experience.
- Integrate an FAQ assistant into multiple clients.
- Provide administrative tools for platform management.
- Practice collaborative software development using Git and GitHub.

---

## Conclusion

iSport brings sports enthusiasts closer by simplifying the way they discover matches, organize activities, and communicate with other players.

By combining a web platform, a mobile application, and a centralized backend, the project demonstrates the development of a complete cross-platform software solution, including secure user management, real-time communication, AI-assisted support, and platform administration.

**iSport — More than a match. A community.**

Developed as a collaborative software engineering project.
