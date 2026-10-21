# hype-consumables UI

Vue 3 + TypeScript + Pinia + Tailwind 4 (Vite). The output is written to `web/build`, which `fxmanifest.lua` uses as `ui_page`.

```sh
pnpm install
pnpm dev     # browser preview (E, H, Y, N, Q, X, O, I, S, W shortcuts)
pnpm build   # vue-tsc type check + production build
```

Texts come from `../locales/*.json`. In game the selected ox_lib language is used, the preview uses `tr.json`.
