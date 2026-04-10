import { defineConfig } from 'astro/config';

export default defineConfig({
  server: { host: true, port: 4330 },
  vite: {
    build: { assetsInlineLimit: 0 }
  }
});
