import * as functions from "firebase-functions";
import * as admin from "firebase-admin";
import Stripe from "stripe";

admin.initializeApp();

// 🗝️ تهيئة Stripe باستخدام المفتاح السري من Firebase Config
const stripe = new Stripe(functions.config().stripe.secret);

/**
 * ✅ 1. إنشاء PaymentIntent
 * المستخدم يستدعيها عند الدفع (مثلاً بعد قبول الطلب)
 */
export const createPaymentIntent = functions.https.onCall(
  async (data: any, context: any) => {
    try {
      const amount = data.amount; // المبلغ بالسنت (مثلاً 1000 = 10.00 ريال)
      if (!amount) {
        throw new functions.https.HttpsError(
          "invalid-argument",
          "Amount is required"
        );
      }

      const paymentIntent = await stripe.paymentIntents.create({
        amount,
        currency: "sar",
        automatic_payment_methods: { enabled: true },
      });

      return { clientSecret: paymentIntent.client_secret };
    } catch (error: any) {
      console.error("Error creating payment intent:", error);
      throw new functions.https.HttpsError("internal", error.message);
    }
  }
);

/**
 * ✅ 2. إنشاء SetupIntent
 * pet sitter يستخدمها لإضافة بيانات بطاقته
 */
export const createSetupIntent = functions.https.onCall(
  async (data: any, context: any) => {
    try {
      const setupIntent = await stripe.setupIntents.create({
        payment_method_types: ["card"],
      });

      return { clientSecret: setupIntent.client_secret };
    } catch (error: any) {
      console.error("Error creating setup intent:", error);
      throw new functions.https.HttpsError("internal", error.message);
    }
  }
);

/**
 * ✅ 3. إنشاء Stripe Customer إذا ما كان موجود
 * ينشئ حساب للـ user داخل Stripe ويربطه مع Firestore
 */
export const createStripeCustomerIfNeeded = functions.https.onCall(
  async (data: any, context: any) => {
    try {
      const uid = context.auth?.uid;
      if (!uid) {
        throw new functions.https.HttpsError(
          "unauthenticated",
          "User must be authenticated."
        );
      }

      const userRef = admin.firestore().collection("users").doc(uid);
      const userDoc = await userRef.get();

      // إذا عنده Stripe ID مسبقًا
      if (userDoc.exists && userDoc.data()?.stripeCustomerId) {
        return { stripeCustomerId: userDoc.data()?.stripeCustomerId };
      }

      // إنشاء عميل جديد في Stripe
      const customer = await stripe.customers.create({
        metadata: { firebaseUID: uid },
      });

      // حفظ Stripe Customer ID في Firestore
      await userRef.set({ stripeCustomerId: customer.id }, { merge: true });

      return { stripeCustomerId: customer.id };
    } catch (error: any) {
      console.error("Error creating stripe customer:", error);
      throw new functions.https.HttpsError("internal", error.message);
    }
  }
);
