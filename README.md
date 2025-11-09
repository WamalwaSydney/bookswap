# BookSwap Application Documentation

## Table of Contents
1. [Overview](#overview)
2. [Architecture](#architecture)
3. [Data Models](#data-models)
4. [State Management](#state-management)
5. [Features](#features)
6. [Screen Documentation](#screen-documentation)
7. [Firebase Configuration](#firebase-configuration)
8. [Setup Instructions](#setup-instructions)

---

## Overview

**BookSwap** is a Flutter mobile application that enables users to exchange books with one another. The app provides a platform for listing books, browsing available titles, sending swap offers, and communicating through an integrated chat system.

### Key Technologies
- **Flutter** - Cross-platform UI framework
- **Firebase** - Backend services (Authentication, Firestore, Storage)
- **Provider** - State management
- **Cached Network Image** - Image caching and display
- **Image Picker** - Camera/gallery integration

---

## Architecture

### Design Pattern
The application follows the **Provider pattern** for state management with a clean separation of concerns:

```
lib/
├── models/          # Data models
├── providers/       # State management (business logic)
├── screens/         # UI screens organized by feature
│   ├── auth/
│   ├── books/
│   ├── chat/
│   └── home/
├── firebase_options.dart
└── main.dart
```

### State Management Flow
1. **AuthProvider** manages authentication state
2. **BookProvider**, **SwapProvider**, and **ChatProvider** depend on AuthProvider
3. Providers use `ChangeNotifierProxyProvider` to update when user state changes
4. Real-time updates via Firestore snapshots

---

## Data Models

### 1. UserModel (`lib/models/user_model.dart`)
Represents a registered user in the system.

```dart
class UserModel {
  final String uid;
  final String email;
  final String name;
  final bool emailVerified;
  final DateTime createdAt;
}
```

**Firestore Collection**: `users`

---

### 2. BookModel (`lib/models/book_model.dart`)
Represents a book listing available for swap.

```dart
enum BookCondition { newBook, likeNew, good, used }

class BookModel {
  final String id;
  final String title;
  final String author;
  final BookCondition condition;
  final String? imageUrl;
  final String ownerId;
  final String ownerName;
  final DateTime createdAt;
  final bool isAvailable;
  final String? swapOfferId;
}
```

**Firestore Collection**: `books`

**Key Fields**:
- `isAvailable`: Indicates if book can be swapped (false when in pending swap)
- `swapOfferId`: Links to active swap offer if exists

---

### 3. SwapOffer (`lib/models/swap_model.dart`)
Represents a swap request between two users.

```dart
enum SwapStatus { pending, accepted, rejected }

class SwapOffer {
  final String id;
  final String requestedBookId;
  final String offeredBookId;
  final String requesterId;
  final String requesterName;
  final String ownerId;
  final String ownerName;
  final SwapStatus status;
  final DateTime createdAt;
  final String? chatId;
}
```

**Firestore Collection**: `swaps`

**Workflow**:
1. User A requests User B's book, offering their own book
2. SwapOffer created with status `pending`
3. Both books marked as unavailable
4. User B accepts/rejects the offer
5. Books become available again on rejection

---

### 4. Chat & Message (`lib/models/message_model.dart`)

```dart
class Chat {
  final String id;
  final List<String> participants;
  final Map<String, String> participantNames;
  final String? lastMessage;
  final DateTime lastMessageTime;
  final String? swapId;
}

class Message {
  final String id;
  final String chatId;
  final String senderId;
  final String senderName;
  final String text;
  final DateTime timestamp;
}
```

**Firestore Collections**:
- `chats` (parent)
- `chats/{chatId}/messages` (subcollection)

---

## State Management

### AuthProvider (`lib/providers/auth_provider.dart`)

**Responsibilities**:
- User authentication (sign up, sign in, sign out)
- Email verification
- User session management
- Loading user data from Firestore

**Key Methods**:
```dart
Future<String?> signUp({email, password, name})
Future<String?> signIn({email, password})
Future<void> signOut()
Future<void> sendPasswordResetEmail(email)
```

**State**:
- `AuthStatus`: `uninitialized`, `authenticated`, `unauthenticated`
- `UserModel? user`: Current authenticated user

---

### BookProvider (`lib/providers/book_provider.dart`)

**Responsibilities**:
- Managing book listings
- Adding, updating, deleting books
- Uploading book cover images to Firebase Storage
- Real-time book updates via Firestore streams

**Key Methods**:
```dart
Future<String?> addBook({title, author, condition, imagePath})
Future<String?> updateBook(BookModel book)
Future<String?> deleteBook(String bookId)
BookModel? getBookById(String bookId)
```

**Queries**:
- `allBooks`: Books from other users (available for swap)
- `myBooks`: Books owned by current user

---

### SwapProvider (`lib/providers/swap_provider.dart`)

**Responsibilities**:
- Creating swap offers
- Updating swap status (accept/reject)
- Linking swaps to chats
- Managing book availability during swaps

**Key Methods**:
```dart
Future<String?> createSwapOffer({
  requestedBookId,
  offeredBookId,
  bookProvider,
  chatProvider
})
Future<String?> updateSwapStatus(String swapId, SwapStatus newStatus)
```

**Important Flow**:
1. Creates a chat between swap participants
2. Creates swap offer with `pending` status
3. Marks both books as unavailable
4. Updates book availability based on swap outcome

---

### ChatProvider (`lib/providers/chat_provider.dart`)

**Responsibilities**:
- Managing chat conversations
- Sending/receiving messages
- Creating new chat sessions
- Real-time message updates

**Key Methods**:
```dart
Future<String> createChat({participant1Id, participant1Name, ...})
Future<String?> sendMessage({chatId, text})
Stream<List<Message>> getMessages(String chatId)
String getOtherUserName(Chat chat)
```

---

## Features

### 1. Authentication
- Email/password registration with verification
- Login with verified accounts only
- Password reset functionality
- Persistent authentication state

### 2. Book Listing
- Post books with cover photo, title, author, and condition
- Edit existing book details
- Delete books
- View all personal listings

### 3. Browse & Search
- Browse available books from other users
- View detailed book information
- Filter out unavailable books

### 4. Swap System
- Request swaps by offering one of your books
- View sent and received swap offers
- Accept or reject incoming offers
- Automatic book availability management

### 5. In-App Chat
- Real-time messaging between users
- Chat linked to swap offers
- Message history and timestamps
- User-friendly chat interface

---

## Screen Documentation

### Authentication Screens

#### LoginScreen (`lib/screens/auth/login_screen.dart`)
- Email and password input fields
- Form validation
- Error handling with SnackBar notifications
- Navigation to SignUpScreen

#### SignUpScreen (`lib/screens/auth/signup_screen.dart`)
- Name, email, password registration
- Sends email verification
- Returns to login after successful registration

---

### Main Navigation (MainScreen)

Bottom navigation with 4 tabs:
1. **Home** - Browse available books
2. **My Listings** - Manage personal books and swaps
3. **Chats** - Message other users
4. **Settings** - Account preferences and logout

---

### Book Screens

#### BrowseListingsScreen (`lib/screens/home/browse_listings_screen.dart`)
- Grid view of available books
- Displays book cover, title, author, condition
- Tap to view book details

#### BookDetailScreen (`lib/screens/books/book_detail_screen.dart`)
- Full book information
- "Request Swap" button (if not owner and available)
- Availability status indicator

#### PostBookScreen (`lib/screens/books/post_book_screen.dart`)
- Form to add new book
- Image picker for book cover
- Dropdown for condition selection
- Uploads image to Firebase Storage

#### EditBookScreen (`lib/screens/books/edit_book_screen.dart`)
- Similar to PostBookScreen
- Pre-populated with existing book data
- Updates book in Firestore

#### SelectBookForSwapScreen (`lib/screens/books/select_book_for_swap_screen.dart`)
- Shows user's available books
- Select one to offer for swap
- Creates swap offer and chat

---

### My Listings Screen

#### MyListingsScreen (`lib/screens/home/my_listings_screen.dart`)

**Three Tabs**:

1. **My Books Tab**
    - Lists all books owned by user
    - Shows availability status
    - Edit and delete buttons

2. **My Offers Tab**
    - Swap offers sent by user
    - Shows status (pending/accepted/rejected)
    - Status icons for visual feedback

3. **Received Offers Tab**
    - Swap offers received from others
    - Accept/Reject buttons for pending offers
    - Status display

---

### Chat Screens

#### ChatsScreen (`lib/screens/home/chats_screen.dart`)
- List of all conversations
- Shows last message and timestamp
- Other participant's name
- Tap to open conversation

#### ChatDetailScreen (`lib/screens/chat/chat_detail_screen.dart`)
- Real-time message stream
- Message bubbles (left for others, right for self)
- Text input with send button
- Auto-scroll to latest message

---

### Settings Screen

#### SettingsScreen (`lib/screens/home/settings_screen.dart`)
- Profile information display
- Notification preferences (UI only)
- Sign out button

---

## Firebase Configuration

### Collections Structure

```
Firestore:
├── users/{userId}
│   ├── email: string
│   ├── name: string
│   ├── emailVerified: boolean
│   └── createdAt: string
│
├── books/{bookId}
│   ├── title: string
│   ├── author: string
│   ├── condition: string
│   ├── imageUrl: string?
│   ├── ownerId: string
│   ├── ownerName: string
│   ├── createdAt: string
│   ├── isAvailable: boolean
│   └── swapOfferId: string?
│
├── swaps/{swapId}
│   ├── requestedBookId: string
│   ├── offeredBookId: string
│   ├── requesterId: string
│   ├── requesterName: string
│   ├── ownerId: string
│   ├── ownerName: string
│   ├── status: string (Pending/Accepted/Rejected)
│   ├── createdAt: Timestamp
│   └── chatId: string?
│
└── chats/{chatId}
    ├── participants: [userId1, userId2]
    ├── participantNames: {userId: name}
    ├── lastMessage: string?
    ├── lastMessageTime: string
    ├── swapId: string?
    └── messages/{messageId}
        ├── chatId: string
        ├── senderId: string
        ├── senderName: string
        ├── text: string
        └── timestamp: string
```

### Storage Structure
```
Storage:
└── book_covers/
    └── {uuid}.jpg
```

---

## Setup Instructions

### Prerequisites
- Flutter SDK (3.0+)
- Firebase account
- Android Studio / VS Code with Flutter extensions

### Installation Steps

1. **Clone Repository**
   ```bash
   git clone <repository-url>
   cd bookswap
   ```

2. **Install Dependencies**
   ```bash
   flutter pub get
   ```

3. **Firebase Setup**
    - Create a Firebase project
    - Enable Authentication (Email/Password)
    - Create Firestore database
    - Enable Firebase Storage
    - Download and replace `firebase_options.dart`

4. **Firestore Security Rules**
   ```javascript
   rules_version = '2';
   service cloud.firestore {
     match /databases/{database}/documents {
       match /users/{userId} {
         allow read: if request.auth != null;
         allow write: if request.auth.uid == userId;
       }
       
       match /books/{bookId} {
         allow read: if request.auth != null;
         allow create: if request.auth != null;
         allow update, delete: if request.auth.uid == resource.data.ownerId;
       }
       
       match /swaps/{swapId} {
         allow read: if request.auth != null;
         allow create: if request.auth != null;
         allow update: if request.auth.uid == resource.data.ownerId;
       }
       
       match /chats/{chatId} {
         allow read, write: if request.auth.uid in resource.data.participants;
         
         match /messages/{messageId} {
           allow read: if request.auth.uid in get(/databases/$(database)/documents/chats/$(chatId)).data.participants;
           allow create: if request.auth != null;
         }
       }
     }
   }
   ```

5. **Storage Security Rules**
   ```javascript
   rules_version = '2';
   service firebase.storage {
     match /b/{bucket}/o {
       match /book_covers/{imageId} {
         allow read: if request.auth != null;
         allow write: if request.auth != null;
       }
     }
   }
   ```

6. **Run Application**
   ```bash
   flutter run
   ```

---

## Key Dependencies

```yaml
dependencies:
  flutter:
    sdk: flutter
  firebase_core: ^latest
  firebase_auth: ^latest
  cloud_firestore: ^latest
  firebase_storage: ^latest
  provider: ^latest
  cached_network_image: ^latest
  image_picker: ^latest
  uuid: ^latest
  intl: ^latest
```

---

## Known Considerations

1. **Image Updates**: The `EditBookScreen` currently doesn't fully implement image updating. You'd need to add logic to upload new images to Storage and update the `imageUrl` field.

2. **Book Availability**: When a swap is rejected, books should be marked as available again. Consider implementing this in a cloud function or within the `updateSwapStatus` method.

3. **Notifications**: The settings screen has notification toggles, but actual push notification implementation would require Firebase Cloud Messaging.

4. **Pagination**: For large datasets, implement pagination for book listings and chat messages.

5. **Search**: Add search and filter functionality for browsing books.

---

## Future Enhancements

- [ ] Book search and filtering
- [ ] User profiles with ratings/reviews
- [ ] Push notifications for new messages and swap updates
- [ ] Geolocation-based book discovery
- [ ] Book categories and genres
- [ ] Favorite/wishlist functionality
- [ ] Swap history and statistics
- [ ] In-app reporting system

---

**Last Updated**: November 2025
**Version**: 1.0.0