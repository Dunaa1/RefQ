import http from 'k6/http';
import { sleep, check } from 'k6';

// 1️⃣ Configure the test stages (how many virtual users and for how long)
export const options = {
  stages: [
    { duration: '30s', target: 50 },   // ramp up to 50 users
    { duration: '1m', target: 200 },   // hold at 200 users
    { duration: '1m', target: 500 },   // push to 500 users
    { duration: '30s', target: 0 },    // ramp down
  ],
  thresholds: {
    http_req_duration: ['p(95)<800'],  // 95% of requests under 800 ms
    http_req_failed: ['rate<0.01'],    // less than 1 % errors
  },
};

// 2️⃣ The function each virtual user will run
export default function () {
  const url = 'https://us-central1-refq-e43ce.cloudfunctions.net/validatePetImage';
  const payload = JSON.stringify({
    petId: 'PET123',
    injuryType: 'fracture',
    reporter: 'testUser',
  });

  const params = { headers: { 'Content-Type': 'application/json' } };

  const res = http.post(url, payload, params);

  check(res, {
    'status is 200': (r) => r.status === 200,
  });

  sleep(1); // short pause between user actions
}
