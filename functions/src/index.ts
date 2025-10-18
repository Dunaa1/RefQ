import * as functions from "firebase-functions";
import * as admin from "firebase-admin";
import Stripe from "stripe";

admin.initializeApp();
const db = admin.firestore();

// ✅ دالة مساعدة لجلب Stripe API بشكل آمن
function getStripe(): Stripe {
  const stripeSecret = process.env.STRIPE_SECRET;
  if (!stripeSecret) {
    throw new functions.https.HttpsError(
      "failed-precondition",
      "❌ Stripe secret key is not configured"
    );
  }

  return new Stripe(stripeSecret, {
    apiVersion: "2024-06-20", // ✅ استخدم آخر إصدار مستقر فقط
  });
}

/**
 * 1️⃣ إنشاء حساب Stripe Connect (Express) للمستخدم إذا ما عنده
 */
export const createConnectAccountIfNeeded = functions
  .runWith({ secrets: ["STRIPE_SECRET"] })
  .https.onCall(async (_data, context) => {
    if (!context.auth?.uid) {
      throw new functions.https.HttpsError(
        "unauthenticated",
        "🔐 User must be authenticated to create a Connect account"
      );
    }

    const userId = context.auth.uid;
    const stripe = getStripe();

    try {
      const userDoc = await db.collection("users").doc(userId).get();
      const userData = userDoc.data();

      if (userData?.stripeConnectAccountId) {
        return {
          accountId: userData.stripeConnectAccountId,
          message: "✅ Account already exists",
        };
      }

      const account = await stripe.accounts.create({
        type: "express",
        country: "US",
        email: userData?.email || undefined,
        capabilities: {
          card_payments: { requested: true },
          transfers: { requested: true },
        },
        business_type: "individual",
        metadata: { firebaseUID: userId },
      });

      await db.collection("users").doc(userId).set(
        {
          stripeConnectAccountId: account.id,
          stripeConnectCreatedAt: admin.firestore.FieldValue.serverTimestamp(),
        },
        { merge: true }
      );

      return {
        accountId: account.id,
        message: "🎉 Connect account created successfully",
      };
    } catch (error: any) {
      console.error("❌ Error creating Connect account:", error);
      throw new functions.https.HttpsError(
        "internal",
        `Failed to create Connect account: ${error.message}`
      );
    }
  });

/**
 * 2️⃣ إنشاء رابط Onboarding لإكمال بيانات الحساب البنكي والهوية
 */
export const createOnboardingLink = functions
  .runWith({ secrets: ["STRIPE_SECRET"] })
  .https.onCall(async (data, context) => {
    if (!context.auth?.uid) {
      throw new functions.https.HttpsError(
        "unauthenticated",
        "🔐 User must be authenticated to create an onboarding link"
      );
    }

    const userId = context.auth.uid;
    const { refreshUrl, returnUrl } = data;

    if (!refreshUrl || !returnUrl) {
      throw new functions.https.HttpsError(
        "invalid-argument",
        "⚠️ refreshUrl and returnUrl are required"
      );
    }

    const stripe = getStripe();

    try {
      const userDoc = await db.collection("users").doc(userId).get();
      const userData = userDoc.data();

      if (!userData?.stripeConnectAccountId) {
        throw new functions.https.HttpsError(
          "failed-precondition",
          "⚠️ No Connect account. Call createConnectAccountIfNeeded first."
        );
      }

      const accountId = userData.stripeConnectAccountId;
      const account = await stripe.accounts.retrieve(accountId);

      // ✅ إذا المستخدم خلّص الـ Onboarding خلاص، ما يحتاج رابط جديد
      if (account.details_submitted && account.charges_enabled) {
        return {
          message: "✅ Account onboarding already completed.",
          url: null,
        };
      }

      // ✅ إنشاء رابط الـ Onboarding الجديد فقط إذا ما خلّص
      const accountLink = await stripe.accountLinks.create({
        account: accountId,
        refresh_url: refreshUrl,
        return_url: returnUrl,
        type: "account_onboarding",
      });

      return { url: accountLink.url };
    } catch (error: any) {
      console.error("❌ Error creating onboarding link:", error);
      throw new functions.https.HttpsError(
        "internal",
        `Failed to create onboarding link: ${error.message}`
      );
    }
  });


/**
 * 3️⃣ التحقق من حالة الحساب البنكي (هل مفعل للسحب أو لا)
 */
export const getPayoutStatus = functions
  .runWith({ secrets: ["STRIPE_SECRET"] })
  .https.onCall(async (_data, context) => {
    if (!context.auth?.uid) {
      throw new functions.https.HttpsError(
        "unauthenticated",
        "🔐 User must be authenticated to check payout status"
      );
    }

    const userId = context.auth.uid;
    const stripe = getStripe();

    try {
      const userDoc = await db.collection("users").doc(userId).get();
      const userData = userDoc.data();

      if (!userData?.stripeConnectAccountId) {
        return {
          chargesEnabled: false,
          payoutsEnabled: false,
          detailsSubmitted: false,
          message: "⚠️ No Connect account found. Please connect your account first.",
        };
      }

      const accountId = userData.stripeConnectAccountId;
      const account = await stripe.accounts.retrieve(accountId);

      return {
        chargesEnabled: account.charges_enabled,
        payoutsEnabled: account.payouts_enabled,
        detailsSubmitted: account.details_submitted,
        requirements: account.requirements ?? null,
        message: account.payouts_enabled
          ? "✅ Account is fully connected and ready for payouts."
          : "🚧 Please complete onboarding to enable payouts.",
      };
    } catch (error: any) {
      console.error("❌ Error getting payout status:", error);
      throw new functions.https.HttpsError(
        "internal",
        `Failed to get payout status: ${(error as Error).message}`
      );
    }
  });


/**
 * 4️⃣ رابط دخول للـ Dashboard الخاص بـ Stripe Express
 */
export const createDashboardLoginLink = functions
  .runWith({ secrets: ["STRIPE_SECRET"] })
  .https.onCall(async (_data, context) => {
    if (!context.auth?.uid) {
      throw new functions.https.HttpsError(
        "unauthenticated",
        "🔐 User must be authenticated to access the dashboard"
      );
    }

    const userId = context.auth.uid;
    const stripe = getStripe();

    try {
      const userDoc = await db.collection("users").doc(userId).get();
      const userData = userDoc.data();

      if (!userData?.stripeConnectAccountId) {
        throw new functions.https.HttpsError(
          "failed-precondition",
          "⚠️ User does not have a Connect account."
        );
      }

      const accountId = userData.stripeConnectAccountId;
      const loginLink = await stripe.accounts.createLoginLink(accountId);

      return { url: loginLink.url };
    } catch (error: any) {
      console.error("❌ Error creating dashboard login link:", error);
      throw new functions.https.HttpsError(
        "internal",
        `Failed to create dashboard login link: ${error.message}`
      );
    }
  });

/**
 * 5️⃣ حفظ stripeAccountId داخل مستند petSitter
 */
exports.saveStripeAccountId = functions.https.onCall(async (data, context) => {
  const uid = context.auth?.uid;
  const stripeAccountId = data.stripeAccountId;

  if (!uid) {
    throw new functions.https.HttpsError('unauthenticated', 'User not authenticated');
  }

  if (!stripeAccountId) {
    throw new functions.https.HttpsError('invalid-argument', 'Missing Stripe Account ID');
  }

  const petSitterRef = admin.firestore().collection('petSitter');
  const snapshot = await petSitterRef.where('user_id', '==', uid).limit(1).get();

  if (snapshot.empty) {
    // 🔹 إذا ما في سجل، ننشئ واحد جديد مبدئي (بدون ما نخرب على واجهة المستخدم)
    await petSitterRef.add({
      user_id: uid,
      stripeAccountId: stripeAccountId,
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
      availability: false,
      allowed_species: [],
      district_of_residence: "",
      price_of_pet_day: {},
    });
    return { message: 'Created new pet sitter record with Stripe account ID.' };
  } else {
    // 🔹 إذا فيه سجل، نحدثه
    const docRef = snapshot.docs[0].ref;
    await docRef.update({
      stripeAccountId: stripeAccountId,
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    });
    return { message: 'Updated existing pet sitter record with Stripe account ID.' };
  }
});


export const createPaymentIntent = functions
  .runWith({ secrets: ["STRIPE_SECRET"] })
  .https.onCall(async (data, context) => {
    const { bookingId, amount, currency = "sar" } = data || {};

    if (!context.auth?.uid) {
      throw new functions.https.HttpsError("unauthenticated", "User must be logged in");
    }
    if (!bookingId || typeof amount !== "number") {
      throw new functions.https.HttpsError("invalid-argument", "bookingId and amount are required");
    }

    const stripe = getStripe();

    try {
      const pi = await stripe.paymentIntents.create({
        amount, // بالهللة/السنت
        currency,
        automatic_payment_methods: { enabled: true },
        metadata: { bookingId, uid: context.auth.uid },
      });

      return { clientSecret: pi.client_secret, paymentIntentId: pi.id };
    } catch (err: any) {
      console.error("❌ createPaymentIntent error:", err);
      throw new functions.https.HttpsError("internal", err.message ?? "Stripe error");
    }
  });

  export const createCheckoutSession = functions
    .runWith({ secrets: ["STRIPE_SECRET"] })
    .https.onCall(async (data, context) => {
      if (!context.auth?.uid) {
        throw new functions.https.HttpsError("unauthenticated", "User must be logged in");
      }

      const { amountHalalas, currency = "sar", bookingId, userId, customerEmail } = data || {};
      if (!amountHalalas || !bookingId || !userId) {
        throw new functions.https.HttpsError("invalid-argument", "amountHalalas, bookingId, userId are required");
      }

      const stripe = getStripe();

      try {
        // 1) الحجز
        const bookingSnap = await db.collection("Boarding_Service").doc(bookingId).get();
        if (!bookingSnap.exists) {
          throw new functions.https.HttpsError("not-found", "Booking not found");
        }
        const booking = bookingSnap.data() as any;

        // ⚠️ انتبهي لاسم الحقل — عدليه لو مختلف
        const petSitterId = booking?.petSitterId || booking?.pet_sitter_id || booking?.sitterUserId;
        if (!petSitterId) {
          throw new functions.https.HttpsError("failed-precondition", "petSitterId missing in booking");
        }

        // 2) وثيقة petSitter: جرّب doc() ثم where(user_id == ...)
        let psSnap = await db.collection("petSitter").doc(petSitterId).get();

        if (!psSnap.exists) {
          const query = await db
            .collection("petSitter")
            .where("user_id", "==", petSitterId)
            .limit(1)
            .get();

          if (query.empty) {
            throw new functions.https.HttpsError("not-found", "Pet sitter not found (by docId nor user_id).");
          }
          psSnap = query.docs[0];
        }

        const ps = psSnap.data() as any;
        const destinationAccount = ps?.stripeAccountId;
        if (!destinationAccount) {
          throw new functions.https.HttpsError(
            "failed-precondition",
            "Pet sitter has no Stripe account connected"
          );
        }

        // (اختياري) عمولة المنصة
        const applicationFee = 0; // مثال: Math.floor(amountHalalas * 0.10)

        // 3) إنشاء Session مع تحويل مباشر للمزوّد
        const session = await stripe.checkout.sessions.create({
          mode: "payment",
          customer_email: customerEmail,
          line_items: [
            {
              price_data: {
                currency,
                product_data: {
                  name: "Boarding payment",
                  metadata: { bookingId, userId, petSitterId, petSitterDoc: psSnap.id },
                },
                unit_amount: amountHalalas,
              },
              quantity: 1,
            },
          ],
          success_url: "https://refq-e43ce.web.app/stripe-success?cs={CHECKOUT_SESSION_ID}",
          cancel_url: "https://refq-e43ce.web.app/stripe-cancel",
          metadata: { bookingId, userId, petSitterId, petSitterDoc: psSnap.id },
          payment_intent_data: {
            transfer_data: { destination: destinationAccount },
            application_fee_amount: applicationFee,
          },
        });

        return { url: session.url };
      } catch (err: any) {
        console.error("❌ createCheckoutSession error:", err);
        throw new functions.https.HttpsError("internal", err.message ?? "Stripe error");
      }
    });