// The photos of the seeded data: files on Wikimedia Commons whose licence
// is CC0 (checked with the search filter haswbstatement:P275=Q6938433), so
// they need no credit. Picked by hand: no people's faces, nothing off-topic.
//
// photo(title) fetches all of them in a single API request, so Commons'
// limits on anonymous requests are never reached, and caches the bytes in
// the system temp folder.

import { existsSync, mkdirSync, readFileSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';

export const covers = [
  'At Home (Unsplash).jpg',
  'Budapest Apartment (Unsplash).jpg',
  'The living room that needs houseplants.jpg',
  'Artchapiz1 artchapiz.es apartment rental granada 01.jpg',
];

export const issuePhotos = {
  'Gotea el grifo de la cocina': 'Tap and window bessengue (Unsplash).jpg',
  'La lavadora no centrifuga': 'Washing machine open.jpg',
  'Persiana del salón rota': 'Shades restringing project cord tied around bottom.jpg',
  'El radiador de mi cuarto no calienta': 'Radiator bleedscrew.jpg',
  'Cristal de la ventana agrietado': 'Broken display glass (Unsplash).jpg',
};

export const avatars = [
  'Ginger long-haired cat (Unsplash).jpg',
  'Small dog (Unsplash).jpg',
  'Mountain lake (Unsplash).jpg',
  'Flowers on a Mediterranean balcony (Unsplash).jpg',
  'Paradise beach (Unsplash).jpg',
  'Morning Coffee (Unsplash).jpg',
  'Earnest dog in the grass (Unsplash).jpg',
  'Long-haired-cat-wooden-floor (Unsplash).jpg',
  'Red kayaks on a mountain lake (Unsplash).jpg',
  'Pink flowers on branches (Unsplash).jpg',
];

const all = [...covers, ...Object.values(issuePhotos), ...avatars];
const userAgent = 'piso-en-comun-seed/1.0 (student project)';
const cacheDir = join(tmpdir(), 'piso-seed-photos');
mkdirSync(cacheDir, { recursive: true });

let urls;

/// Resized JPEG URLs (1280 px wide) for every photo, in one request.
async function thumbnailUrls() {
  if (urls) return urls;
  const api =
    'https://commons.wikimedia.org/w/api.php?action=query&format=json' +
    '&prop=imageinfo&iiprop=url|mime&iiurlwidth=1280&titles=' +
    encodeURIComponent(all.map((t) => `File:${t}`).join('|'));
  const response = await fetch(api, { headers: { 'User-Agent': userAgent } });
  const pages = Object.values((await response.json()).query?.pages ?? {});
  urls = new Map();
  for (const page of pages) {
    const info = page.imageinfo?.[0];
    if (info) urls.set(page.title.replace(/^File:/, ''), info.thumburl ?? info.url);
  }
  return urls;
}

/// The photo [title] as JPEG bytes, or null if it cannot be fetched.
export async function photo(title) {
  if (!title) return null;
  const file = join(cacheDir, title.replace(/[^\w.-]+/g, '_'));
  if (existsSync(file)) return { bytes: readFileSync(file), contentType: 'image/jpeg' };
  const url = (await thumbnailUrls()).get(title.replaceAll('_', ' '));
  if (!url) {
    console.log(`  ! photo not found on Commons: ${title}`);
    return null;
  }
  for (let attempt = 0; attempt < 4; attempt++) {
    const response = await fetch(url, { headers: { 'User-Agent': userAgent } });
    if (response.status === 429) {
      await new Promise((resolve) => setTimeout(resolve, 15_000));
      continue;
    }
    const type = (response.headers.get('content-type') ?? '').split(';')[0];
    if (!response.ok || type !== 'image/jpeg') {
      console.log(`  ! photo ${title}: ${response.status} ${type}`);
      return null;
    }
    const bytes = Buffer.from(await response.arrayBuffer());
    writeFileSync(file, bytes);
    return { bytes, contentType: 'image/jpeg' };
  }
  return null;
}
