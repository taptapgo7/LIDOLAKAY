import * as admin from 'firebase-admin';
import fs from 'fs';
import path from 'path';
import { env } from '../env';

let firebaseInitialized = false;

export function initFirebase(): void {
  if (firebaseInitialized || admin.apps.length > 0) {
    firebaseInitialized = true;
    return;
  }

  const serviceAccountPath = path.join(__dirname, 'service-account.json');
  if (fs.existsSync(serviceAccountPath)) {
    const serviceAccount = JSON.parse(fs.readFileSync(serviceAccountPath, 'utf8'));
    admin.initializeApp({
      credential: admin.credential.cert(serviceAccount),
      storageBucket: env.firebaseStorageBucket || undefined,
    });
    firebaseInitialized = true;
  }
}

export function isFirebaseReady(): boolean {
  return firebaseInitialized && admin.apps.length > 0;
}

export { admin };