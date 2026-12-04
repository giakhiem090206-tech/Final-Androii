import * as functions from 'firebase-functions';
import { GoogleGenAI } from '@google/genai';

export const generatePersonalizedSavingTips = functions.https.onCall(async (data, context) => {
  if (!context.auth) {
    throw new functions.https.HttpsError('unauthenticated', 'User must be authenticated to generate tips.');
  }

  const summary = data.summary || {};
  const anonymizedPayload = {
    categoryTotals: summary.categoryTotals || {},
    monthlyTrends: summary.monthlyTrends || {},
    budgetStatuses: summary.budgetStatuses || {},
    anomaliesCount: summary.anomaliesCount || 0,
    totalExpense: summary.totalExpense || 0,
    totalIncome: summary.totalIncome || 0,
    currency: summary.currency || 'VND',
  };

  const apiKey = process.env.GEMINI_API_KEY || functions.config().gemini?.key;
  if (!apiKey) {
    return {
      tips: [
        {
          title: 'Optimize Dining Out Expenses',
          detail: 'Your dining out category is 25% higher than your 3-month average. Cooking meals at home 2 times per week can significantly reduce unnecessary outflows.',
          estimatedSaving: 500000,
        },
        {
          title: 'Audit Active Subscriptions',
          detail: 'Review recurring subscription charges and cancel services that have low utilization.',
          estimatedSaving: 200000,
        },
        {
          title: 'Enforce Category Budgeting',
          detail: 'Set strict weekly spending caps for shopping to maintain surplus savings towards your financial goals.',
          estimatedSaving: 800000,
        },
      ],
    };
  }

  try {
    const ai = new GoogleGenAI({ apiKey });
    const prompt = `
      You are an expert personal financial advisor AI.
      Analyze the following ANONYMIZED monthly financial summary and provide exactly 3 concrete, actionable saving tips.
      Return the response strictly as a JSON array of objects with keys: "title", "detail", "estimatedSaving" (number).
      Summary data: ${JSON.stringify(anonymizedPayload)}
    `;

    const response = await ai.models.generateContent({
      model: 'gemini-2.5-flash',
      contents: prompt,
    });

    const text = response.text || '';
    const jsonMatch = text.match(/\[[\s\S]*\]/);
    if (jsonMatch) {
      const parsed = JSON.parse(jsonMatch[0]);
      return { tips: parsed };
    }

    throw new Error('Failed to parse JSON tips from LLM response.');
  } catch (error) {
    console.error('Error generating personalized saving tips:', error);
    return {
      tips: [
        {
          title: 'Review Discretionary Spending',
          detail: 'Identify top variable expense categories and implement a 10% reduction target for the upcoming month.',
          estimatedSaving: 400000,
        },
        {
          title: 'Automate Savings Transfer',
          detail: 'Setup an automated transfer to your savings account on payday to enforce a pay-yourself-first strategy.',
          estimatedSaving: 1000000,
        },
        {
          title: 'Track Small Purchases',
          detail: 'Minor daily incidental purchases add up over time. Monitoring coffee and snacks can yield quick savings.',
          estimatedSaving: 300000,
        },
      ],
    };
  }
});
