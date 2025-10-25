import * as admin from "firebase-admin";

// Initialize Firebase Admin SDK
admin.initializeApp();

// Export Firestore database instance
export const db = admin.firestore();

// Export Realtime Database instance
export const realtimeDb = admin.database();

// Export Firebase Auth instance
export const auth = admin.auth();
