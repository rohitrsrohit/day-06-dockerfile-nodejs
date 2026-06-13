const request = require('supertest');
const app = require('../src/index');

describe('Day 06 — Node.js App API Tests', () => {

  test('GET /health returns healthy status', async () => {
    const res = await request(app).get('/health');
    expect(res.statusCode).toBe(200);
    expect(res.body.status).toBe('healthy');
    expect(res.body.uptime).toBeDefined();
    expect(res.body.timestamp).toBeDefined();
  });

  test('GET /info returns app info', async () => {
    const res = await request(app).get('/info');
    expect(res.statusCode).toBe(200);
    expect(res.body.app).toContain('Day 06');
    expect(res.body.node).toBeDefined();
    expect(res.body.platform).toBeDefined();
  });

  test('GET /api/greet returns default greeting', async () => {
    const res = await request(app).get('/api/greet');
    expect(res.statusCode).toBe(200);
    expect(res.body.message).toContain('Hello');
    expect(res.body.message).toContain('DevOps Engineer');
  });

  test('GET /api/greet?name=Rohit returns personalised greeting', async () => {
    const res = await request(app).get('/api/greet?name=Rohit');
    expect(res.statusCode).toBe(200);
    expect(res.body.message).toContain('Rohit');
  });

  test('GET /unknown returns 404', async () => {
    const res = await request(app).get('/this-route-does-not-exist');
    expect(res.statusCode).toBe(404);
    expect(res.body.error).toBe('Not found');
  });

});
