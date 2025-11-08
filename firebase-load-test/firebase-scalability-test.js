import http from 'k6/http';
import { check, sleep } from 'k6';

export const options = {
  stages: [
    { duration: '1m', target: 50 },
    { duration: '1m', target: 100 },
    { duration: '2m', target: 200 },
    { duration: '2m', target: 400 },
    { duration: '2m', target: 600 },
    { duration: '1m', target: 0 },
  ],
  thresholds: {
    http_req_failed: ['rate<0.01'],       // Less than 1% errors
    http_req_duration: ['p(95)<1500'],    // 95% requests under 1.5s (adjust as needed)
  },
};

const PROJECT_ID = 'refq-e43ce';
const COLLECTION = 'Adoption_Service';
const URL = `https://firestore.googleapis.com/v1/projects/${PROJECT_ID}/databases/(default)/documents/${COLLECTION}`;

export default function () {
  const payload = JSON.stringify({
    fields: {
      ownerId: { stringValue: `TEST_OWNER_${Math.floor(Math.random() * 10000)}` },
      requesterId: { stringValue: `TEST_REQ_${Math.floor(Math.random() * 10000)}` },
      petId: { stringValue: `PET_${Math.floor(Math.random() * 10000)}` },
      petName: { stringValue: `Pet_${Math.floor(Math.random() * 1000)}` },
      request_status: { stringValue: 'pending' },
      requestedAt: { timestampValue: new Date().toISOString() },
      loadTest: { booleanValue: true },
    },
  });

  const params = {
    headers: { 'Content-Type': 'application/json' },
  };

  const res = http.post(URL, payload, params);

  check(res, {
    'status is 200': (r) => r.status === 200,
  });

  sleep(1);
}
