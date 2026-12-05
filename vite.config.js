import { fileURLToPath } from 'node:url';
import { defineConfig } from 'vite';

export default defineConfig({
  build: {
    rolldownOptions: {
      input: {
        home: fileURLToPath(new URL('./index.html', import.meta.url)),
        category: fileURLToPath(new URL('./geografi/index.html', import.meta.url)),
        nameAll: fileURLToPath(new URL('./name-alle/index.html', import.meta.url)),
        nameCountries: fileURLToPath(new URL('./name-alle/lande/index.html', import.meta.url)),
        nameCapitals: fileURLToPath(new URL('./name-alle/hovedstaeder/index.html', import.meta.url)),
      },
    },
  },
});
