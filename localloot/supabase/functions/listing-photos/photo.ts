/**
 * Identifies a photo from its bytes (not its claimed type) and removes its
 * metadata. Listing photos are public, and phone photos often say where they
 * were taken, which is usually the seller's home.
 */
export interface Photo { // The shape of photo
  type: "image/jpeg" | "image/png"; // JPEG or PNG
  bytes: Uint8Array<ArrayBuffer>; // The file content
}

/** Null for anything that is not a well-formed JPEG or PNG. */
export function cleanPhoto(bytes: Uint8Array): Photo | null { // Checks a photo and removes hidden data
  if (bytes[0] === 0xff && bytes[1] === 0xd8) { // When it starts like a JPEG
    const clean = cleanJpeg(bytes); // Cleans the JPEG
    return clean && { type: "image/jpeg", bytes: clean }; // Returns it, if that worked
  }
  if (PNG_SIGNATURE.every((byte, i) => bytes[i] === byte)) { // When it starts like a PNG
    const clean = cleanPng(bytes); // Cleans the PNG
    return clean && { type: "image/png", bytes: clean }; // Returns it, if that worked
  }
  return null; // Returns nothing
}

function cleanJpeg(bytes: Uint8Array): Uint8Array<ArrayBuffer> | null { // Removes hidden data from a JPEG
  const view = viewOf(bytes); // Makes it easy to read numbers
  const kept: Uint8Array[] = []; // The parts to keep
  let orientation = 1; // The rotation; 1 means normal
  let at = 2; // Continues after them
  while (at + 4 <= bytes.length) { // While there is another block
    if (bytes[at] !== 0xff) return null; // Stops when the file is damaged
    const marker = bytes[at + 1]; // The kind of block
    if (marker === 0xff) { // Skips filling bytes
      at++; // padding
      continue; // Skips to the next item
    }
    if (marker === 0xda) { // When the picture itself starts
      // Image data. Stop at its end: some phones append a second image or video.
      for (let i = at; i + 1 < bytes.length; i++) { // Looks for the end of the picture
        if (bytes[i] === 0xff && bytes[i + 1] === 0xd9) { // When this is the end
          kept.push(bytes.subarray(at, i + 2)); // Keeps the picture
          return concat([bytes.subarray(0, 2), orientationSegment(orientation), ...kept]); // Joins the start, the rotation and the rest
        }
      }
      return null; // Returns nothing
    }
    const end = at + 2 + view.getUint16(at + 2); // Where this block ends
    if (end < at + 4 || end > bytes.length) return null; // Stops when the size is wrong
    if (marker === 0xe1) orientation = readOrientation(bytes.subarray(at + 4, end)) ?? orientation; // Reads the rotation from the camera data
    // APP1-APP15 and comments hold metadata; APP2 (colour profile) and APP14
    // (colour transform) are needed to show the picture correctly.
    const isMetadata = (marker >= 0xe1 && marker <= 0xef && marker !== 0xe2 && marker !== 0xee) || // Whether the block holds hidden data
      marker === 0xfe; // or a comment
    if (!isMetadata) kept.push(bytes.subarray(at, end)); // Keeps only the other blocks
    at = end; // Continues with the next block
  }
  return null; // Returns nothing
}

/** The EXIF orientation (1-8). Without it, some photos would show sideways. */
function readOrientation(segment: Uint8Array): number | null { // Reads the rotation of a photo
  if (!EXIF.every((byte, i) => segment[i] === byte)) return null; // Stops when it is not camera data
  const tiff = segment.subarray(EXIF.length); // The part after the title
  if (tiff.length < 10) return null; // Stops when it is too short
  const view = viewOf(tiff); // Makes it easy to read numbers
  const little = tiff[0] === 0x49; // The order of the bytes
  const start = view.getUint32(4, little); // Where the list of facts starts
  if (start + 2 > tiff.length) return null; // Stops when that is outside the data
  const count = view.getUint16(start, little); // How many facts there are
  for (let i = 0; i < count; i++) { // Goes through the facts
    const entry = start + 2 + i * 12; // Where this fact starts
    if (entry + 12 > tiff.length) return null; // Stops when that is outside the data
    if (view.getUint16(entry, little) !== 0x0112) continue; // Skips everything except the rotation
    const value = view.getUint16(entry + 8, little); // Reads the rotation
    return value >= 1 && value <= 8 ? value : null; // Returns it when it is valid
  }
  return null; // Returns nothing
}

/** An EXIF segment that holds the orientation and nothing else. */
function orientationSegment(orientation: number): Uint8Array { // Builds a block with only the rotation
  if (orientation === 1) return new Uint8Array(); // Nothing is needed for a normal photo
  // deno-fmt-ignore
  return new Uint8Array([ // Builds the block
    0xff, 0xe1, 0, 34, ...EXIF, // The start, the size and the title
    0x4d, 0x4d, 0, 42, 0, 0, 0, 8, // big-endian TIFF, first directory at 8
    0, 1, 0x01, 0x12, 0, 3, 0, 0, 0, 1, 0, orientation, 0, 0, // one entry
    0, 0, 0, 0, // no further directory
  ]);
}

function cleanPng(bytes: Uint8Array): Uint8Array<ArrayBuffer> | null { // Removes hidden data from a PNG
  const view = viewOf(bytes); // Makes it easy to read numbers
  const kept = [bytes.subarray(0, 8)]; // Keeps the first bytes
  let at = 8; // Continues after them
  while (at + 12 <= bytes.length) { // While there is another block
    const end = at + 12 + view.getUint32(at); // Where this block ends
    if (end > bytes.length) return null; // Stops when the size is wrong
    const type = String.fromCharCode(...bytes.subarray(at + 4, at + 8)); // The name of the block
    if (PNG_CHUNKS.has(type)) kept.push(bytes.subarray(at, end)); // Keeps it when it is allowed
    if (type === "IEND") return concat(kept); // Returns the result after the last block
    at = end; // Continues with the next block
  }
  return null; // Returns nothing
}

const EXIF = [0x45, 0x78, 0x69, 0x66, 0, 0]; // "Exif\0\0"
const PNG_SIGNATURE = [0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]; // The bytes every PNG starts with
const PNG_CHUNKS = new Set(["IHDR", "PLTE", "IDAT", "IEND", "tRNS", "gAMA", "sRGB", "iCCP"]); // The only PNG blocks that are kept

function viewOf(bytes: Uint8Array): DataView { // Makes it easy to read numbers from bytes
  return new DataView(bytes.buffer, bytes.byteOffset, bytes.byteLength); // Looks at the same bytes, without a copy
}

function concat(parts: Uint8Array[]): Uint8Array<ArrayBuffer> { // Joins several parts
  const result = new Uint8Array(parts.reduce((sum, part) => sum + part.length, 0)); // Makes room for all parts
  let at = 0; // Starts at the beginning
  for (const part of parts) { // Goes through the parts
    result.set(part, at); // Copies this part
    at += part.length; // Continues after it
  }
  return result; // Returns the checked result
}
