# Firebase Console Setup — Authentication & Database

Follow these steps in the **Firebase Console**: https://console.firebase.google.com/

---

## Fix: "permission-denied" or "Missing or insufficient permissions"

If the app logs **`[cloud_firestore/permission-denied]`**, your Firestore rules are blocking writes.

1. Open **Firebase Console** → your project → **Firestore Database**.
2. Select the **(default)** database (not "agenticai").
3. Open the **Rules** tab.
4. **Replace the entire rules** with this (copy everything below, then **Publish**):

```
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /users/{userId} {
      allow read, write: if request.auth != null && request.auth.uid == userId;
    }
    match /users/{userId}/{document=**} {
      allow read, write: if request.auth != null && request.auth.uid == userId;
    }
  }
}
```

5. Click **Publish**. After a few seconds, sign in again in the app and try saving a topic — the users collection and topics should appear under **(default)**.

---

## Step 1: Open your project

1. Go to **https://console.firebase.google.com/** and sign in with your Google account.
2. Select your existing project (e.g. **agenticai-4143e**, which matches your app’s `firebase_options.dart`).
   - If you don’t have a project yet: click **Add project** → name it → (optional) disable Google Analytics) → **Create project**.

---

## Step 2: Enable Authentication

1. In the **left sidebar**, click **Build** → **Authentication**.
2. If you see **Get started**, click it.
3. Open the **Sign-in method** tab.
4. **Email/Password**
   - Click **Email/Password**.
   - Turn **Enable** ON.
   - Click **Save**.
5. **Authorized domains**
   - In **Settings** → **Authorized domains**, your app's domain is already listed; add any extra domains only if needed.


You’re done with Auth setup. The app uses **FirebaseAuthService** for email/password sign-in.

---

## Step 3: Create Firestore Database

1. In the **left sidebar**, click **Build** → **Firestore Database**.
2. Click **Create database**.
3. **Location**: choose a region (e.g. `europe-west1` or `us-central1`) → **Next**.
4. **Security rules**:
   - **Test mode**: allows read/write for 30 days (good for trying things out).
   - **Production mode**: deny all until you add rules (recommended for real use).
5. Click **Enable** and wait until the database is ready.

---

## Step 4: Set Firestore security rules

1. In **Firestore Database**, open the **Rules** tab.
2. Replace the rules with the following so only signed-in users can read/write their own data:

```
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /users/{userId} {
      allow read, write: if request.auth != null && request.auth.uid == userId;
    }
    match /users/{userId}/{document=**} {
      allow read, write: if request.auth != null && request.auth.uid == userId;
    }
  }
}
```

3. Click **Publish**.

The first rule allows the user document at `users/{userId}` (created on sign-in). The second allows subcollections like `users/{userId}/topics`.

---

## Step 5 (optional): Realtime Database instead of Firestore

If you prefer **Realtime Database**:

1. **Build** → **Realtime Database** → **Create Database**.
2. Choose location → **Next** → choose **test mode** or **locked mode** → **Enable**.
3. In **Rules**, for authenticated-only access:

```json
{
  "rules": {
    ".read": "auth != null",
    ".write": "auth != null"
  }
}
```

---

## Checklist

- [ ] **Authentication** → Sign-in method → **Email/Password** enabled.
- [ ] **Firestore Database** created (or Realtime Database if you chose that).
- [ ] **Firestore Rules** updated and **Publish**ed.
- [ ] In the app: run `flutter pub get` (dependencies are already in `pubspec.yaml`).

---

## Using it in the app

- **Auth**: `lib/services/firebase_auth_service.dart`  
  - `FirebaseAuthService.signUpWithEmail`, `signInWithEmail`, `signOut`  
  - `FirebaseAuthService.currentUser`, `authStateChanges`
- **Database**: `lib/services/firestore_service.dart`  
  - `FirestoreService.saveTopic`, `getTopics`, `deleteTopic`, `topicsStream`  
  - Uses `users/{userId}/topics`; user must be signed in.

You can add a login/sign-up screen that calls the auth service, then switch topic storage to use `FirestoreService` when the user is logged in (and keep `TopicStorage` for offline or when not logged in).
