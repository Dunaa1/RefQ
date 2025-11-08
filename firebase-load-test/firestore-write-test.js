import http from 'k6/http';
import { sleep, check } from 'k6';

// 1️⃣ Test configuration
export const options = {
  stages: [
    { duration: '20s', target: 50 },   // ramp up
    { duration: '1m', target: 200 },   // hold
    { duration: '30s', target: 0 },    // ramp down
  ],
  thresholds: {
    http_req_duration: ['p(95)<1000'], // 95% under 1s
    http_req_failed: ['rate<0.01'],    // <1% failures
  },
};

// 2️⃣ Firestore REST API endpoint
const PROJECT_ID = 'refq-e43ce'; // change if different
const COLLECTION = 'Adoption_Service';
const FIRESTORE_URL = `https://firestore.googleapis.com/v1/projects/${PROJECT_ID}/databases/(default)/documents/${COLLECTION}`;

// 3️⃣ The function each virtual user runs
export default function () {
  const payload = JSON.stringify({
    fields: {
      ownerId: { stringValue: `TEST_OWNER_${Math.floor(Math.random() * 10000)}` },
      requesterId: { stringValue: `TEST_REQ_${Math.floor(Math.random() * 10000)}` },
      petId: { stringValue: `PET_${Math.floor(Math.random() * 10000)}` },
      petName: { stringValue: `Pet_${Math.floor(Math.random() * 1000)}` },
      request_status: { stringValue: 'pending' },
      requestedAt: { timestampValue: new Date().toISOString() },
      loadTest: { booleanValue: true }, // flag for cleanup
    },
  });

  const params = {
    headers: {
      'Content-Type': 'application/json',
    },
  };

  const res = http.post(FIRESTORE_URL, payload, params);

  check(res, {
    'status is 200': (r) => r.status === 200,
  });

  sleep(1);
}
