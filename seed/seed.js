const fs = require("node:fs");
const path = require("node:path");
const { initializeApp, cert } = require("firebase-admin/app");
const { getFirestore } = require("firebase-admin/firestore");

const CLOUD = "r6gnz2pv";
const PRESET = "shoppingapp_unsigned";
const DIR = path.join(__dirname, "products");
const CACHE = path.join(__dirname, "uploaded.json");

// Edit these product names, rupee prices, and one-line details as needed.
const PRODUCTS = {
  "dress-1": { name: "Soft Cotton Midi Dress", price: 1499, detail: "A soft, easy-to-wear dress for everyday comfort." },
  "dress-2": { name: "Relaxed Button-Front Dress", price: 1699, detail: "A relaxed-fit dress with a clean button-front finish." },
  "dress-3": { name: "Flowing Everyday Dress", price: 1799, detail: "A comfortable flowing dress with a polished silhouette." },
  "jeans-1": { name: "Classic Baggy Jeans", price: 1899, detail: "Relaxed baggy jeans made for comfortable everyday styling." },
  "jeans-2": { name: "Bootcut Denim Jeans", price: 1999, detail: "Classic bootcut jeans with a comfortable denim fit." },
  "jeans-3": { name: "Dark Blue Denim Jeans", price: 1799, detail: "Versatile dark blue denim for an effortless daily look." },
  "jeans-4": { name: "Ripped Denim Jeans", price: 2099, detail: "Modern ripped jeans with a comfortable everyday fit." },
  "kurti-1": { name: "Printed Everyday Kurti", price: 999, detail: "A comfortable kurti for daily wear and casual outings." },
  "kurti-2": { name: "Classic Straight Kurti", price: 1099, detail: "A timeless straight-fit kurti with an easy drape." },
  "kurti-3": { name: "Festive Maroon Kurti", price: 1299, detail: "A vibrant kurti suited to celebrations and special days." },
  "saree-1": { name: "Woven Border Saree", price: 2499, detail: "A graceful saree finished with a subtle woven border." },
  "saree-2": { name: "Classic Contrast Saree", price: 2699, detail: "A graceful saree with a refined contrast finish." },
  "saree-3": { name: "Festive Silk-Blend Saree", price: 2999, detail: "A rich-looking saree for festive occasions and gatherings." },
  "shirts-1": { name: "Everyday Casual Shirt", price: 1199, detail: "A versatile shirt with a comfortable everyday fit." },
  "shirts-2": { name: "Formal Office Shirt", price: 1499, detail: "A smart formal shirt for work and polished occasions." },
  "top-1": { name: "Sleeveless Everyday Top", price: 699, detail: "A simple, comfortable top that pairs easily with denim." },
  "top-2": { name: "Pleated Relaxed Top", price: 899, detail: "A relaxed top with a soft pleated finish." },
  "top-3": { name: "Satin-Style Shirt Top", price: 1099, detail: "A smooth shirt-style top for an elevated everyday look." },
  "trousers-1": { name: "Classic Straight Trousers", price: 1399, detail: "Straight-fit trousers designed for versatile everyday wear." },
  "trousers-2": { name: "Tailored Everyday Trousers", price: 1499, detail: "Comfortable tailored trousers with a clean silhouette." },
  "trousers-3": { name: "Relaxed Fit Trousers", price: 1599, detail: "Relaxed trousers offering an easy fit and timeless style." },
};

const CATEGORY = {
  dress: "Dresses",
  jeans: "Jeans",
  kurti: "Kurtis",
  saree: "Sarees",
  shirts: "Shirts",
  top: "Tops",
  trousers: "Trousers",
};

const HEX = {
  black: "#111111",
  "carbon-black": "#282828",
  white: "#FFFFFF",
  ivory: "#FFFFF0",
  offwhite: "#F5F0E1",
  beige: "#E1C699",
  red: "#C0392B",
  maroon: "#800000",
  burgundy: "#800020",
  olive: "#808000",
  green: "#0B6623",
  blue: "#1F3A93",
  "dark-blue": "#17365D",
  "light-blue": "#8DB9E8",
  navy: "#000080",
  grey: "#808080",
  gray: "#808080",
  charcoal: "#36454F",
  silver: "#C0C0C0",
  gold: "#D4AF37",
  yellow: "#F1C40F",
  orange: "#E67E22",
  peach: "#FFCBA4",
  pink: "#E8A6B7",
  softpink: "#F4C2C2",
  lavender: "#C3B1E1",
  purple: "#800080",
  chocolate: "#5C3317",
  brown: "#8B4513",
  tan: "#D2B48C",
  cream: "#FFFDD0",
  teal: "#008080",
  cyan: "#00BCD4",
  magenta: "#C2185B",
  pitch: "#222222",
};

const VIEW_ORDER = { front: 0, back: 1, backview: 1, side: 2, detail: 3 };
const JEN_STYLE_IDS = { baggy: 1, bootcut: 2, dark: 3, ripped: 4 };

function initializeFirestore() {
  const credentialsPath = ["serviceAccountKey.json", "serviceAccountkey.json"]
    .map((file) => path.join(__dirname, file))
    .find((file) => fs.existsSync(file));
  if (!credentialsPath) {
    throw new Error("Missing Firebase service account JSON in seed/.");
  }
  initializeApp({ credential: cert(require(credentialsPath)) });
  return getFirestore();
}

function canonicalizeFileName(file) {
  return file.toLowerCase()
    .replace(/^kuti-/, "kurti-")
    .replace(/^jenas-/, "jeans-")
    .replace(/beize/g, "beige")
    .replace(/bargendy/g, "burgundy");
}

function parseProductImage(file) {
  const base = canonicalizeFileName(file).replace(/\.(png|jpe?g)$/i, "");

  const jeans = base.match(/^jeans-(baggy|bootcut|dark|ripped)-(.+)$/);
  if (jeans) {
    return {
      key: `jeans-${JEN_STYLE_IDS[jeans[1]]}`,
      type: "jeans",
      color: jeans[2],
      view: "front",
    };
  }

  const shirt = base.match(/^shirts-(\d+)-(.+)$/);
  if (shirt) {
    const color = shirt[2].replace(/^formal-/, "");
    const viewMatch = color.match(/^(.*?)-(front|back|backview|side|detail)$/);
    return {
      key: `shirts-${shirt[1]}`,
      type: "shirts",
      color: viewMatch ? viewMatch[1] : color,
      view: viewMatch ? viewMatch[2] : "front",
    };
  }

  const match = base.match(
    /^(dress|kurti|saree|top|trousers)-(\d+)-(.+?)(?:-(front|back|backview|side|detail))?$/,
  );
  if (!match) return null;
  return {
    key: `${match[1]}-${match[2]}`,
    type: match[1],
    color: match[3],
    view: match[4] || "front",
  };
}

function readCache() {
  if (!fs.existsSync(CACHE)) return {};
  const cache = JSON.parse(fs.readFileSync(CACHE, "utf8"));
  if (!cache || typeof cache !== "object" || Array.isArray(cache)) {
    throw new Error("uploaded.json must contain an object keyed by product filename.");
  }
  return cache;
}

const cache = readCache();

async function upload(file) {
  if (cache[file]) return cache[file];

  const form = new FormData();
  form.append("file", new Blob([fs.readFileSync(path.join(DIR, file))]), file);
  form.append("upload_preset", PRESET);
  const response = await fetch(
    `https://api.cloudinary.com/v1_1/${CLOUD}/image/upload`,
    { method: "POST", body: form },
  );
  const result = await response.json();
  if (!response.ok || !result.secure_url) {
    throw new Error(`Cloudinary upload failed for ${file}: ${JSON.stringify(result)}`);
  }

  cache[file] = result.secure_url;
  fs.writeFileSync(CACHE, `${JSON.stringify(cache, null, 2)}\n`);
  return result.secure_url;
}

function titleCaseColor(color) {
  return color.replace(/-/g, " ").replace(/\b\w/g, (letter) => letter.toUpperCase());
}

async function main() {
  const db = initializeFirestore();
  const groups = new Map();
  const files = fs.readdirSync(DIR).filter((file) => /\.(png|jpe?g)$/i.test(file)).sort();

  for (const file of files) {
    const parsed = parseProductImage(file);
    if (!parsed) {
      console.log("Skipped (name not recognised):", file);
      continue;
    }

    if (!CATEGORY[parsed.type]) {
      console.log("Skipped (category not mapped):", file);
      continue;
    }

    if (!groups.has(parsed.key)) groups.set(parsed.key, { type: parsed.type, colors: new Map() });
    const group = groups.get(parsed.key);
    if (!group.colors.has(parsed.color)) group.colors.set(parsed.color, []);
    group.colors.get(parsed.color).push({ file, view: parsed.view });
  }

  for (const [key, group] of groups) {
    const info = PRODUCTS[key];
    if (!info) throw new Error(`Missing editable product details for ${key} in PRODUCTS.`);

    const colors = [];
    for (const [color, photos] of group.colors) {
      photos.sort((a, b) => VIEW_ORDER[a.view] - VIEW_ORDER[b.view] ||
        a.file.localeCompare(b.file));
      const images = [];
      for (const photo of photos) images.push(await upload(photo.file));
      const normalizedColor = color.replace(/[^a-z0-9-]/g, "");
      colors.push({
        name: titleCaseColor(normalizedColor),
        hex: HEX[normalizedColor] || "#808080",
        images,
      });
    }

    if (colors.length === 0 || colors[0].images.length === 0) {
      throw new Error(`${key} has no uploadable product images.`);
    }

    const category = CATEGORY[group.type];
    let sizes = ["S", "M", "L", "XL", "XXL"];
    if (["jeans", "trousers", "shorts"].includes(group.type)) {
      sizes = ["28", "30", "32", "34", "36"];
    } else if (group.type === "saree") {
      sizes = ["Free Size"];
    }
    const product = {
      Name: info.name,
      Price: info.price,
      Detail: info.detail,
      Category: category,
      Image: colors[0].images[0],
      Images: colors.flatMap((color) => color.images),
      Colors: colors,
      Sizes: sizes,
      Searchkey: info.name[0].toUpperCase(),
      UpdatedName: info.name.toUpperCase(),
    };

    await db.collection("Products").doc(key).set(product);
    await db.collection(category).doc(key).set(product);
    console.log("Saved", key, `(${category})`);
  }
  console.log(`Done: ${groups.size} products processed.`);
}

main().catch((error) => {
  console.error(error);
  process.exitCode = 1;
});
