import * as functions from 'firebase-functions';
import * as admin from 'firebase-admin';

admin.initializeApp();
const db = admin.firestore();

export { sendMonthlyReportEmail } from './monthly_report';
export { parseReceiptOcrLlm } from './receipt_ocr_llm';
export { generatePersonalizedSavingTips } from './personalized_saving_tips';
export { scheduledWeeklyBackup } from './backup_scheduler';

/**
 * Cloud Function triggered when a Firebase Auth user is deleted.
 * Performs complete recursive cleanup of user documents and subcollections in Firestore.
 */
export const deleteUserData = functions.auth.user().onDelete(async (user) => {
  const uid = user.uid;
  const userRef = db.collection('users').doc(uid);

  console.log(`Starting complete data cleanup for user: ${uid}`);

  try {
    // Deletes the user document and EVERY nested sub-collection (transactions, categories, tags,
    // budgets, debts/repayments, recurring_rules, investments, aggregates, settings, ...).
    await db.recursiveDelete(userRef);

    // Debts live in a top-level collection owned via `userId`.
    const debts = await db.collection('debts').where('userId', '==', uid).get();
    await Promise.all(debts.docs.map((d) => db.recursiveDelete(d.ref)));

    // Remove stored receipts/backups as well.
    await admin.storage().bucket().deleteFiles({ prefix: `users/${uid}/` }).catch((e) => {
      console.warn(`Storage cleanup skipped for ${uid}:`, e);
    });
    console.log(`Successfully deleted all data for user: ${uid}`);
  } catch (error) {
    console.error(`Error deleting user data for ${uid}:`, error);
    throw new functions.https.HttpsError('internal', 'Unable to delete user data.');
  }
});

/**
 * Scheduled Cloud Function triggered every 6 hours to fetch latest exchange rates
 * from a public free API and store them in Firestore under `exchange_rate_cache/{currencyCode}`.
 */
export const fetchExchangeRates = functions.pubsub
  .schedule('every 6 hours')
  .onRun(async (context) => {
    console.log('Starting scheduled fetchExchangeRates execution...');

    return new Promise<null>((resolve, reject) => {
      const https = require('https');
      https.get('https://open.er-api.com/v6/latest/USD', (res: any) => {
        let data = '';
        res.on('data', (chunk: any) => {
          data += chunk;
        });
        res.on('end', async () => {
          try {
            const parsed = JSON.parse(data);
            if (!parsed || !parsed.rates) {
              throw new Error('Invalid exchange rate response');
            }
            const rates = parsed.rates;
            const timestamp = admin.firestore.FieldValue.serverTimestamp();
            const batch = db.batch();

            for (const [currencyCode, rate] of Object.entries(rates)) {
              const docRef = db.collection('exchange_rate_cache').doc(currencyCode.toUpperCase());
              batch.set(docRef, {
                rate: rate,
                updatedAt: timestamp,
              }, { merge: true });
            }

            await batch.commit();
            console.log(`Successfully updated exchange rates for ${Object.keys(rates).length} currencies.`);
            resolve(null);
          } catch (err) {
            console.error('Error processing exchange rates:', err);
            reject(err);
          }
        });
      }).on('error', (err: any) => {
        console.error('HTTPS request error:', err);
        reject(err);
      });
    });
  });
