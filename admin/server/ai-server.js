// Standalone AI server for a production build (`npm run build` serves only
// static files). Put it behind the same host as the admin so /api/ai/* reaches it.
// Run:  npm run ai   (reads admin/.env)
import http from 'node:http';
import { handleAi } from './ai.js';

const port = Number(process.env.AI_PORT) || 8787;

http
  .createServer((req, res) => {
    if (req.url?.startsWith('/api/ai/')) return handleAi(req, res);
    res.statusCode = 404;
    res.end();
  })
  .listen(port, () => console.log(`ZYN AI server on http://localhost:${port}/api/ai`));
