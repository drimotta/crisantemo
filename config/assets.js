import * as assets from "hanami-assets";
import tailwindPlugin from "esbuild-plugin-tailwindcss";

// Assets are managed by esbuild (https://esbuild.github.io).
//
// Tailwind CSS runs as an esbuild plugin: `@import "tailwindcss"` in
// app/assets/css/app.css is expanded at build time, scanning the templates
// for the classes they use.

await assets.run({
  esbuildOptionsFn: (args, esbuildOptions) => {
    esbuildOptions.plugins = [...(esbuildOptions.plugins || []), tailwindPlugin()];
    return esbuildOptions;
  },
});
