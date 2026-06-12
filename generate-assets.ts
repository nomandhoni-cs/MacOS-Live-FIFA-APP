import sharp from "sharp";
import { mkdir, rm } from "fs/promises";
import { execSync } from "child_process";
import { join } from "path";

const OUTPUT = "build/assets";
const ICONSET_DIR = "BTV HD Live/Assets.xcassets/AppIcon.appiconset";
const APP_NAME = "BTV HD Live";

async function generateAppIcon(): Promise<string> {
  console.log("🎨 Generating app icon...");

  const size = 1024;
  const svg = `<svg width="${size}" height="${size}" xmlns="http://www.w3.org/2000/svg">
    <defs>
      <linearGradient id="bg" x1="0%" y1="0%" x2="100%" y2="100%">
        <stop offset="0%" stop-color="#0a0a0f"/>
        <stop offset="100%" stop-color="#111118"/>
      </linearGradient>
      <linearGradient id="accent" x1="0%" y1="0%" x2="100%" y2="100%">
        <stop offset="0%" stop-color="#4DA6FF"/>
        <stop offset="100%" stop-color="#6C5CE7"/>
      </linearGradient>
      <linearGradient id="glow" x1="50%" y1="0%" x2="50%" y2="100%">
        <stop offset="0%" stop-color="#4DA6FF" stop-opacity="0.3"/>
        <stop offset="100%" stop-color="#4DA6FF" stop-opacity="0"/>
      </linearGradient>
    </defs>
    <rect width="${size}" height="${size}" rx="220" fill="url(#bg)"/>
    <circle cx="512" cy="380" r="320" fill="url(#glow)" opacity="0.4"/>
    <rect x="280" y="260" width="464" height="320" rx="40" fill="none" stroke="url(#accent)" stroke-width="8" opacity="0.6"/>
    <rect x="300" y="280" width="424" height="280" rx="30" fill="none" stroke="white" stroke-width="2" opacity="0.08"/>
    <circle cx="512" cy="420" r="24" fill="#4DA6FF" opacity="0.9"/>
    <polygon points="502,408 530,420 502,432" fill="white" opacity="0.95"/>
    <line x1="280" y1="620" x2="744" y2="620" stroke="url(#accent)" stroke-width="4" opacity="0.3"/>
    <text x="512" y="740" text-anchor="middle" font-family="SF Pro Display, Helvetica, Arial" font-size="72" font-weight="700" fill="white" opacity="0.9">BTV</text>
    <text x="512" y="810" text-anchor="middle" font-family="SF Pro Display, Helvetica, Arial" font-size="36" font-weight="500" fill="white" opacity="0.35">HD LIVE</text>
  </svg>`;

  const iconPng1024 = join(OUTPUT, "app-icon-1024.png");
  await sharp(Buffer.from(svg)).resize(1024, 1024).png().toFile(iconPng1024);

  const sizes: [number, string][] = [
    [16, "icon_16x16.png"],
    [32, "icon_16x16@2x.png"],
    [32, "icon_32x32.png"],
    [64, "icon_32x32@2x.png"],
    [128, "icon_128x128.png"],
    [256, "icon_128x128@2x.png"],
    [256, "icon_256x256.png"],
    [512, "icon_256x256@2x.png"],
    [512, "icon_512x512.png"],
    [1024, "icon_512x512@2x.png"],
  ];

  await mkdir(ICONSET_DIR, { recursive: true });

  for (const [px, filename] of sizes) {
    const outPath = join(ICONSET_DIR, filename);
    await sharp(iconPng1024).resize(px, px).png().toFile(outPath);
  }

  const contentsJson = {
    images: sizes.map(([, filename]) => ({
      filename,
      idiom: "mac",
      scale: filename.includes("@2x") ? "2x" : "1x",
      size: filename.replace("@2x.png", ".png").replace("icon_", "").replace(".png", ""),
    })),
    info: { author: "xcode", version: 1 },
  };

  const { writeFile } = await import("fs/promises");
  await writeFile(join(ICONSET_DIR, "Contents.json"), JSON.stringify(contentsJson, null, 2));

  console.log("   ✅ AppIcon PNGs generated in asset catalog");
  return iconPng1024;
}

async function generateDMGBackground(appIconPath: string): Promise<void> {
  console.log("🎨 Generating DMG background...");

  const width = 660;
  const height = 400;
  const appIconBuf = await sharp(appIconPath).resize(160, 160).png().toBuffer();

  const appsFolderSvg = `<svg width="160" height="160" xmlns="http://www.w3.org/2000/svg">
    <defs>
      <linearGradient id="fg" x1="0%" y1="0%" x2="0%" y2="100%">
        <stop offset="0%" stop-color="#5AC8FA"/>
        <stop offset="100%" stop-color="#3478F6"/>
      </linearGradient>
    </defs>
    <rect x="10" y="50" width="140" height="95" rx="10" fill="url(#fg)" opacity="0.85"/>
    <rect x="10" y="40" width="60" height="20" rx="6" fill="url(#fg)" opacity="0.85"/>
    <rect x="20" y="70" width="120" height="65" rx="6" fill="white" opacity="0.15"/>
    <text x="80" y="112" text-anchor="middle" font-family="SF Pro Display, Helvetica" font-size="28" font-weight="600" fill="white" opacity="0.9">A</text>
  </svg>`;
  const appsFolderBuf = await sharp(Buffer.from(appsFolderSvg)).resize(160, 160).png().toBuffer();

  const arrowSvg = `<svg width="80" height="40" xmlns="http://www.w3.org/2000/svg">
    <line x1="0" y1="20" x2="60" y2="20" stroke="white" stroke-width="2" opacity="0.25"/>
    <polygon points="55,12 75,20 55,28" fill="white" opacity="0.25"/>
  </svg>`;
  const arrowBuf = await sharp(Buffer.from(arrowSvg)).resize(80, 40).png().toBuffer();

  const bgSvg = `<svg width="${width}" height="${height}" xmlns="http://www.w3.org/2000/svg">
    <defs>
      <linearGradient id="bg" x1="0%" y1="0%" x2="100%" y2="100%">
        <stop offset="0%" stop-color="#0d0d12"/>
        <stop offset="100%" stop-color="#13131a"/>
      </linearGradient>
      <radialGradient id="g1" cx="25%" cy="50%">
        <stop offset="0%" stop-color="#4DA6FF" stop-opacity="0.08"/>
        <stop offset="100%" stop-color="#4DA6FF" stop-opacity="0"/>
      </radialGradient>
      <radialGradient id="g2" cx="75%" cy="50%">
        <stop offset="0%" stop-color="#6C5CE7" stop-opacity="0.06"/>
        <stop offset="100%" stop-color="#6C5CE7" stop-opacity="0"/>
      </radialGradient>
    </defs>
    <rect width="${width}" height="${height}" fill="url(#bg)"/>
    <rect width="${width}" height="${height}" fill="url(#g1)"/>
    <rect width="${width}" height="${height}" fill="url(#g2)"/>
    <line x1="${width / 2}" y1="55" x2="${width / 2}" y2="${height - 55}" stroke="white" stroke-width="1" opacity="0.06"/>
  </svg>`;

  const textSvg = `<svg width="${width}" height="${height}" xmlns="http://www.w3.org/2000/svg">
    <text x="${width / 2}" y="${height - 30}" text-anchor="middle" font-family="SF Pro Display, Helvetica" font-size="13" font-weight="500" fill="white" opacity="0.35">Drag ${APP_NAME} to Applications</text>
    <text x="210" y="${height - 75}" text-anchor="middle" font-family="SF Pro Display, Helvetica" font-size="11" fill="white" opacity="0.25">${APP_NAME}</text>
    <text x="${width - 210}" y="${height - 75}" text-anchor="middle" font-family="SF Pro Display, Helvetica" font-size="11" fill="white" opacity="0.25">Applications</text>
  </svg>`;

  await sharp(Buffer.from(bgSvg))
    .composite([
      { input: appIconBuf, left: 130, top: 100 },
      { input: arrowBuf, left: 290, top: 160 },
      { input: appsFolderBuf, left: 390, top: 100 },
      { input: Buffer.from(textSvg), left: 0, top: 0 },
    ])
    .png()
    .toFile(join(OUTPUT, "dmg-background.png"));

  console.log("   ✅ DMG background generated");
}

async function main() {
  await rm(OUTPUT, { recursive: true, force: true });
  await mkdir(OUTPUT, { recursive: true });

  const appIconPath = await generateAppIcon();
  await generateDMGBackground(appIconPath);

  console.log("\n✅ All assets generated");
}

main().catch(console.error);
