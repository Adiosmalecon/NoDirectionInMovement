import { defineConfig } from "vite";
import react from "@vitejs/plugin-react";

// For a project site (https://<user>.github.io/<repo>/), set base to "/<repo>/".
// For a user site (https://<user>.github.io/), keep base as "/".
export default defineConfig({
  plugins: [react()],
  base: "/NoDirectionInMovement/",
});
