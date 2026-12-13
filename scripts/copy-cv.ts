// Post-render: copy the rendered CV PDF to files/CV.pdf, so the old URL keeps working.
const out = Deno.env.get("QUARTO_PROJECT_OUTPUT_DIR") ?? "_site";
const src = `${out}/cv.pdf`;
try {
  await Deno.stat(src);
} catch {
  console.log("copy-cv: no cv.pdf in this render; skipping.");
  Deno.exit(0);
}
await Deno.mkdir(`${out}/files`, { recursive: true });
await Deno.copyFile(src, `${out}/files/CV.pdf`);
console.log("copy-cv: copied cv.pdf to files/CV.pdf");
