// ------------------------------
// Imports
// ------------------------------
const functions = require('firebase-functions/v1');
const admin = require('firebase-admin');
const { GoogleGenerativeAI } = require('@google/generative-ai');
const vision = require('@google-cloud/vision');

// ------------------------------
// Initialize Firebase Admin SDK
// ------------------------------
admin.initializeApp();
process.env.GOOGLE_APPLICATION_CREDENTIALS = './service-account-key.json';


// ------------------------------
// 1. Health Check Function
// ------------------------------
exports.healthCheck = functions.https.onRequest(async (req, res) => {
  res.set('Access-Control-Allow-Origin', '*');
  res.set('Access-Control-Allow-Methods', 'GET');

  const checks = {};
  let allHealthy = true;
  const startTime = Date.now();

  // Firestore
  try {
    await admin.firestore().collection('users').limit(1).get();
    checks.firestore = { status: 'healthy', message: 'Firestore is accessible' };
  } catch (error) {
    checks.firestore = { status: 'unhealthy', error: error.message };
    allHealthy = false;
  }

  // Authentication
  try {
    await admin.auth().listUsers(1);
    checks.authentication = { status: 'healthy', message: 'Auth is accessible' };
  } catch (error) {
    checks.authentication = { status: 'unhealthy', error: error.message };
    allHealthy = false;
  }

  // Storage
  try {
    const bucket = admin.storage().bucket();
    await bucket.getFiles({ maxResults: 1 });
    checks.storage = { status: 'healthy', message: 'Storage is accessible' };
  } catch (error) {
    checks.storage = { status: 'unhealthy', error: error.message };
    allHealthy = false;
  }

  // Critical Collections
  try {
    const petsSnapshot = await admin.firestore().collection('pets').limit(1).get();
    const petSittersSnapshot = await admin.firestore().collection('petSitter').limit(1).get();
    checks.collections = {
      status: 'healthy',
      pets: petsSnapshot.docs.length > 0 ? 'has data' : 'empty',
      petSitters: petSittersSnapshot.docs.length > 0 ? 'has data' : 'empty'
    };
  } catch (error) {
    checks.collections = { status: 'unhealthy', error: error.message };
    allHealthy = false;
  }

  const responseTime = Date.now() - startTime;

  const response = {
    status: allHealthy ? 'healthy' : 'unhealthy',
    timestamp: new Date().toISOString(),
    responseTime: `${responseTime}ms`,
    services: checks,
    version: '1.0.0'
  };

  if (!allHealthy) {
    console.error('Health check failed:', response);
    try {
      await admin.firestore().collection('health_logs').add({
        ...response,
        timestamp: admin.firestore.FieldValue.serverTimestamp()
      });
    } catch (logError) {
      console.error('Failed to log health check:', logError);
    }
  }

  res.status(allHealthy ? 200 : 503).json(response);
});

// ------------------------------
// 2. Scheduled Health Check
// ------------------------------
exports.scheduledHealthCheck = functions.pubsub
  .schedule('every 5 minutes')
  .onRun(async (context) => {
    const checks = {};
    let allHealthy = true;

    try {
      await admin.firestore().collection('users').limit(1).get();
      checks.firestore = 'healthy';
    } catch {
      checks.firestore = 'unhealthy';
      allHealthy = false;
    }

    try {
      await admin.auth().listUsers(1);
      checks.authentication = 'healthy';
    } catch {
      checks.authentication = 'unhealthy';
      allHealthy = false;
    }

    try {
      const bucket = admin.storage().bucket();
      await bucket.getFiles({ maxResults: 1 });
      checks.storage = 'healthy';
    } catch {
      checks.storage = 'unhealthy';
      allHealthy = false;
    }

    await admin.firestore().collection('uptime_logs').add({
      timestamp: admin.firestore.FieldValue.serverTimestamp(),
      status: allHealthy ? 'up' : 'down',
      services: checks
    });

    if (!allHealthy) {
      console.error('Scheduled health check failed:', checks);
      // TODO: send alert/notification if needed
    }

    return null;
  });

// ------------------------------
// 3. Validate Pet Type (Gemini)
// ------------------------------
exports.validatePetType = functions.https.onCall(async (data, context) => {
  try {
    const petType = data.petType;

    if (!petType || petType.trim().length === 0) {
      return { isValid: false, message: 'Pet type cannot be empty.' };
    }

    const genAI = new GoogleGenerativeAI(functions.config().gemini.api_key);
    const model = genAI.getGenerativeModel({ model: 'gemini-pro' });

    const prompt = `You are a pet validation expert. Determine if the following text represents a real, legitimate pet animal that people commonly keep as pets.

Text to validate: "${petType}"

Rules:
- Accept: dogs, cats, birds, fish, rabbits, hamsters, guinea pigs, reptiles, and other legitimate pet animals
- Reject: furniture (table, chair), appliances, random objects, or anything not an animal
- Exotic but real animals are acceptable

Respond ONLY in this JSON format:
{
  "isValid": true or false,
  "reason": "brief explanation"
}`;

    const result = await model.generateContent(prompt);
    const response = await result.response;
    const text = response.text();
    console.log('Gemini response:', text);

    const jsonMatch = text.match(/\{[\s\S]*\}/);
    if (!jsonMatch) throw new Error('Invalid response format from Gemini');
    const validation = JSON.parse(jsonMatch[0]);

    return {
      isValid: validation.isValid,
      message: validation.isValid
        ? 'Pet type validated successfully.'
        : `Invalid pet type: ${validation.reason}`
    };

  } catch (error) {
    console.error('Gemini validation error:', error);
    return {
      isValid: false,
      message: 'Validation service unavailable. Please try again later.'
    };
  }
});

// ------------------------------
// 4. Validate Pet Image (Vision API)
// ------------------------------
exports.validatePetImage = functions.https.onCall(async (data, context) => {
  try {
    const imageUrl = data.imageUrl;

    if (!imageUrl) {
      throw new functions.https.HttpsError(
        'invalid-argument',
        'Image URL is required.'
      );
    }

    const client = new vision.ImageAnnotatorClient();
    const [result] = await client.labelDetection(imageUrl);
    const labels = result.labelAnnotations.map(label => label.description.toLowerCase());

    const petKeywords = [
      'dog',
      'cat',
      'animal',
      'mammal',
      'puppy',
      'kitten',
      'pet',
      'rabbit',
      'hamster',
      'bird',
      'fish'
    ];

    const isPet = labels.some(label => petKeywords.includes(label));

    return {
      valid: isPet,
      labels,
      message: isPet
        ? 'This image appears to contain a pet.'
        : 'No recognizable pet detected in the image.'
    };

  } catch (error) {
    console.error('Vision API error:', error);
    throw new functions.https.HttpsError(
      'internal',
      'Error validating image. Please try again later.'
    );
  }
});

// ------------------------------
// 5. Notify volunteers when a new injured pet is reported
// ------------------------------
// ------------------------------
// 5. Notify volunteers within 10km when a new injured pet is reported
// ------------------------------
exports.notifyVolunteersOnNewInjuredPet = functions.firestore
  .document("pet_reports/{reportId}")
  .onCreate(async (snap, context) => {

    const data = snap.data();

    // Only notify if status is 'active'
    if (!data.isActive || data.isRescued) {
      console.log(`Skipping notification (status is '${data.status}', not 'active')`);
      return;
    }

    const reportLocation = data.location; // GeoPoint
    const reportLat = reportLocation.latitude;
    const reportLng = reportLocation.longitude;
    const reporterId = data.userId;

    console.log(`🐾 New pet report at: ${reportLat}, ${reportLng}`);

    try {
      // Get all active volunteers
      const volunteersSnapshot = await admin.firestore()
        .collection('users')
        .where('is_volunteer', '==', true)
        .get();

      if (volunteersSnapshot.empty) {
        console.log('No volunteers found');
        return;
      }

      console.log(`Found ${volunteersSnapshot.size} volunteers`);

      const notificationPromises = [];
      let notifiedCount = 0;

      // Check each volunteer's distance
      for (const volunteerDoc of volunteersSnapshot.docs) {
        const volunteer = volunteerDoc.data();
        const volunteerId = volunteerDoc.id;

        // Skip if volunteer doesn't have location
        if (!volunteer.latitude || !volunteer.longitude) {
          console.log(`Volunteer ${volunteerId} has no location`);
          continue;
        }

        // Calculate distance using Haversine formula
        const distance = calculateDistance(
          reportLat,
          reportLng,
          volunteer.latitude,
          volunteer.longitude
        );

        console.log(`Volunteer ${volunteerId} is ${distance.toFixed(2)} km away`);

        // Only notify if within 10km
        if (distance <= 10) {
          notifiedCount++;

          // Create in-app notification in Firestore (using your existing structure)
          const notificationPromise = admin.firestore()
            .collection('notifications')
            .add({
              receiverId: volunteerId,  // Match your existing field name
              senderId: reporterId,     // The person who reported
              type: 'injured_pet',
              title: '🚨 Injured Pet Nearby',
              body: `An injured pet is ${distance.toFixed(1)} km away from you. Help is needed urgently!`,
              reportId: context.params.reportId,
              location: reportLocation,
              distance: distance,
              imageUrl: data.imageUrl || null,
              isRead: false,
              timestamp: admin.firestore.FieldValue.serverTimestamp(),  // Match your field
            });

          notificationPromises.push(notificationPromise);

          // Send FCM push notification if user has FCM token
          if (volunteer.fcmToken) {
            const fcmPromise = admin.messaging().send({
              token: volunteer.fcmToken,
              notification: {
                title: '🚨 Injured Pet Nearby',
                body: `An injured pet is ${distance.toFixed(1)} km away. Tap to help!`,
              },
              data: {
                reportId: context.params.reportId,
                lat: reportLat.toString(),
                lng: reportLng.toString(),
                distance: distance.toString(),
                type: 'injured_pet',
                click_action: 'FLUTTER_NOTIFICATION_CLICK',
              },
              android: {
                priority: 'high',
                notification: {
                  channelId: 'injured_pets',
                  priority: 'high',
                  sound: 'default',
                  clickAction: 'FLUTTER_NOTIFICATION_CLICK',
                },
              },
              apns: {
                payload: {
                  aps: {
                    sound: 'default',
                    badge: 1,
                    category: 'INJURED_PET',
                  },
                },
              },
            }).catch(error => {
              console.error(`Failed to send FCM to ${volunteerId}:`, error);
            });

            notificationPromises.push(fcmPromise);
          }
        }
      }

      await Promise.all(notificationPromises);
      console.log(`✅ Notified ${notifiedCount} volunteers within 10km`);

    } catch (error) {
      console.error("❌ Error sending notifications:", error);
    }
  });

// Helper function: Calculate distance between two points (Haversine formula)
function calculateDistance(lat1, lon1, lat2, lon2) {
  const R = 6371; // Earth's radius in kilometers
  const dLat = toRadians(lat2 - lat1);
  const dLon = toRadians(lon2 - lon1);

  const a =
    Math.sin(dLat / 2) * Math.sin(dLat / 2) +
    Math.cos(toRadians(lat1)) * Math.cos(toRadians(lat2)) *
    Math.sin(dLon / 2) * Math.sin(dLon / 2);

  const c = 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a));
  const distance = R * c;

  return distance;
}

function toRadians(degrees) {
  return degrees * (Math.PI / 180);
}