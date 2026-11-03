// Security-rules tests. Run with the emulator:
//   npm run test:emulator        (from this folder)
// The project id is a "demo-" id, so nothing can ever reach a real project.
import { readFileSync } from 'node:fs';
import { after, before, beforeEach, describe, it } from 'node:test';

import {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} from '@firebase/rules-unit-testing';
import {
  deleteDoc,
  doc,
  getDoc,
  getDocs,
  collection,
  serverTimestamp,
  setDoc,
  Timestamp,
  updateDoc,
} from 'firebase/firestore';

const ALICE = 'alice';
const BOB = 'bob';
const ALICE_EMAIL = 'alice@example.com';

let env;

const aliceDb = () =>
  env.authenticatedContext(ALICE, { email: ALICE_EMAIL }).firestore();
const bobDb = () =>
  env.authenticatedContext(BOB, { email: 'bob@example.com' }).firestore();
const anonDb = () => env.unauthenticatedContext().firestore();

const profile = (overrides = {}) => ({
  uId: ALICE,
  fName: 'Alice',
  lName: 'Smith',
  email: ALICE_EMAIL,
  createdAt: serverTimestamp(),
  ...overrides,
});

const favorite = (overrides = {}) => ({
  id: 'fruit_001',
  name: 'تفاح أحمر',
  price: 25,
  oldPrice: 30,
  rating: 4.5,
  imageUrl: 'https://images.example.com/apple.jpg',
  addedAt: serverTimestamp(),
  ...overrides,
});

const cartItem = (overrides = {}) => ({
  productId: 'fruit_001',
  name: 'تفاح أحمر',
  imageUrl: 'https://images.example.com/apple.jpg',
  unitPriceMinor: 2500,
  quantity: 2,
  updatedAt: serverTimestamp(),
  ...overrides,
});

/** Writes data bypassing the rules (fixture setup). */
async function seed(path, data) {
  await env.withSecurityRulesDisabled(async (ctx) => {
    await setDoc(doc(ctx.firestore(), path), data);
  });
}

before(async () => {
  env = await initializeTestEnvironment({
    projectId: 'demo-grocery',
    firestore: {
      rules: readFileSync(new URL('../firestore.rules', import.meta.url), 'utf8'),
      host: '127.0.0.1',
      port: 8080,
    },
  });
});

beforeEach(async () => {
  await env.clearFirestore();
});

after(async () => {
  await env.cleanup();
});

describe('default deny', () => {
  it('denies unknown collections', async () => {
    await assertFails(setDoc(doc(aliceDb(), 'orders/o1'), { total: 1 }));
    await assertFails(getDoc(doc(aliceDb(), 'orders/o1')));
  });

  it('denies unauthenticated access to every user collection', async () => {
    await assertFails(getDoc(doc(anonDb(), `users/${ALICE}`)));
    await assertFails(getDocs(collection(anonDb(), `favorites/${ALICE}/userFavorites`)));
    await assertFails(getDocs(collection(anonDb(), `carts/${ALICE}/items`)));
  });
});

describe('users/{uid}', () => {
  it('lets a user create their own valid profile', async () => {
    await assertSucceeds(setDoc(doc(aliceDb(), `users/${ALICE}`), profile()));
  });

  it('rejects creating a profile for someone else', async () => {
    await assertFails(setDoc(doc(bobDb(), `users/${ALICE}`), profile()));
  });

  it('rejects a mismatched uId, foreign email or extra fields', async () => {
    const ref = doc(aliceDb(), `users/${ALICE}`);
    await assertFails(setDoc(ref, profile({ uId: BOB })));
    await assertFails(setDoc(ref, profile({ email: 'mallory@example.com' })));
    await assertFails(setDoc(ref, profile({ isAdmin: true })));
    await assertFails(setDoc(ref, profile({ fName: '' })));
    await assertFails(setDoc(ref, profile({ fName: 'x'.repeat(51) })));
    await assertFails(setDoc(ref, profile({ createdAt: Timestamp.fromMillis(0) })));
  });

  it('only the owner can read the profile', async () => {
    await seed(`users/${ALICE}`, profile({ createdAt: Timestamp.now() }));
    await assertSucceeds(getDoc(doc(aliceDb(), `users/${ALICE}`)));
    await assertFails(getDoc(doc(bobDb(), `users/${ALICE}`)));
  });

  it('allows name updates but keeps email and createdAt immutable', async () => {
    await seed(`users/${ALICE}`, profile({ createdAt: Timestamp.fromMillis(1000) }));
    const ref = doc(aliceDb(), `users/${ALICE}`);
    await assertSucceeds(updateDoc(ref, { fName: 'Alicia', updatedAt: serverTimestamp() }));
    await assertFails(updateDoc(ref, { email: 'new@example.com', updatedAt: serverTimestamp() }));
    await assertFails(updateDoc(ref, { createdAt: serverTimestamp(), updatedAt: serverTimestamp() }));
    await assertFails(updateDoc(ref, { fName: 'NoTimestamp' }));
  });

  it('still accepts profile creation from v1.0.0 clients (no createdAt)', async () => {
    const { createdAt, ...legacyProfile } = profile();
    await assertSucceeds(setDoc(doc(aliceDb(), `users/${ALICE}`), legacyProfile));
  });

  it('accepts updates to legacy profiles that have no createdAt', async () => {
    await seed(`users/${ALICE}`, { uId: ALICE, fName: 'A', lName: 'S', email: ALICE_EMAIL });
    const ref = doc(aliceDb(), `users/${ALICE}`);
    await assertSucceeds(updateDoc(ref, { lName: 'Smith', updatedAt: serverTimestamp() }));
  });

  it('lets the owner (only) delete the profile', async () => {
    await seed(`users/${ALICE}`, profile({ createdAt: Timestamp.now() }));
    await assertFails(deleteDoc(doc(bobDb(), `users/${ALICE}`)));
    await assertSucceeds(deleteDoc(doc(aliceDb(), `users/${ALICE}`)));
  });
});

describe('favorites/{uid}/userFavorites/{productId}', () => {
  const path = `favorites/${ALICE}/userFavorites/fruit_001`;

  it('lets the owner add, read and remove a valid favorite', async () => {
    await assertSucceeds(setDoc(doc(aliceDb(), path), favorite()));
    await assertSucceeds(getDoc(doc(aliceDb(), path)));
    await assertSucceeds(getDocs(collection(aliceDb(), `favorites/${ALICE}/userFavorites`)));
    await assertSucceeds(deleteDoc(doc(aliceDb(), path)));
  });

  it("denies access to another user's favorites", async () => {
    await seed(path, favorite({ addedAt: Timestamp.now() }));
    await assertFails(getDoc(doc(bobDb(), path)));
    await assertFails(setDoc(doc(bobDb(), path), favorite()));
    await assertFails(deleteDoc(doc(bobDb(), path)));
  });

  it('validates the product snapshot', async () => {
    const ref = doc(aliceDb(), path);
    await assertFails(setDoc(ref, favorite({ id: 'other_id' })));
    await assertFails(setDoc(ref, favorite({ price: -1 })));
    await assertFails(setDoc(ref, favorite({ price: '25' })));
    await assertFails(setDoc(ref, favorite({ rating: 7 })));
    await assertFails(setDoc(ref, favorite({ imageUrl: 'http://insecure.example.com/a.jpg' })));
    await assertFails(setDoc(ref, favorite({ imageUrl: 'javascript:alert(1)' })));
    await assertFails(setDoc(ref, favorite({ admin: true })));
    await assertFails(setDoc(ref, favorite({ addedAt: Timestamp.fromMillis(0) })));
  });

  it('still accepts favorites written by v1.0.0 clients (no addedAt)', async () => {
    const { addedAt, ...legacyFavorite } = favorite();
    await assertSucceeds(setDoc(doc(aliceDb(), path), legacyFavorite));
  });

  it('accepts the optional nameEn and unit fields', async () => {
    await assertSucceeds(
      setDoc(doc(aliceDb(), path), favorite({ nameEn: 'Red apple', unit: 'kg' })),
    );
  });
});

describe('carts/{uid}/items/{productId}', () => {
  const path = `carts/${ALICE}/items/fruit_001`;

  it('lets the owner manage valid cart lines', async () => {
    await assertSucceeds(setDoc(doc(aliceDb(), path), cartItem()));
    await assertSucceeds(updateDoc(doc(aliceDb(), path), { quantity: 3, updatedAt: serverTimestamp() }));
    await assertSucceeds(getDocs(collection(aliceDb(), `carts/${ALICE}/items`)));
    await assertSucceeds(deleteDoc(doc(aliceDb(), path)));
  });

  it("denies access to another user's cart", async () => {
    await seed(path, cartItem({ updatedAt: Timestamp.now() }));
    await assertFails(getDoc(doc(bobDb(), path)));
    await assertFails(getDocs(collection(bobDb(), `carts/${ALICE}/items`)));
    await assertFails(updateDoc(doc(bobDb(), path), { quantity: 5, updatedAt: serverTimestamp() }));
  });

  it('enforces quantity bounds and integer money', async () => {
    const ref = doc(aliceDb(), path);
    await assertFails(setDoc(ref, cartItem({ quantity: 0 })));
    await assertFails(setDoc(ref, cartItem({ quantity: 100 })));
    await assertFails(setDoc(ref, cartItem({ quantity: 1.5 })));
    await assertFails(setDoc(ref, cartItem({ unitPriceMinor: 25.5 })));
    await assertFails(setDoc(ref, cartItem({ unitPriceMinor: -100 })));
  });

  it('rejects mismatched ids, extra fields and client timestamps', async () => {
    const ref = doc(aliceDb(), path);
    await assertFails(setDoc(ref, cartItem({ productId: 'veg_001' })));
    await assertFails(setDoc(ref, cartItem({ discount: 100 })));
    await assertFails(setDoc(ref, cartItem({ updatedAt: Timestamp.fromMillis(0) })));
  });
});
