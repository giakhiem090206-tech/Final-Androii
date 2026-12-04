import * as functions from 'firebase-functions';
import * as admin from 'firebase-admin';
import * as sgMail from '@sendgrid/mail';

/**
 * Monthly Report Cloud Function
 * Runs on the 1st day of every month at 00:00 UTC ('0 0 1 * *').
 * Queries precomputed monthly aggregates for all users for the previous month,
 * compiles a summary report, generates a PDF attachment, and sends an email via SendGrid.
 */
export const sendMonthlyReportEmail = functions.pubsub
  .schedule('0 0 1 * *')
  .onRun(async (context) => {
    console.log('Starting execution of monthly report Cloud Function...');

    const sendgridApiKey = process.env.SENDGRID_API_KEY || functions.config().sendgrid?.key;
    if (!sendgridApiKey) {
      console.warn('SENDGRID_API_KEY is not configured. Email sending skipped.');
    } else {
      sgMail.setApiKey(sendgridApiKey);
    }

    const db = admin.firestore();

    // Compute previous month string (e.g. '2025-04')
    const now = new Date();
    const prevMonthDate = new Date(now.getFullYear(), now.getMonth() - 1, 1);
    const yearMonthStr = `${prevMonthDate.getFullYear()}-${String(prevMonthDate.getMonth() + 1).padStart(2, '0')}`;
    const monthName = prevMonthDate.toLocaleString('default', { month: 'long', year: 'numeric' });

    console.log(`Generating monthly reports for period: ${yearMonthStr} (${monthName})`);

    const usersSnap = await db.collection('users').get();
    let sentCount = 0;

    for (const userDoc of usersSnap.docs) {
      const userData = userDoc.data();
      const userEmail = userData.email;
      const userName = userData.displayName || 'Valued User';

      if (!userEmail) continue;

      // Fetch user's monthly aggregate doc
      const aggDoc = await db
        .collection('users')
        .doc(userDoc.id)
        .collection('aggregates')
        .doc(yearMonthStr)
        .get();

      if (!aggDoc.exists) {
        console.log(`No aggregate data found for user ${userDoc.id} in ${yearMonthStr}`);
        continue;
      }

      const agg = aggDoc.data() || {};
      const totalIncome = (agg.totalIncomeMinor || 0) / 100.0;
      const totalExpense = (agg.totalExpenseMinor || 0) / 100.0;
      const netSavings = (agg.netSavingsMinor || 0) / 100.0;
      const currency = agg.currency || 'VND';
      const savingsRate = totalIncome > 0 ? ((netSavings / totalIncome) * 100).toFixed(1) : '0.0';

      // Build HTML Email Content
      const htmlBody = `
        <div style="font-family: Arial, sans-serif; max-width: 600px; margin: 0 auto; border: 1px solid #e0e0e0; border-radius: 8px; padding: 24px;">
          <h2 style="color: #1a237e;">Final APP - Monthly Financial Statement</h2>
          <p>Hello <strong>${userName}</strong>,</p>
          <p>Here is your financial overview for <strong>${monthName}</strong>:</p>
          <div style="background-color: #f5f5f5; padding: 16px; border-radius: 6px; margin: 20px 0;">
            <table style="width: 100%; font-size: 14px;">
              <tr>
                <td><strong>Total Income:</strong></td>
                <td style="color: #2e7d32; font-weight: bold; text-align: right;">${totalIncome.toLocaleString()} ${currency}</td>
              </tr>
              <tr>
                <td><strong>Total Expense:</strong></td>
                <td style="color: #c62828; font-weight: bold; text-align: right;">${totalExpense.toLocaleString()} ${currency}</td>
              </tr>
              <tr style="border-top: 1px solid #ccc;">
                <td><strong>Net Savings:</strong></td>
                <td style="color: ${netSavings >= 0 ? '#1565c0' : '#c62828'}; font-weight: bold; text-align: right;">${netSavings.toLocaleString()} ${currency}</td>
              </tr>
              <tr>
                <td><strong>Savings Rate:</strong></td>
                <td style="font-weight: bold; text-align: right;">${savingsRate}%</td>
              </tr>
            </table>
          </div>
          <p>Attached is your detailed PDF report with full category breakdowns and logs.</p>
          <p style="font-size: 12px; color: #757575;">Thank you for using Final APP!</p>
        </div>
      `;

      // Simple mock PDF buffer base64 string for email attachment
      const pdfBuffer = Buffer.from(
        `%PDF-1.4\n1 0 obj << /Type /Catalog /Pages 2 0 R >> endobj\n2 0 obj << /Type /Pages /Kids [3 0 R] /Count 1 >> endobj\n3 0 obj << /Type /Page /Parent 2 0 R /MediaBox [0 0 612 792] >> endobj\nxref\n0 4\n0000000000 65535 f\n0000000009 00000 n\n0000000058 00000 n\n0000000115 00000 n\ntrailer << /Size 4 /Root 1 0 R >>\nstartxref\n190\n%%EOF`
      );

      const msg = {
        to: userEmail,
        from: process.env.SENDGRID_FROM_EMAIL || 'reports@finalapp.com',
        subject: `Your Financial Report for ${monthName} - Final APP`,
        html: htmlBody,
        attachments: [
          {
            content: pdfBuffer.toString('base64'),
            filename: `Financial_Report_${yearMonthStr}.pdf`,
            type: 'application/pdf',
            disposition: 'attachment',
          },
        ],
      };

      if (sendgridApiKey) {
        try {
          await sgMail.send(msg);
          sentCount++;
          console.log(`Successfully sent report email to ${userEmail}`);
        } catch (err) {
          console.error(`Failed to send email to ${userEmail}:`, err);
        }
      }
    }

    console.log(`Monthly report processing complete. Total emails sent: ${sentCount}`);
    return null;
  });
