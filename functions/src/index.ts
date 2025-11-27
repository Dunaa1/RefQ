import { onCall, HttpsError, CallableRequest } from "firebase-functions/v2/https";
import { onSchedule } from "firebase-functions/v2/scheduler";
import * as admin from "firebase-admin";
import Stripe from "stripe";
import { distanceBetween } from "geofire-common";
import { defineSecret } from "firebase-functions/params";

admin.initializeApp();
const db = admin.firestore();

const stripeSecretKey = defineSecret("STRIPE_SECRET");

function getStripe(): Stripe {
  const stripeSecret = stripeSecretKey.value();
  if (!stripeSecret) {
    throw new HttpsError("failed-precondition", "❌ Stripe secret key is not configured");
  }
  return new Stripe(stripeSecret, { apiVersion: "2024-06-20" });
}

export const createConnectAccountIfNeeded = onCall(
  { secrets: [stripeSecretKey] },
  async (request: CallableRequest) => {
    if (!request.auth?.uid) {
      throw new HttpsError("unauthenticated", "🔐 User must be authenticated");
    }
    const userId = request.auth.uid;
    const stripe = getStripe();

    try {
      const userDoc = await db.collection("users").doc(userId).get();
      const userData = userDoc.data();

      if (userData?.stripeConnectAccountId) {
        return { accountId: userData.stripeConnectAccountId, message: "✅ Account already exists" };
      }

      const account = await stripe.accounts.create({
        type: "express",
        country: "US",
        email: userData?.email || undefined,
        capabilities: { card_payments: { requested: true }, transfers: { requested: true } },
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

      return { accountId: account.id, message: "🎉 Connect account created successfully" };
    } catch (error: any) {
      console.error("❌ Error creating Connect account:", error);
      throw new HttpsError("internal", `Failed to create Connect account: ${error.message}`);
    }
  }
);

export const createOnboardingLink = onCall(
  { secrets: [stripeSecretKey] },
  async (request: CallableRequest) => {
    if (!request.auth?.uid) {
      throw new HttpsError("unauthenticated", "🔐 User must be authenticated");
    }
    const userId = request.auth.uid;
    const { refreshUrl, returnUrl } = request.data;

    if (!refreshUrl || !returnUrl) {
      throw new HttpsError("invalid-argument", "⚠️ refreshUrl and returnUrl are required");
    }

    const stripe = getStripe();

    try {
      const userDoc = await db.collection("users").doc(userId).get();
      const userData = userDoc.data();

      if (!userData?.stripeConnectAccountId) {
        throw new HttpsError("failed-precondition", "⚠️ No Connect account.");
      }

      const accountId = userData.stripeConnectAccountId;
      const account = await stripe.accounts.retrieve(accountId);

      if (account.details_submitted && account.charges_enabled) {
        return { message: "✅ Account onboarding already completed.", url: null };
      }

      const accountLink = await stripe.accountLinks.create({
        account: accountId,
        refresh_url: refreshUrl,
        return_url: returnUrl,
        type: "account_onboarding",
      });

      return { url: accountLink.url };
    } catch (error: any) {
      console.error("❌ Error creating onboarding link:", error);
      throw new HttpsError("internal", `Failed to create onboarding link: ${error.message}`);
    }
  }
);

export const getPayoutStatus = onCall(
  { secrets: [stripeSecretKey] },
  async (request: CallableRequest) => {
    if (!request.auth?.uid) {
      throw new HttpsError("unauthenticated", "🔐 User must be authenticated");
    }
    const userId = request.auth.uid;
    const stripe = getStripe();

    try {
      const userDoc = await db.collection("users").doc(userId).get();
      const userData = userDoc.data();

      if (!userData?.stripeConnectAccountId) {
        return {
          chargesEnabled: false,
          payoutsEnabled: false,
          detailsSubmitted: false,
          message: "⚠️ No Connect account found.",
        };
      }

      const accountId = userData.stripeConnectAccountId;
      const account = await stripe.accounts.retrieve(accountId);

      return {
        chargesEnabled: account.charges_enabled,
        payoutsEnabled: account.payouts_enabled,
        detailsSubmitted: account.details_submitted,
        requirements: account.requirements ?? null,
        message: account.payouts_enabled ? "✅ Account ready for payouts." : "🚧 Complete onboarding.",
      };
    } catch (error: any) {
      console.error("❌ Error getting payout status:", error);
      throw new HttpsError("internal", `Failed to get payout status: ${error.message}`);
    }
  }
);

export const createDashboardLoginLink = onCall(
  { secrets: [stripeSecretKey] },
  async (request: CallableRequest) => {
    if (!request.auth?.uid) {
      throw new HttpsError("unauthenticated", "🔐 User must be authenticated");
    }
    const userId = request.auth.uid;
    const stripe = getStripe();

    try {
      const userDoc = await db.collection("users").doc(userId).get();
      const userData = userDoc.data();

      if (!userData?.stripeConnectAccountId) {
        throw new HttpsError("failed-precondition", "⚠️ No Connect account.");
      }

      const accountId = userData.stripeConnectAccountId;
      const loginLink = await stripe.accounts.createLoginLink(accountId);

      return { url: loginLink.url };
    } catch (error: any) {
      console.error("❌ Error creating dashboard login link:", error);
      throw new HttpsError("internal", `Failed to create login link: ${error.message}`);
    }
  }
);

export const saveStripeAccountId = onCall(async (request: CallableRequest) => {
  const uid = request.auth?.uid;
  const stripeAccountId = request.data.stripeAccountId;

  if (!uid) {
    throw new HttpsError("unauthenticated", "User not authenticated");
  }
  if (!stripeAccountId) {
    throw new HttpsError("invalid-argument", "Missing Stripe Account ID");
  }

  const petSitterRef = db.collection("petSitter");
  const snapshot = await petSitterRef.where("user_id", "==", uid).limit(1).get();

  if (snapshot.empty) {
    await petSitterRef.add({
      user_id: uid,
      stripeAccountId: stripeAccountId,
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
      availability: false,
      allowed_species: [],
      district_of_residence: "",
      price_of_pet_day: {},
    });
    return { message: "Created new pet sitter record." };
  } else {
    await snapshot.docs[0].ref.update({
      stripeAccountId: stripeAccountId,
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    });
    return { message: "Updated pet sitter record." };
  }
});

export const createPaymentIntent = onCall(
  { secrets: [stripeSecretKey] },
  async (request: CallableRequest) => {
    const { bookingId, amount, currency = "sar" } = request.data;

    if (!request.auth?.uid) {
      throw new HttpsError("unauthenticated", "User must be logged in");
    }
    if (!bookingId || typeof amount !== "number") {
      throw new HttpsError("invalid-argument", "bookingId and amount are required");
    }

    const stripe = getStripe();

    try {
      const pi = await stripe.paymentIntents.create({
        amount,
        currency,
        automatic_payment_methods: { enabled: true },
        metadata: { bookingId, uid: request.auth.uid },
      });

      return { clientSecret: pi.client_secret, paymentIntentId: pi.id };
    } catch (err: any) {
      console.error("❌ createPaymentIntent error:", err);
      throw new HttpsError("internal", err.message ?? "Stripe error");
    }
  }
);

export const createCheckoutSession = onCall(
  { secrets: [stripeSecretKey] },
  async (request: CallableRequest) => {
    if (!request.auth?.uid) {
      throw new HttpsError("unauthenticated", "User must be logged in");
    }

    const { amountHalalas, currency = "sar", bookingId, userId, customerEmail } = request.data;

    if (!amountHalalas || !bookingId || !userId) {
      throw new HttpsError("invalid-argument", "amountHalalas, bookingId, userId required");
    }

    const stripe = getStripe();

    try {
      const bookingSnap = await db.collection("Boarding_Service").doc(bookingId).get();
      if (!bookingSnap.exists) {
        throw new HttpsError("not-found", "Booking not found");
      }

      const booking = bookingSnap.data() as any;
      const petSitterId = booking?.petSitterId || booking?.pet_sitter_id || booking?.sitterUserId;

      if (!petSitterId) {
        throw new HttpsError("failed-precondition", "petSitterId missing");
      }

      let psSnap = await db.collection("petSitter").doc(petSitterId).get();

      if (!psSnap.exists) {
        const query = await db.collection("petSitter").where("user_id", "==", petSitterId).limit(1).get();
        if (query.empty) {
          throw new HttpsError("not-found", "Pet sitter not found");
        }
        psSnap = query.docs[0];
      }

      const ps = psSnap.data() as any;
      const destinationAccount = ps?.stripeAccountId;

      if (!destinationAccount) {
        throw new HttpsError("failed-precondition", "No Stripe account");
      }

      const applicationFee = 0;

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
      throw new HttpsError("internal", err.message ?? "Stripe error");
    }
  }
);

export const notifyNearbyVolunteers = onCall(async (request: CallableRequest) => {
  const { reportId, latitude, longitude, description } = request.data;

  if (!reportId || !latitude || !longitude) {
    throw new HttpsError("invalid-argument", "reportId, latitude, longitude required");
  }

  try {
    const RADIUS_KM = 10;
    const center: [number, number] = [latitude, longitude];
    const radiusInM = RADIUS_KM * 1000;

    const volunteersSnapshot = await db.collection("users").where("is_volunteer", "==", true).get();

    console.log(`📍 Found ${volunteersSnapshot.size} active volunteers`);

    const notificationPromises: Promise<any>[] = [];
    let notifiedCount = 0;

    for (const doc of volunteersSnapshot.docs) {
      const volunteer = doc.data();

      if (!volunteer.latitude || !volunteer.longitude || !volunteer.fcmToken) {
        console.log(`⚠️ Volunteer ${doc.id} missing location or FCM token`);
        continue;
      }

      const volLocation: [number, number] = [volunteer.latitude, volunteer.longitude];
      const distanceInKm = distanceBetween(volLocation, center);
      const distanceInM = distanceInKm * 1000;

      console.log(`📏 Volunteer ${doc.id} is ${distanceInKm.toFixed(2)} km away`);

      if (distanceInM <= radiusInM) {
        notifiedCount++;

        const shortDesc = description.length > 50 ? description.substring(0, 50) + "..." : description;

        const notificationData = {
          receiverId: doc.id,
          senderId: "system",
          title: "🆘 Injured Pet Nearby",
          body: `An injured pet was reported ${distanceInKm.toFixed(1)} km away: ${shortDesc}`,
          timestamp: admin.firestore.FieldValue.serverTimestamp(),
          isRead: false,
          type: "pet_report",
          reportId: reportId,
          location: new admin.firestore.GeoPoint(latitude, longitude),
        };

        notificationPromises.push(
          db
            .collection("notifications")
            .add(notificationData)
            .then(() => console.log(`✅ Notification saved for ${doc.id}`))
            .catch((error) => console.error(`❌ Failed to save for ${doc.id}:`, error))
        );

const message = {
  notification: {
    title: "🆘 Injured Pet Nearby",
    body: `An injured pet reported ${distanceInKm.toFixed(1)} km away. Tap to view.`,
  },
  data: {
    type: "pet_report",
    reportId: reportId,
    latitude: latitude.toString(),
    longitude: longitude.toString(),
    click_action: "FLUTTER_NOTIFICATION_CLICK",
  },
  token: volunteer.fcmToken,
  android: {
    priority: "high" as const, // ← التعديل هنا
    notification: { sound: "default", channelId: "pet_reports" },
  },
  apns: {
    payload: { aps: { sound: "default", badge: 1 } },
  },
};

        notificationPromises.push(
          admin
            .messaging()
            .send(message)
            .then(() => console.log(`✅ Push sent to ${doc.id}`))
            .catch((error) => console.error(`❌ Failed to send to ${doc.id}:`, error))
        );
      }
    }

    await Promise.all(notificationPromises);

    console.log(`🎉 Successfully notified ${notifiedCount} volunteers`);

    return {
      success: true,
      notifiedCount: notifiedCount,
      totalVolunteers: volunteersSnapshot.size,
      message: `Notified ${notifiedCount} nearby volunteers out of ${volunteersSnapshot.size}`,
    };
  } catch (error: any) {
    console.error("❌ Error notifying volunteers:", error);
    throw new HttpsError("internal", `Failed to notify: ${error.message || "Unknown error"}`);
  }
});

// Scheduled function to automatically remove expired pet reports from the map
export const removeExpiredPetReports = onSchedule(
  {
    schedule: "every 1 hours", // Run every hour
    timeZone: "UTC",
  },
  async (event) => {
    console.log("🔄 Starting scheduled cleanup of expired pet reports...");
    
    try {
      const now = admin.firestore.Timestamp.now();
      const fourteenDaysAgo = new Date(now.toMillis() - 14 * 24 * 60 * 60 * 1000);
      const twentyFourHoursAgo = new Date(now.toMillis() - 24 * 60 * 60 * 1000);
      
      // 1. Find injured pets (NOT rescued) that are older than 14 days from creation
      const injuredPetsQuery = await db
        .collection("pet_reports")
        .where("isActive", "==", true)
        .where("isRescued", "==", false)
        .where("timestamp", "<=", admin.firestore.Timestamp.fromDate(fourteenDaysAgo))
        .get();
      
      console.log(`📋 Found ${injuredPetsQuery.size} injured pets older than 14 days`);
      
      const injuredBatch = db.batch();
      let injuredCount = 0;
      
      injuredPetsQuery.forEach((doc) => {
        injuredBatch.update(doc.ref, {
          isActive: false,
          removedAt: admin.firestore.FieldValue.serverTimestamp(),
          removalReason: "expired_14_days",
        });
        injuredCount++;
      });
      
      if (injuredCount > 0) {
        await injuredBatch.commit();
        console.log(`✅ Deactivated ${injuredCount} injured pets (14+ days old)`);
      }
      
      // 2. Find rescued pets that are older than 24 hours from rescue time
      const rescuedPetsQuery = await db
        .collection("pet_reports")
        .where("isActive", "==", true)
        .where("isRescued", "==", true)
        .get();
      
      let rescuedCount = 0;
      const rescuedBatch = db.batch();
      
      rescuedPetsQuery.forEach((doc) => {
        const data = doc.data();
        const rescuedAt = data.rescuedAt as admin.firestore.Timestamp | undefined;
        
        // Check if rescuedAt exists and is older than 24 hours
        if (rescuedAt && rescuedAt.toMillis() <= twentyFourHoursAgo.getTime()) {
          rescuedBatch.update(doc.ref, {
            isActive: false,
            removedAt: admin.firestore.FieldValue.serverTimestamp(),
            removalReason: "expired_24_hours_rescued",
          });
          rescuedCount++;
        }
      });
      
      if (rescuedCount > 0) {
        await rescuedBatch.commit();
        console.log(`✅ Deactivated ${rescuedCount} rescued pets (24+ hours after rescue)`);
      }
      
      const totalRemoved = injuredCount + rescuedCount;
      console.log(`🎉 Cleanup complete: ${totalRemoved} pet reports removed from map`);
      console.log(`   - Injured pets removed: ${injuredCount}`);
      console.log(`   - Rescued pets removed: ${rescuedCount}`);
    } catch (error: any) {
      console.error("❌ Error in scheduled cleanup:", error);
      throw error;
    }
  }
);