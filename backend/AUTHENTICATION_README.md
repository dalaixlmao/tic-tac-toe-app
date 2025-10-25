# Authentication System Documentation

## Overview

This authentication system is built using Firebase Authentication and Cloud Functions with a layered architecture pattern. The system provides secure user registration and login functionality without storing passwords in the database.

## Architecture

The authentication system follows a **layered architecture** with clear separation of concerns:

```
Controller Layer (authController.ts)
    ↓
Service Layer (authService.ts)
    ↓
Repository Layer (userRepository.ts)
    ↓
Database (Firestore)
```

### Key Features

✅ **Secure Authentication**: Uses Firebase Authentication for password management  
✅ **No Password Storage**: Passwords are never stored in Firestore  
✅ **OOP Design**: Class-based services and repositories  
✅ **Type Safety**: Full TypeScript support with Zod validation  
✅ **Layered Architecture**: Clear separation of concerns  
✅ **Custom Tokens**: Generates custom tokens for client-side authentication  
✅ **Input Validation**: Comprehensive validation using Zod schemas  

## Project Structure

```
functions/src/
├── config/
│   └── firebase.ts              # Firebase Admin SDK initialization
├── controllers/
│   └── authController.ts        # Cloud Functions exports
├── services/
│   └── authService.ts           # Business logic
├── repository/
│   └── userRepository.ts        # Database operations
├── models/
│   ├── user.ts                  # User data model
│   ├── authRequest.ts           # Request validation schemas
│   └── authResponse.ts          # Response type definitions
├── utils/
│   └── validators.ts            # Validation utilities
└── index.ts                     # Main entry point
```

## Cloud Functions

### 1. registerUser

**Purpose**: Register a new user with email, password, and username

**Endpoint**: `registerUser` (Callable Function)

**Request Body**:
```typescript
{
  email: string;        // Valid email format
  password: string;     // Minimum 6 characters
  username: string;     // 3-20 characters, alphanumeric and underscores only
}
```

**Response**:
```typescript
{
  success: boolean;
  message: string;
  user: {
    id: string;
    email: string;
    username: string;
    rating: number;
    wins: number;
    losses: number;
    draws: number;
    createdAt: Date;
    updatedAt: Date;
  };
  customToken: string;  // Use this to sign in on client side
}
```

**Error Codes**:
- `invalid-argument`: Invalid input data
- `already-exists`: Email or username already registered
- `internal`: Server error

**Example Usage** (Client-side):
```typescript
import { getFunctions, httpsCallable } from 'firebase/functions';

const functions = getFunctions();
const registerUser = httpsCallable(functions, 'registerUser');

try {
  const result = await registerUser({
    email: 'user@example.com',
    password: 'securePassword123',
    username: 'john_doe'
  });
  
  console.log('Registration successful:', result.data);
  
  // Sign in with custom token
  const auth = getAuth();
  await signInWithCustomToken(auth, result.data.customToken);
} catch (error) {
  console.error('Registration failed:', error);
}
```

---

### 2. loginUser

**Purpose**: Login existing user and generate custom token

**Endpoint**: `loginUser` (Callable Function)

**Request Body**:
```typescript
{
  email: string;        // Valid email format
  password: string;     // User's password
}
```

**Response**:
```typescript
{
  success: boolean;
  message: string;
  user: {
    id: string;
    email: string;
    username: string;
    rating: number;
    wins: number;
    losses: number;
    draws: number;
    createdAt: Date;
    updatedAt: Date;
  };
  customToken: string;  // Use this to sign in on client side
}
```

**Error Codes**:
- `invalid-argument`: Invalid input data
- `not-found`: User not found
- `internal`: Server error

**Example Usage** (Client-side):
```typescript
import { getFunctions, httpsCallable } from 'firebase/functions';
import { getAuth, signInWithCustomToken } from 'firebase/auth';

const functions = getFunctions();
const loginUser = httpsCallable(functions, 'loginUser');

try {
  const result = await loginUser({
    email: 'user@example.com',
    password: 'securePassword123'
  });
  
  console.log('Login successful:', result.data);
  
  // Sign in with custom token
  const auth = getAuth();
  await signInWithCustomToken(auth, result.data.customToken);
} catch (error) {
  console.error('Login failed:', error);
}
```

---

### 3. getUserProfile

**Purpose**: Get current user's profile

**Endpoint**: `getUserProfile` (Callable Function)

**Authentication**: Required

**Request Body**: None (uses authenticated user's ID)

**Response**:
```typescript
{
  success: boolean;
  user: {
    id: string;
    email: string;
    username: string;
    rating: number;
    wins: number;
    losses: number;
    draws: number;
    currentGameId?: string;
    createdAt: Date;
    updatedAt: Date;
  };
}
```

**Error Codes**:
- `unauthenticated`: User not authenticated
- `internal`: Server error

**Example Usage** (Client-side):
```typescript
import { getFunctions, httpsCallable } from 'firebase/functions';

const functions = getFunctions();
const getUserProfile = httpsCallable(functions, 'getUserProfile');

try {
  const result = await getUserProfile();
  console.log('User profile:', result.data.user);
} catch (error) {
  console.error('Failed to get profile:', error);
}
```

---

### 4. deleteUserAccount

**Purpose**: Delete current user's account

**Endpoint**: `deleteUserAccount` (Callable Function)

**Authentication**: Required

**Request Body**: None (uses authenticated user's ID)

**Response**:
```typescript
{
  success: boolean;
  message: string;
}
```

**Error Codes**:
- `unauthenticated`: User not authenticated
- `internal`: Server error

**Example Usage** (Client-side):
```typescript
import { getFunctions, httpsCallable } from 'firebase/functions';

const functions = getFunctions();
const deleteUserAccount = httpsCallable(functions, 'deleteUserAccount');

try {
  const result = await deleteUserAccount();
  console.log('Account deleted:', result.data.message);
} catch (error) {
  console.error('Failed to delete account:', error);
}
```

---

## Data Models

### User Model

```typescript
interface User {
  id: string;              // Firebase Auth UID
  email: string;           // User's email
  username: string;        // Unique username
  rating: number;          // Default: 1000
  wins: number;            // Default: 0
  losses: number;          // Default: 0
  draws: number;           // Default: 0
  currentGameId?: string;  // Optional: ID of current game
  createdAt: Date;         // Account creation timestamp
  updatedAt: Date;         // Last update timestamp
}
```

### Storage

- **Firebase Authentication**: Stores email and password (hashed)
- **Firestore Collection**: `users` - Stores user profile data (NO passwords)

---

## Security Features

### 1. Password Security
- ✅ Passwords are **NEVER** stored in Firestore
- ✅ Firebase Authentication handles password hashing and security
- ✅ Password validation: minimum 6 characters

### 2. Input Validation
- ✅ Email format validation using Zod
- ✅ Password strength validation
- ✅ Username format validation (alphanumeric + underscores, 3-20 chars)
- ✅ Sanitization of user inputs

### 3. Authentication
- ✅ Custom token generation for secure client authentication
- ✅ Protected endpoints require authentication
- ✅ User context available in authenticated requests

### 4. Error Handling
- ✅ Descriptive error messages
- ✅ Proper HTTP error codes
- ✅ No sensitive information in error responses

---

## Validation Rules

### Email
- Must be valid email format
- Example: `user@example.com`

### Password
- Minimum 6 characters
- No maximum length (Firebase handles this)

### Username
- 3-20 characters
- Only letters, numbers, and underscores
- Case-insensitive (stored as lowercase)
- Must be unique
- Example: `john_doe`, `user123`

---

## Database Schema

### Firestore Collection: `users`

```
users/
  └── {userId}/
      ├── id: string
      ├── email: string
      ├── username: string
      ├── rating: number
      ├── wins: number
      ├── losses: number
      ├── draws: number
      ├── currentGameId?: string
      ├── createdAt: timestamp
      └── updatedAt: timestamp
```

**Indexes Required**:
- `email` (for getUserByEmail queries)
- `username` (for getUserByUsername queries)

---

## Deployment

### Prerequisites
1. Firebase project set up
2. Firebase CLI installed
3. Node.js 22+ installed

### Deploy Functions

```bash
# Navigate to functions directory
cd functions

# Install dependencies
npm install

# Build TypeScript
npm run build

# Deploy to Firebase
firebase deploy --only functions
```

### Environment Setup

Ensure Firebase Admin SDK is properly initialized in `config/firebase.ts`:

```typescript
import * as admin from "firebase-admin";

admin.initializeApp();

export const db = admin.firestore();
export const auth = admin.auth();
```

---

## Testing

### Manual Testing with Firebase Console

1. **Test Registration**:
```bash
# Using Firebase Functions Emulator
firebase functions:shell

# Call function
registerUser({email: 'test@example.com', password: 'test123', username: 'testuser'})
```

2. **Test Login**:
```bash
loginUser({email: 'test@example.com', password: 'test123'})
```

### Integration Testing

Create test files in `functions/test/` directory:

```typescript
import { registerUser, loginUser } from '../src/controllers/authController';

describe('Authentication Tests', () => {
  it('should register a new user', async () => {
    // Test implementation
  });

  it('should login existing user', async () => {
    // Test implementation
  });
});
```

---

## Error Handling

### Common Errors

| Error Code | Description | Solution |
|------------|-------------|----------|
| `invalid-argument` | Invalid input data | Check request body format |
| `already-exists` | Email/username taken | Use different email/username |
| `not-found` | User not found | Check email is correct |
| `unauthenticated` | Not authenticated | Sign in first |
| `internal` | Server error | Check logs for details |

### Error Response Format

```typescript
{
  code: string;        // Error code
  message: string;     // Error description
  details?: any;       // Optional error details
}
```

---

## Best Practices

### 1. Client-Side Implementation

✅ **DO**:
- Use Firebase Auth SDK for password verification
- Store custom token securely
- Handle errors gracefully
- Implement loading states

❌ **DON'T**:
- Store passwords in client storage
- Send passwords in URL parameters
- Ignore error handling

### 2. Security

✅ **DO**:
- Always use HTTPS
- Validate all inputs
- Use custom tokens for authentication
- Implement rate limiting (Firebase handles this)

❌ **DON'T**:
- Store sensitive data in Firestore
- Trust client-side validation alone
- Expose internal error details

### 3. Performance

✅ **DO**:
- Cache user profiles on client side
- Use Firebase Auth state listeners
- Implement proper loading states

❌ **DON'T**:
- Make unnecessary API calls
- Fetch user profile on every request

---

## Extending the System

### Adding New Authentication Methods

1. Create new request schema in `models/authRequest.ts`
2. Add business logic in `services/authService.ts`
3. Create controller in `controllers/authController.ts`
4. Export in `index.ts`

### Example: Adding Social Login

```typescript
// In authService.ts
async loginWithGoogle(idToken: string): Promise<LoginResponse> {
  // Verify Google ID token
  const decodedToken = await auth.verifyIdToken(idToken);
  
  // Get or create user
  const user = await this.userRepository.getUserById(decodedToken.uid);
  
  if (!user) {
    // Create new user from Google profile
    await this.userRepository.createUser({
      id: decodedToken.uid,
      email: decodedToken.email!,
      username: decodedToken.name!,
    });
  }
  
  return {
    success: true,
    message: "Login successful",
    user,
  };
}
```

---

## Troubleshooting

### Issue: "User not found" after registration

**Solution**: Check that user document is created in Firestore after Firebase Auth user creation.

### Issue: "Email already exists"

**Solution**: Email is already registered. Use password reset or different email.

### Issue: Custom token not working

**Solution**: Ensure you're using `signInWithCustomToken()` on client side with the returned token.

### Issue: Function deployment fails

**Solution**: 
1. Check Node.js version (should be 22)
2. Run `npm install` in functions directory
3. Check Firebase project configuration

---

## Support

For issues or questions:
1. Check Firebase Console logs
2. Review error messages carefully
3. Verify request body format
4. Check authentication state

---

## License

This authentication system is part of the Tic-Tac-Toe game project.

---

**Last Updated**: October 25, 2025
**Version**: 1.0.0
**Region**: asia-south2

