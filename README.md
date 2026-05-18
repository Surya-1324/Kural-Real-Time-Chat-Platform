# Kural – Real-Time Chat Platform

Kural (Tamil: குரல், meaning *voice*) is a real-time chat application built with a Java Spring Boot backend and a Flutter frontend. This document covers the backend architecture, how the WebSocket layer works, the database schema, and how to get it running locally.

---

## Tech Stack

| Layer | Technology |
|---|---|
| Backend Framework | Spring Boot 3 |
| Language | Java 17 |
| Real-time Protocol | WebSocket + STOMP |
| REST API | Spring MVC |
| Database | MySQL |
| ORM | Spring Data JPA / Hibernate |
| Security | Spring Security + JWT |
| Build Tool | Maven |
| Frontend (separate) | Flutter (Dart) |

---

## Repository Structure

```
Kural-Real-Time-Chat-Platform/
├── backend/                   # Spring Boot application
│   └── src/main/java/com/kural/
│       ├── config/            # WebSocket + Security config
│       ├── controller/        # REST controllers + WebSocket message handlers
│       ├── dto/               # Request and response objects
│       ├── entity/            # JPA entities
│       ├── repository/        # Spring Data JPA repositories
│       ├── security/          # JWT filter, UserPrincipal
│       └── service/           # Business logic
├── db/                        # SQL schema and seed scripts
├── frontend/                  # Flutter mobile app
└── Kural_Technical_Document.docx
```

---

## How the Backend Works

### WebSocket + STOMP

The real-time side is built on WebSocket with the STOMP messaging protocol layered on top. Spring Boot's `@EnableWebSocketMessageBroker` sets up an in-memory message broker. Clients connect once and then subscribe to topics — no polling, no long-polling, just a persistent connection.

```
Client connects → ws://localhost:8080/ws
Client subscribes → /topic/room/{roomId}
Client sends message → /app/chat.send
Server broadcasts → /topic/room/{roomId}
```

The `WebSocketConfig` class registers two things: an application destination prefix `/app` (messages go here first, to `@MessageMapping` handlers), and a broker destination `/topic` (messages broadcast from here to all subscribers).

### Message Flow

```
Flutter client
    │
    │  STOMP CONNECT (with JWT header)
    ▼
Spring WebSocket endpoint (/ws)
    │
    │  @MessageMapping("/chat.send")
    ▼
ChatController
    │
    │  saves to DB via MessageService
    │  broadcasts via SimpMessagingTemplate
    ▼
/topic/room/{roomId}
    │
    ▼
All subscribed clients in that room
```

### REST Endpoints

The REST API handles everything outside the real-time message flow — auth, loading history, managing rooms, etc.

**Authentication**

| Method | Endpoint | Description |
|---|---|---|
| POST | `/api/auth/register` | Register a new user |
| POST | `/api/auth/login` | Login, returns JWT access + refresh tokens |
| POST | `/api/auth/refresh` | Refresh an expired access token |

**Users**

| Method | Endpoint | Description |
|---|---|---|
| GET | `/api/users/me` | Get current user's profile |
| GET | `/api/users/{id}` | Get a user by ID |
| PATCH | `/api/users/me` | Update display name or avatar |
| GET | `/api/users/search?q=` | Search users by name |

**Chat Rooms**

| Method | Endpoint | Description |
|---|---|---|
| POST | `/api/rooms` | Create a group room |
| GET | `/api/rooms` | List rooms the current user is in |
| GET | `/api/rooms/{id}` | Get room details and members |
| POST | `/api/rooms/{id}/members` | Add a member to a group room |
| DELETE | `/api/rooms/{id}/members/{userId}` | Remove a member |

**Messages**

| Method | Endpoint | Description |
|---|---|---|
| GET | `/api/rooms/{roomId}/messages` | Paginated message history |
| DELETE | `/api/messages/{id}` | Delete a message (owner or admin only) |

### JWT Security

JWT is used to authenticate both REST requests and WebSocket connections. On REST calls, the token comes in as a standard `Authorization: Bearer <token>` header. For WebSocket, the Flutter client sends the token in the STOMP `CONNECT` frame headers, which are validated by a `ChannelInterceptor` before the connection is allowed through.

Token expiry and refresh are handled separately — the access token is short-lived (1 hour), and the refresh token lasts 7 days. The Flutter app automatically uses the refresh endpoint when it gets a 401.

### Direct Messages vs Group Rooms

Both are modeled through the same `Room` entity. A direct message is just a room with `type = DIRECT` and exactly two members. When a DM is initiated, the backend checks whether a DIRECT room already exists for that user pair before creating a new one, so you never end up with duplicates.

---

## Database Schema

The `db/` folder contains the full schema. Here's the logical structure:

**users**
```sql
id            BIGINT PK
username      VARCHAR(50) UNIQUE
email         VARCHAR(150) UNIQUE
password_hash VARCHAR(255)
display_name  VARCHAR(100)
avatar_url    VARCHAR(300)
is_online     BOOLEAN
last_seen     DATETIME
created_at    DATETIME
```

**rooms**
```sql
id            BIGINT PK
name          VARCHAR(100)       -- null for DMs
type          ENUM('DIRECT','GROUP')
created_by    BIGINT FK → users
created_at    DATETIME
```

**room_members**
```sql
room_id       BIGINT FK → rooms
user_id       BIGINT FK → users
role          ENUM('MEMBER','ADMIN')
joined_at     DATETIME
PRIMARY KEY (room_id, user_id)
```

**messages**
```sql
id            BIGINT PK
room_id       BIGINT FK → rooms
sender_id     BIGINT FK → users
content       TEXT
type          ENUM('TEXT','IMAGE','FILE')
is_deleted    BOOLEAN
sent_at       DATETIME
```

**message_reads** *(read receipts)*
```sql
message_id    BIGINT FK → messages
user_id       BIGINT FK → users
read_at       DATETIME
PRIMARY KEY (message_id, user_id)
```

---

## Running Locally

### Prerequisites

- Java 17+
- MySQL 8+
- Maven 3.8+

### 1. Clone and enter the backend

```bash
git clone https://github.com/Surya-1324/Kural-Real-Time-Chat-Platform.git
cd Kural-Real-Time-Chat-Platform/backend
```

### 2. Set up the database

```bash
mysql -u root -p
```
```sql
CREATE DATABASE kural_db;
```

Run the schema:
```bash
mysql -u root -p kural_db < ../db/schema.sql
```

### 3. Configure application.properties

```properties
spring.datasource.url=jdbc:mysql://localhost:3306/kural_db?useSSL=false&serverTimezone=UTC
spring.datasource.username=root
spring.datasource.password=yourpassword

spring.jpa.hibernate.ddl-auto=validate
spring.jpa.show-sql=false

jwt.secret=your-secret-key-here-make-it-long
jwt.expiration=3600000
jwt.refresh-expiration=604800000

server.port=8080
```

### 4. Run

```bash
mvn spring-boot:run
```

Backend starts at `http://localhost:8080`. WebSocket endpoint is at `ws://localhost:8080/ws`.

---

## Testing the WebSocket

You can test the WebSocket without the Flutter client using a browser console or Postman's WebSocket feature.

**Connect and subscribe:**
```javascript
const socket = new SockJS('http://localhost:8080/ws');
const client = Stomp.over(socket);

client.connect(
  { Authorization: 'Bearer <your_jwt_token>' },
  () => {
    client.subscribe('/topic/room/1', (msg) => {
      console.log(JSON.parse(msg.body));
    });
  }
);
```

**Send a message:**
```javascript
client.send('/app/chat.send', {}, JSON.stringify({
  roomId: 1,
  content: 'வணக்கம்!',
  type: 'TEXT'
}));
```

---

## Message Payload Reference

**Outgoing (client → server)**
```json
{
  "roomId": 12,
  "content": "Hey, what time is the meeting?",
  "type": "TEXT"
}
```

**Incoming (server → all room subscribers)**
```json
{
  "id": 4521,
  "roomId": 12,
  "senderId": 3,
  "senderName": "Surya",
  "content": "Hey, what time is the meeting?",
  "type": "TEXT",
  "sentAt": "2025-05-17T10:30:00"
}
```

---

## Online Presence

When a user connects via WebSocket, the server updates `users.is_online = true` and clears `last_seen`. On disconnect (or when the STOMP session closes), it flips back to `false` and sets `last_seen` to the current time. Presence updates are broadcast to the user's active rooms so connected clients can update their UI in real time.

---

## Error Handling

REST errors follow a consistent format:

```json
{
  "success": false,
  "message": "Room not found with id: 99",
  "timestamp": "2025-05-17T10:30:00"
}
```

WebSocket errors are sent back to the sender on `/user/queue/errors`:

```json
{
  "code": "NOT_MEMBER",
  "message": "You are not a member of this room"
}
```

---

## License

MIT
