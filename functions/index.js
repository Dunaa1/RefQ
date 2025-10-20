const functions = require('firebase-functions');
const admin = require('firebase-admin');
const { GoogleGenerativeAI } = require('@google/generative-ai');

// Initialize Firebase Admin
admin.initializeApp();

// Health Check Function
exports.healthCheck = functions.https.onRequest(async (req, res) => {
  // Set CORS headers (allows UptimeRobot to access)
  res.set('Access-Control-Allow-Origin', '*');
  res.set('Access-Control-Allow-Methods', 'GET');
  
  const checks = {};
  let allHealthy = true;
  const startTime = Date.now();

  // 1. Check Firestore
  try {
    await admin.firestore().collection('users').limit(1).get();
    checks.firestore = {
      status: 'healthy',
      message: 'Firestore is accessible'
    };
  } catch (error) {
    checks.firestore = {
      status: 'unhealthy',
      error: error.message
    };
    allHealthy = false;
  }

  // 2. Check Authentication
  try {
    await admin.auth().listUsers(1);
    checks.authentication = {
      status: 'healthy',
      message: 'Authentication is accessible'
    };
  } catch (error) {
    checks.authentication = {
      status: 'unhealthy',
      error: error.message
    };
    allHealthy = false;
  }

  // 3. Check Storage
  try {
    const bucket = admin.storage().bucket();
    await bucket.getFiles({ maxResults: 1 });
    checks.storage = {
      status: 'healthy',
      message: 'Storage is accessible'
    };
  } catch (error) {
    checks.storage = {
      status: 'unhealthy',
      error: error.message
    };
    allHealthy = false;
  }

  // 4. Check Critical Collections
  try {
    const petsSnapshot = await admin.firestore().collection('pets').limit(1).get();
    const petSittersSnapshot = await admin.firestore().collection('petSitter').limit(1).get();
    
    checks.collections = {
      status: 'healthy',
      pets: petsSnapshot.docs.length > 0 ? 'has data' : 'empty',
      petSitters: petSittersSnapshot.docs.length > 0 ? 'has data' : 'empty'
    };
  } catch (error) {
    checks.collections = {
      status: 'unhealthy',
      error: error.message
    };
    allHealthy = false;
  }

  const responseTime = Date.now() - startTime;

  // Return health status
  const response = {
    status: allHealthy ? 'healthy' : 'unhealthy',
    timestamp: new Date().toISOString(),
    responseTime: `${responseTime}ms`,
    services: checks,
    version: '1.0.0'
  };

  // Log the health check (optional, for your records)
  if (!allHealthy) {
    console.error('Health check failed:', response);
    
    // Optionally store failed health checks in Firestore
    try {
      await admin.firestore().collection('health_logs').add({
        ...response,
        timestamp: admin.firestore.FieldValue.serverTimestamp()
      });
    } catch (logError) {
      console.error('Failed to log health check:', logError);
    }
  }

  // Return appropriate status code
  res.status(allHealthy ? 200 : 503).json(response);
});

// Optional: Scheduled Health Check (runs automatically every 5 minutes)
exports.scheduledHealthCheck = functions.pubsub
  .schedule('every 5 minutes')
  .onRun(async (context) => {
    const checks = {};
    let allHealthy = true;

    // Run the same checks
    try {
      await admin.firestore().collection('users').limit(1).get();
      checks.firestore = 'healthy';
    } catch (error) {
      checks.firestore = 'unhealthy';
      allHealthy = false;
    }

    try {
      await admin.auth().listUsers(1);
      checks.authentication = 'healthy';
    } catch (error) {
      checks.authentication = 'unhealthy';
      allHealthy = false;
    }

    try {
      const bucket = admin.storage().bucket();
      await bucket.getFiles({ maxResults: 1 });
      checks.storage = 'healthy';
    } catch (error) {
      checks.storage = 'unhealthy';
      allHealthy = false;
    }

    // Store result in Firestore
    await admin.firestore().collection('uptime_logs').add({
      timestamp: admin.firestore.FieldValue.serverTimestamp(),
      status: allHealthy ? 'up' : 'down',
      services: checks
    });

    // If unhealthy, you could send notifications here
    if (!allHealthy) {
      console.error('Scheduled health check failed:', checks);
      // TODO: Send alert email/notification
    }

    return null;
  });
  // Add this import at the top with your other imports

  // Add this somewhere in your file (after your existing functions)
  exports.validatePetType = functions.https.onCall(async (data, context) => {
    try {
      const petType = data.petType;

      // Basic validation
      if (!petType || petType.trim().length === 0) {
        return { isValid: false, message: 'Pet type cannot be empty.' };
      }

      // Initialize Gemini
      const genAI = new GoogleGenerativeAI(functions.config().gemini.api_key);
      const model = genAI.getGenerativeModel({ model: 'gemini-pro' });

      const prompt = `You are a pet validation expert. Determine if the following text represents a real, legitimate pet animal that people commonly keep as pets.

  Text to validate: "${petType}"

  Rules:
  - Accept: dogs, cats, birds, fish, rabbits, hamsters, guinea pigs, reptiles, and other legitimate pet animals
  - Reject: furniture (table, chair), appliances, random objects, nonsensical text, or anything that is clearly not an animal
  - Be strict but reasonable - exotic pets are acceptable if they are real animals

  Respond with ONLY a JSON object in this exact format:
  {
    "isValid": true or false,
    "reason": "brief explanation"
  }`;

      const result = await model.generateContent(prompt);
      const response = await result.response;
      const text = response.text();

      console.log('Gemini response:', text);

      // Parse the JSON response
      const jsonMatch = text.match(/\{[\s\S]*\}/);
      if (!jsonMatch) {
        throw new Error('Invalid response format from Gemini');
      }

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