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
// Replace your validatePetType function with this improved version:

exports.validatePetType = functions.https.onCall(async (data, context) => {
  try {
    const petType = data.petType;

    if (!petType || petType.trim().length === 0) {
      return { isValid: false, message: 'Pet type cannot be empty.' };
    }

    const trimmedPetType = petType.trim();

    // ==================================================
    // STEP 1: Pre-validate common animals (no AI needed)
    // ==================================================
    const commonPets = [
      'dog', 'cat', 'bird', 'fish', 'rabbit', 'hamster', 'guinea pig',
      'turtle', 'snake', 'lizard', 'parrot', 'canary', 'budgie',
      'ferret', 'chinchilla', 'rat', 'mouse', 'gerbil', 'hedgehog',
      'chicken', 'duck', 'goose', 'pig', 'goat', 'sheep', 'horse',
      'pony', 'donkey', 'cow', 'iguana', 'gecko', 'chameleon',
      'tarantula', 'hermit crab', 'frog', 'toad', 'salamander',
      'goldfish', 'betta', 'guppy', 'tetra', 'koi',
      // Add Australian animals
      'koala', 'kangaroo', 'wallaby', 'wombat', 'possum',
      'sugar glider', 'cockatoo', 'galah', 'budgerigar',
      // Add more exotic but real pets
      'bearded dragon', 'ball python', 'corn snake', 'axolotl',
      'macaw', 'cockatiel', 'lovebird', 'conure', 'african grey',
      'miniature pig', 'pygmy goat', 'alpaca', 'llama'
    ];

    if (commonPets.includes(trimmedPetType.toLowerCase())) {
      console.log(`✅ ${trimmedPetType} is a pre-approved animal`);
      return {
        isValid: true,
        message: 'Pet type validated successfully.'
      };
    }

    // ==================================================
    // STEP 2: Check for obvious non-animals
    // ==================================================
    const definitelyNotAnimals = [
      'table', 'chair', 'desk', 'sofa', 'couch', 'bed',
      'car', 'truck', 'bike', 'motorcycle', 'vehicle',
      'phone', 'computer', 'laptop', 'tablet', 'screen',
      'book', 'pen', 'pencil', 'paper', 'notebook',
      'house', 'building', 'door', 'window', 'wall',
      'tv', 'television', 'monitor', 'keyboard', 'mouse',
      'cup', 'plate', 'bowl', 'spoon', 'fork', 'knife',
      'shoe', 'shirt', 'pants', 'hat', 'jacket',
      'rock', 'stone', 'metal', 'plastic', 'wood',
      'human', 'person', 'man', 'woman', 'child', 'baby'
    ];

    if (definitelyNotAnimals.includes(trimmedPetType.toLowerCase())) {
      console.log(`❌ ${trimmedPetType} is clearly not an animal`);
      return {
        isValid: false,
        message: 'Please enter a valid animal type, not an object or person.'
      };
    }

    // ==================================================
    // STEP 3: Use AI for ambiguous cases
    // ==================================================
    console.log(`🤖 Using AI to validate: ${trimmedPetType}`);

    const genAI = new GoogleGenerativeAI(functions.config().gemini.api_key);
    const model = genAI.getGenerativeModel({ model: 'gemini-pro' });

    const prompt = `You are an animal classification expert. Your job is to determine if the given text is a REAL ANIMAL that exists in nature or could reasonably be kept as a pet.

Text to validate: "${trimmedPetType}"

IMPORTANT RULES:
✅ ACCEPT these as VALID:
- ALL real animals (wild or domestic): dogs, cats, birds, fish, reptiles, amphibians, insects, mammals
- Exotic animals: koalas, kangaroos, wallabies, fennec foxes, capybaras, sloths
- Farm animals: chickens, goats, pigs, horses, cows, sheep
- Unusual pets: tarantulas, snakes, lizards, frogs, hedgehogs, sugar gliders
- Aquatic animals: goldfish, betta fish, turtles, axolotls, jellyfish
- Any animal species that actually exists in real life
- Scientific names or common names of real animals

❌ REJECT these as INVALID:
- Furniture: table, chair, desk, sofa
- Electronics: phone, computer, laptop, TV
- Household items: cup, plate, book, pen
- Vehicles: car, bike, truck
- Humans or human-related: person, man, woman, child
- Fictional creatures: dragon, unicorn, phoenix, pokemon
- Random nonsense words: asdfgh, 123xyz, qwerty
- Generic objects that are clearly not living animals

IF YOU ARE UNSURE: Accept it as valid if it could reasonably be a real animal name.

Respond ONLY in this exact JSON format (no markdown, no extra text):
{
  "isValid": true,
  "reason": "This is a real animal species"
}

OR

{
  "isValid": false,
  "reason": "This is not an animal, it's a [category]"
}`;

    const result = await model.generateContent(prompt);
    const response = await result.response;
    const text = response.text();
    console.log('🤖 Gemini raw response:', text);

    // Parse JSON from response (handle markdown if present)
    let jsonText = text.trim();

    // Remove markdown code blocks if present
    jsonText = jsonText.replace(/```json\n?/g, '').replace(/```\n?/g, '');

    // Extract JSON object
    const jsonMatch = jsonText.match(/\{[\s\S]*\}/);
    if (!jsonMatch) {
      console.error('❌ Could not parse JSON from Gemini response');
      // Default to accepting if AI fails to respond properly
      return {
        isValid: true,
        message: 'Pet type accepted (AI service unavailable).'
      };
    }

    const validation = JSON.parse(jsonMatch[0]);
    console.log('📊 Parsed validation:', validation);

    return {
      isValid: validation.isValid === true,
      message: validation.isValid
        ? 'Pet type validated successfully.'
        : `Invalid: ${validation.reason || 'Not recognized as a valid animal type.'}`
    };

  } catch (error) {
    console.error('❌ Gemini validation error:', error);
    console.error('Stack trace:', error.stack);

    // IMPORTANT: Don't block users if AI fails
    // Default to accepting the input
    return {
      isValid: true,
      message: 'Pet type accepted (validation service temporarily unavailable).'
    };
  }
});
// ------------------------------
// 4. Validate Pet Image (Vision API)
// ------------------------------
// ------------------------------
// 4. Enhanced Pet Image Validation with ML-based Detection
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

    // Use multiple Vision API features for comprehensive analysis
    const [result] = await client.annotateImage({
      image: { source: { imageUri: imageUrl } },
      features: [
        { type: 'LABEL_DETECTION', maxResults: 20 },
        { type: 'OBJECT_LOCALIZATION', maxResults: 10 },
        { type: 'IMAGE_PROPERTIES' },
        { type: 'WEB_DETECTION' }, // Detects similar images on the web
        { type: 'SAFE_SEARCH_DETECTION' } // Additional context
      ]
    });

    const labels = result.labelAnnotations?.map(label => ({
      description: label.description.toLowerCase(),
      score: label.score,
      topicality: label.topicality
    })) || [];

    const objects = result.localizedObjectAnnotations?.map(obj => ({
      name: obj.name.toLowerCase(),
      score: obj.score
    })) || [];

    const webDetection = result.webDetection;

    // ============================================
    // SMART DETECTION: Use Vision API's Built-in Intelligence
    // ============================================

    // 1. Check Web Detection for context clues
    const webEntities = webDetection?.webEntities?.map(entity =>
      entity.description?.toLowerCase()
    ).filter(Boolean) || [];

    const bestGuessLabels = webDetection?.bestGuessLabels?.map(label =>
      label.label?.toLowerCase()
    ).filter(Boolean) || [];

    // 2. Analyze label confidence and topicality scores
    // Real animals typically have high-confidence biological labels
    const biologicalLabels = labels.filter(label => {
      const isBiological =
        label.description.includes('animal') ||
        label.description.includes('mammal') ||
        label.description.includes('vertebrate') ||
        label.description.includes('wildlife') ||
        label.description.includes('fauna') ||
        label.description.includes('organism') ||
        label.description.includes('carnivore') ||
        label.description.includes('herbivore');

      return isBiological && label.score > 0.65;
    });

    // 3. Check for product/toy indicators using Vision API intelligence
    const isProductImage = labels.some(label =>
      (label.description.includes('product') ||
       label.description.includes('toy')) &&
      label.score > 0.75
    );

    const hasTextileIndicators = labels.some(label =>
      (label.description.includes('textile') ||
       label.description.includes('plush') ||
       label.description.includes('stuffed')) &&
      label.score > 0.7
    );

    const hasArtIndicators = labels.some(label =>
      (label.description.includes('art') ||
       label.description.includes('drawing') ||
       label.description.includes('illustration') ||
       label.description.includes('cartoon') ||
       label.description.includes('animated')) &&
      label.score > 0.6
    );

    const hasSculptureIndicators = labels.some(label =>
      (label.description.includes('sculpture') ||
       label.description.includes('statue') ||
       label.description.includes('figurine')) &&
      label.score > 0.65
    );

    // 4. Check for live animal physical features with high confidence
    const physicalFeatures = [
      'fur', 'feather', 'scale', 'skin', 'whisker',
      'eye', 'nose', 'ear', 'snout', 'beak', 'wing',
      'paw', 'claw', 'tail', 'hoof', 'horn'
    ];

    const detectedPhysicalFeatures = labels.filter(label =>
      physicalFeatures.some(feature => label.description.includes(feature)) &&
      label.score > 0.6
    );

    // 5. Check if objects detected are actual animals (not toys)
    const animalObjects = objects.filter(obj => {
      const animalTypes = [
        'dog', 'cat', 'bird', 'fish', 'rabbit', 'hamster',
        'animal', 'pet', 'reptile', 'amphibian'
      ];
      return animalTypes.some(type => obj.name.includes(type)) && obj.score > 0.6;
    });

    // 6. Use web entities to understand context
    const toyRelatedEntities = webEntities.filter(entity =>
      entity.includes('toy') ||
      entity.includes('plush') ||
      entity.includes('stuffed animal')
    );

    // ============================================
    // INTELLIGENT DECISION LOGIC
    // ============================================

    // Strong indicators of artificial/fake images
    const artificialScore = (
      (isProductImage ? 25 : 0) +
      (hasTextileIndicators ? 30 : 0) +
      (hasArtIndicators ? 25 : 0) +
      (hasSculptureIndicators ? 30 : 0) +
      (toyRelatedEntities.length > 0 ? 20 : 0)
    );

    // Strong indicators of real animals
    const realAnimalScore = (
      (biologicalLabels.length * 15) +
      (detectedPhysicalFeatures.length * 10) +
      (animalObjects.length * 20)
    );

    // Additional checks for photo quality
    const imageProperties = result.imagePropertiesAnnotation;
    const dominantColors = imageProperties?.dominantColors?.colors || [];

    // Real animal photos typically have natural color variations
    const hasNaturalColors = dominantColors.length > 3;

    // ============================================
    // FINAL VALIDATION
    // ============================================

    const isArtificial = artificialScore > 40;
    const isRealAnimal = realAnimalScore > 30 && !isArtificial;
    const hasStrongAnimalEvidence = animalObjects.length > 0 || biologicalLabels.length > 1;

    let validationResult = {
      valid: false,
      confidence: 0,
      labels: labels.map(l => l.description),
      objects: objects.map(o => o.name),
      detectedFeatures: detectedPhysicalFeatures.map(f => f.description),
      webContext: bestGuessLabels,
      message: ''
    };

    if (isArtificial) {
      validationResult.message = 'Image appears to be a toy, statue, or artificial representation. Please upload a photo of a real, live animal.';
      validationResult.reason = 'artificial_detected';
    } else if (!hasStrongAnimalEvidence) {
      validationResult.message = 'No clear animal detected in the image. Please upload a photo that clearly shows an animal.';
      validationResult.reason = 'no_animal_detected';
    } else if (isRealAnimal && hasNaturalColors) {
      validationResult.valid = true;
      validationResult.confidence = Math.min(realAnimalScore / 100, 0.99);
      validationResult.message = 'Valid animal image detected.';
      validationResult.reason = 'live_animal_confirmed';
    } else {
      validationResult.message = 'Image quality unclear or animal not clearly visible. Please upload a clearer photo.';
      validationResult.reason = 'unclear_image';
    }

    // Log for debugging and improvement
    console.log('Validation Analysis:', {
      artificialScore,
      realAnimalScore,
      biologicalLabels: biologicalLabels.length,
      physicalFeatures: detectedPhysicalFeatures.length,
      animalObjects: animalObjects.length,
      result: validationResult.valid
    });

    return validationResult;

  } catch (error) {
    console.error('Vision API error:', error);
    throw new functions.https.HttpsError(
      'internal',
      'Error validating image. Please try again later.'
    );
  }
});

// ------------------------------
// Optional: Update Keywords from Firestore (Admin Control)
// ------------------------------
exports.updateValidationConfig = functions.https.onCall(async (data, context) => {
  // Check if user is admin
  if (!context.auth || !context.auth.token.admin) {
    throw new functions.https.HttpsError(
      'permission-denied',
      'Only admins can update validation configuration.'
    );
  }

  try {
    const { artificialKeywords, animalKeywords } = data;

    await admin.firestore().collection('config').doc('imageValidation').set({
      artificialKeywords: artificialKeywords || [],
      animalKeywords: animalKeywords || [],
      updatedAt: admin.firestore.FieldValue.serverTimestamp()
    }, { merge: true });

    return { success: true, message: 'Validation config updated successfully.' };
  } catch (error) {
    console.error('Error updating config:', error);
    throw new functions.https.HttpsError('internal', 'Failed to update configuration.');
  }
});

// ------------------------------
// Optional: Batch Validation
// ------------------------------
exports.validateMultiplePetImages = functions.https.onCall(async (data, context) => {
  try {
    const imageUrls = data.imageUrls;

    if (!imageUrls || !Array.isArray(imageUrls) || imageUrls.length === 0) {
      throw new functions.https.HttpsError(
        'invalid-argument',
        'Array of image URLs is required.'
      );
    }

    if (imageUrls.length > 5) {
      throw new functions.https.HttpsError(
        'invalid-argument',
        'Maximum 5 images can be validated at once.'
      );
    }

    const validationResults = await Promise.all(
      imageUrls.map(async (url) => {
        try {
          const result = await exports.validatePetImage.run({ imageUrl: url }, context);
          return { url, ...result };
        } catch (error) {
          return {
            url,
            valid: false,
            error: error.message
          };
        }
      })
    );

    const allValid = validationResults.every(result => result.valid);

    return {
      allValid,
      results: validationResults,
      validCount: validationResults.filter(r => r.valid).length,
      totalCount: validationResults.length
    };

  } catch (error) {
    console.error('Batch validation error:', error);
    throw new functions.https.HttpsError(
      'internal',
      'Error validating images. Please try again later.'
    );
  }
});
// ------------------------------
// 5. Notify volunteers within 10km when a new injured pet is reported
// ------------------------------
exports.notifyVolunteersOnNewInjuredPet = functions.firestore
  .document("pet_reports/{reportId}")
  .onCreate(async (snap, context) => {

    const data = snap.data();

    // Only notify if status is 'active'
    if (!data.isActive || data.isRescued)
    {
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

        if (volunteerId === reporterId) {
            console.log(`Skipping reporter ${volunteerId} - they reported this pet`);
            continue;
          }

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
const { onSchedule } = require("firebase-functions/v2/scheduler");
const { onCall, HttpsError } = require("firebase-functions/v2/https");

// Make sure admin is initialized (usually done at top of index.js)
// admin.initializeApp();

const db = admin.firestore();

// Scheduled function to automatically remove expired pet reports from the map
exports.removeExpiredPetReports = onSchedule(
  {
    schedule: "every 1 hours", // Run every hour
    timeZone: "Asia/Riyadh", // Riyadh timezone (GMT+3)
    timeoutSeconds: 300, // 5 minutes timeout
    memory: "256MiB",
  },
  async (event) => {
    console.log("🔄 Starting scheduled cleanup of expired pet reports...");
    console.log(`⏰ Current time: ${new Date().toISOString()}`);

    try {
      const now = admin.firestore.Timestamp.now();
      const fourteenDaysAgo = admin.firestore.Timestamp.fromDate(
        new Date(now.toMillis() - 14 * 24 * 60 * 60 * 1000)
      );
      const twentyFourHoursAgo = admin.firestore.Timestamp.fromDate(
        new Date(now.toMillis() - 2 * 60 * 1000)
      );

      console.log(`📅 14 days ago: ${fourteenDaysAgo.toDate().toISOString()}`);
      console.log(`📅 24 hours ago: ${twentyFourHoursAgo.toDate().toISOString()}`);

      // =================================================================
      // PART 1: Remove injured pets (NOT rescued) older than 14 days
      // =================================================================
      console.log("\n--- Part 1: Checking injured pets (14+ days old) ---");

      const injuredPetsQuery = await db
        .collection("pet_reports")
        .where("isRescued", "==", false)
        .get();

      console.log(`📋 Total active injured pets found: ${injuredPetsQuery.size}`);

      const injuredBatch = db.batch();
      let injuredCount = 0;

      injuredPetsQuery.forEach((doc) => {
        const data = doc.data();
        const timestamp = data.timestamp;

        // Manual filtering - check if older than 14 days
        if (timestamp && timestamp.toMillis() <= fourteenDaysAgo.toMillis()) {
          console.log(`🗑️ Removing injured pet ${doc.id} (created: ${timestamp.toDate().toISOString()})`);

          injuredBatch.update(doc.ref, {
            isActive: false,
            removedAt: admin.firestore.FieldValue.serverTimestamp(),
            removalReason: "expired_14_days",
          });
          injuredCount++;
        }
      });

      if (injuredCount > 0) {
        await injuredBatch.commit();
        console.log(`✅ Successfully deactivated ${injuredCount} injured pets (14+ days old)`);
      } else {
        console.log(`ℹ️ No injured pets need removal (14+ days check)`);
      }

      // =================================================================
      // PART 2: Remove rescued pets older than 24 hours from rescue time
      // =================================================================
      console.log("\n--- Part 2: Checking rescued pets (24+ hours after rescue) ---");

      const rescuedPetsQuery = await db
        .collection("pet_reports")
        .where("isRescued", "==", true)
        .get();

      console.log(`📋 Total active rescued pets found: ${rescuedPetsQuery.size}`);

      let rescuedCount = 0;
      const rescuedBatch = db.batch();

      rescuedPetsQuery.forEach((doc) => {
        const data = doc.data();
        const rescuedAt = data.rescuedAt;

        // Check if rescuedAt exists and is older than 24 hours
        if (rescuedAt && rescuedAt.toMillis() <= twentyFourHoursAgo.toMillis()) {
          console.log(`🗑️ Removing rescued pet ${doc.id} (rescued: ${rescuedAt.toDate().toISOString()})`);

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
        console.log(`✅ Successfully deactivated ${rescuedCount} rescued pets (24+ hours after rescue)`);
      } else {
        console.log(`ℹ️ No rescued pets need removal (24+ hours check)`);
      }

      // =================================================================
      // Summary
      // =================================================================
      const totalRemoved = injuredCount + rescuedCount;
      console.log("\n" + "=".repeat(60));
      console.log(`🎉 Cleanup complete!`);
      console.log(`   Total pets removed: ${totalRemoved}`);
      console.log(`   - Injured pets (14+ days): ${injuredCount}`);
      console.log(`   - Rescued pets (24+ hours): ${rescuedCount}`);
      console.log("=".repeat(60));

      return {
        success: true,
        timestamp: new Date().toISOString(),
        removed: {
          total: totalRemoved,
          injured: injuredCount,
          rescued: rescuedCount,
        },
      };

    } catch (error) {
      console.error("❌ Error in scheduled cleanup:", error);
      console.error("Stack trace:", error.stack);
      throw error;
    }
  }
);

// Optional: Manual trigger function for testing
exports.manualCleanupPetReports = onCall(async (request) => {
  // Only allow authenticated users
  if (!request.auth || !request.auth.uid) {
    throw new HttpsError("unauthenticated", "User must be authenticated");
  }

  console.log(`🔧 Manual cleanup triggered by user: ${request.auth.uid}`);

  try {
    const now = admin.firestore.Timestamp.now();
    const fourteenDaysAgo = admin.firestore.Timestamp.fromDate(
      new Date(now.toMillis() - 14 * 24 * 60 * 60 * 1000)
    );
    const twentyFourHoursAgo = admin.firestore.Timestamp.fromDate(
      new Date(now.toMillis() -2 * 60 * 1000)
    );

    // Part 1: Injured pets
    const injuredPetsQuery = await db
      .collection("pet_reports")
      .where("isRescued", "==", false)
      .get();

    const injuredBatch = db.batch();
    let injuredCount = 0;

    injuredPetsQuery.forEach((doc) => {
      const data = doc.data();
      const timestamp = data.timestamp;

      if (timestamp && timestamp.toMillis() <= fourteenDaysAgo.toMillis()) {
        injuredBatch.update(doc.ref, {
          isActive: false,
          removedAt: admin.firestore.FieldValue.serverTimestamp(),
          removalReason: "manual_cleanup_14_days",
        });
        injuredCount++;
      }
    });

    if (injuredCount > 0) {
      await injuredBatch.commit();
    }

    // Part 2: Rescued pets
    const rescuedPetsQuery = await db
      .collection("pet_reports")
      .where("isRescued", "==", true)
      .get();

    let rescuedCount = 0;
    const rescuedBatch = db.batch();

    rescuedPetsQuery.forEach((doc) => {
      const data = doc.data();
      const rescuedAt = data.rescuedAt;

      if (rescuedAt && rescuedAt.toMillis() <= twentyFourHoursAgo.toMillis()) {
        rescuedBatch.update(doc.ref, {
          isActive: false,
          removedAt: admin.firestore.FieldValue.serverTimestamp(),
          removalReason: "manual_cleanup_24_hours_rescued",
        });
        rescuedCount++;
      }
    });

    if (rescuedCount > 0) {
      await rescuedBatch.commit();
    }

    return {
      success: true,
      removed: {
        total: injuredCount + rescuedCount,
        injured: injuredCount,
        rescued: rescuedCount,
      },
      message: `✅ Manually removed ${injuredCount + rescuedCount} pet reports`,
    };

  } catch (error) {
    console.error("❌ Error in manual cleanup:", error);
    throw new HttpsError("internal", `Cleanup failed: ${error.message}`);
  }
});