import admin from 'firebase-admin';
import path from 'path';
import fs from 'fs';

let initialized = false;

export function getFirebaseAdmin() {
  if (!initialized && admin.apps.length === 0) {
    const saPath = path.join(process.cwd(), 'service-account.json');
    if (fs.existsSync(saPath)) {
      const serviceAccount = JSON.parse(fs.readFileSync(saPath, 'utf8'));
      admin.initializeApp({
        credential: admin.credential.cert(serviceAccount),
      });
      initialized = true;
    } else if (process.env.FIREBASE_PROJECT_ID) {
      admin.initializeApp({
        projectId: process.env.FIREBASE_PROJECT_ID,
      });
      initialized = true;
    }
  }
  return admin.apps.length > 0 ? admin : null;
}