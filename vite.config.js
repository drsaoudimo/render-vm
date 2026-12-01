import { defineConfig } from "vite";

// Relative base so the built site works whether it is served from a domain
// root, a sub-path, or uploaded via Netlify Drop (drag & drop of dist/).
export default defineConfig({
  base: "./",
  build: {
    outDir: "dist",
    emptyOutDir: true,
  },
});
