Self-hosted font files (not included: this build environment could not download them).
Put these three WOFF2 files in this folder. Same names, nothing else to change:

  manrope-latin-wght-normal.woff2               Manrope, Latin subset, variable weight 200-800
  fraunces-latin-600-normal.woff2               Fraunces, Latin subset, weight 600
  noto-sans-ethiopic-ethiopic-wght-normal.woff2 Noto Sans Ethiopic, Ethiopic subset, variable weight

Get them from the Fontsource packages (npm i @fontsource-variable/manrope @fontsource/fraunces
@fontsource-variable/noto-sans-ethiopic) -- copy the "latin" / "ethiopic" .woff2 files from each
package's files/ folder and rename them to the names above. SIL Open Font License: free to host.
Until they are added, the site uses the device's own fonts (and its built-in Ethiopic font) with no layout errors.
