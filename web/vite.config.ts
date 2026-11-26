import { defineConfig } from 'vite'
import react from '@vitejs/plugin-react'

// The tape textures are served to the browser preview only; in game the picker loads them from textures/.
export default defineConfig({
  base: './',
  publicDir: '../textures',
  build: { copyPublicDir: false },
  plugins: [react()],
})
