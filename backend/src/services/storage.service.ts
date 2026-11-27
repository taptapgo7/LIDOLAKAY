import fs from 'fs';
import path from 'path';
import { admin, isFirebaseReady } from '../config/firebase/firebase.config';

function saveLocally(localFilePath: string, remoteFolder: 'avatars' | 'kyc' | 'support', filename: string): string {
  const targetDir = path.join(process.cwd(), 'uploads', remoteFolder);
  if (!fs.existsSync(targetDir)) {
    fs.mkdirSync(targetDir, { recursive: true });
  }
  const targetPath = path.join(targetDir, filename);
  if (fs.existsSync(localFilePath) && localFilePath !== targetPath) {
    fs.renameSync(localFilePath, targetPath);
  }
  return `/uploads/${remoteFolder}/${filename}`;
}

export async function persistUploadedFile(localFilePath: string, remoteFolder: 'avatars' | 'kyc' | 'support', filename: string): Promise<string> {
  if (!isFirebaseReady()) {
    return saveLocally(localFilePath, remoteFolder, filename);
  }

  try {
    const bucket = admin.storage().bucket();
    const destination = `${remoteFolder}/${filename}`;
    await bucket.upload(localFilePath, {
      destination,
      metadata: {
        contentType: 'image/jpeg',
      },
    });
    const file = bucket.file(destination);
    await file.makePublic();
    if (fs.existsSync(localFilePath)) {
      fs.unlinkSync(localFilePath);
    }
    return `https://storage.googleapis.com/${bucket.name}/${destination}`;
  } catch {
    return saveLocally(localFilePath, remoteFolder, filename);
  }
}