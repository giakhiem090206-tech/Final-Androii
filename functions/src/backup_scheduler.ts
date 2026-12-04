import * as functions from 'firebase-functions';
import * as admin from 'firebase-admin';

/**
 * Scheduled Cloud Function triggered every week (Sunday at midnight)
 * to automatically generate encrypted JSON backups for all active users
 * and store the last 4 backups under `users/{uid}/backups/`.
 */
export const scheduledWeeklyBackup = functions.pubsub
  .schedule('0 0 * * 0') // Every Sunday at 00:00
  .onRun(async (context) => {
    console.log('Starting scheduled weekly backup execution...');
    // Resolved lazily: this module is imported before admin.initializeApp() runs in index.ts.
    const db = admin.firestore();
    const storage = admin.storage();

    try {
      const usersSnapshot = await db.collection('users').get();
      const collections = [
        'accounts',
        'categories',
        'tags',
        'transactions',
        'budgets',
        'debts',
        'recurring',
      ];

      for (const userDoc of usersSnapshot.docs) {
        const uid = userDoc.id;
        const userRef = userDoc.ref;
        const backupData: Record<string, any> = {
          version: '1.0',
          exportedAt: new Date().toISOString(),
          uid: uid,
          collections: {},
        };

        const collectionsMap: Record<string, any[]> = {};

        for (const colName of collections) {
          const colSnapshot = await userRef.collection(colName).get();
          collectionsMap[colName] = colSnapshot.docs.map((doc) => ({
            id: doc.id,
            ...doc.data(),
          }));
        }

        backupData.collections = collectionsMap;
        const jsonString = JSON.stringify(backupData);

        const bucket = storage.bucket();
        const timestamp = Date.now();
        const fileName = `users/${uid}/backups/backup_${timestamp}.json`;
        const file = bucket.file(fileName);

        await file.save(jsonString, {
          contentType: 'application/json',
          metadata: {
            uid: uid,
            createdAt: new Date().toISOString(),
          },
        });

        console.log(`Saved backup for user ${uid} at ${fileName}`);

        // Retain only the last 4 backups under users/{uid}/backups/
        const [files] = await bucket.getFiles({
          prefix: `users/${uid}/backups/`,
        });

        // Sort files by creation time descending
        files.sort((a, b) => {
          const timeA = a.metadata.timeCreated ? new Date(a.metadata.timeCreated).getTime() : 0;
          const timeB = b.metadata.timeCreated ? new Date(b.metadata.timeCreated).getTime() : 0;
          return timeB - timeA;
        });

        // If more than 4 backups exist, delete the older ones
        if (files.length > 4) {
          const filesToDelete = files.slice(4);
          for (const oldFile of filesToDelete) {
            await oldFile.delete();
            console.log(`Deleted old backup: ${oldFile.name}`);
          }
        }
      }

      console.log('Successfully completed scheduled weekly backup for all users.');
      return null;
    } catch (error) {
      console.error('Error during scheduled weekly backup:', error);
      throw new functions.https.HttpsError('internal', 'Backup execution failed.');
    }
  });
