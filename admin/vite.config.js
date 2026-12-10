import { defineConfig, loadEnv } from 'vite';
import react from '@vitejs/plugin-react';
import { handleAi } from './server/ai.js';

/** Serves /api/ai/* from the dev server, so `npm run dev` is all you need. */
function zynAi() {
  return {
    name: 'zyn-ai',
    configureServer(server) {
      server.middlewares.use('/api/ai', handleAi);
    },
    configurePreviewServer(server) {
      server.middlewares.use('/api/ai', handleAi);
    },
  };
}

export default defineConfig(({ mode }) => {
  // Load ANTHROPIC_API_KEY from admin/.env into the server process only
  // (no VITE_ prefix, so it is never bundled into the browser code).
  const env = loadEnv(mode, process.cwd(), 'ANTHROPIC_');
  for (const [k, v] of Object.entries(env)) process.env[k] ??= v;

  return {
    plugins: [react(), zynAi()],
    server: { port: 5174 },
  };
});
