// Document files (ID proof photos and PDFs) kept in this browser's IndexedDB.
// localStorage is too small for photos, so only file ids go in the main data.
// With a backend, upload these to private storage instead.

const DB_NAME = 'zyn_admin_files';
const STORE = 'files';
export const MAX_FILE_MB = 5;
export const ACCEPT = 'image/jpeg,image/png,image/webp,application/pdf';

function openDb(name, create) {
  return new Promise((resolve, reject) => {
    const req = indexedDB.open(name, 1);
    req.onupgradeneeded = () => {
      if (create) req.result.createObjectStore(STORE);
    };
    req.onsuccess = () => resolve({ db: req.result });
    req.onerror = () => reject(req.error);
  });
}

let opening;
function open() {
  opening ??= openDb(DB_NAME, true).then(({ db }) => db);
  return opening;
}

async function run(mode, fn) {
  const db = await open();
  return new Promise((resolve, reject) => {
    const tx = db.transaction(STORE, mode);
    const req = fn(tx.objectStore(STORE));
    tx.oncomplete = () => resolve(req?.result);
    tx.onerror = () => reject(tx.error);
  });
}

/** Saves [file] and returns its id. Throws a readable message for bad files. */
export async function saveFile(file) {
  if (!ACCEPT.split(',').includes(file.type)) throw new Error('Use a JPG, PNG, WEBP photo or a PDF');
  if (file.size > MAX_FILE_MB * 1024 * 1024) throw new Error(`File is over ${MAX_FILE_MB} MB`);
  const id = `f_${Date.now().toString(36)}_${Math.random().toString(36).slice(2, 8)}`;
  try {
    await run('readwrite', (s) => s.put({ blob: file, name: file.name, type: file.type, size: file.size }, id));
  } catch {
    throw new Error('Could not save the file in this browser (storage blocked or full)');
  }
  return id;
}

export const getFile = (id) => run('readonly', (s) => s.get(id)).catch(() => null);
export const deleteFile = (id) => run('readwrite', (s) => s.delete(id)).catch(() => {});
