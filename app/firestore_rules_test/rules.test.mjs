// Testa firestore.rules no emulador local (projeto demo, nada é publicado).
// Na pasta app/:
//   npm --prefix firestore_rules_test install
//   firebase emulators:exec --only firestore --project demo-nutriscan \
//     "npm --prefix firestore_rules_test test"
// O emulador precisa de Java 21 ou mais novo.

import { readFileSync } from 'node:fs';
import { initializeTestEnvironment, assertSucceeds, assertFails } from '@firebase/rules-unit-testing';
import { doc, setDoc, getDoc, deleteDoc, serverTimestamp } from 'firebase/firestore';

const env = await initializeTestEnvironment({
  projectId: 'demo-nutriscan',
  firestore: { rules: readFileSync(new URL('../firestore.rules', import.meta.url), 'utf8'), host: '127.0.0.1', port: 8089 },
});
const code = '7891000100103';
const product = (uid, extra = {}) => ({
  barcode: code, name: 'Biscoito', brand: '', ingredientsText: 'Arroz, sal.',
  allergenTags: [], traceTags: [], contributorId: uid, updatedAt: serverTimestamp(), ...extra,
});
const ana = env.authenticatedContext('ana').firestore();
const bia = env.authenticatedContext('bia').firestore();
const anon = env.unauthenticatedContext().firestore();
const results = [];
async function check(name, promise) {
  try { await promise; results.push(['ok ', name]); } catch (e) { results.push(['FALHOU', name + ' -> ' + e.message]); }
}

await check('qualquer pessoa lê', assertSucceeds(getDoc(doc(anon, 'products', code))));
await check('sem login não cria', assertFails(setDoc(doc(anon, 'products', code), product('ana'))));
await check('Ana cria o registro', assertSucceeds(setDoc(doc(ana, 'products', code), product('ana'))));
await check('Ana altera o próprio registro', assertSucceeds(setDoc(doc(ana, 'products', code), product('ana', { ingredientsText: 'Arroz, sal, açúcar.' }))));
await check('Bia NÃO altera o registro da Ana', assertFails(setDoc(doc(bia, 'products', code), product('bia', { ingredientsText: 'Água.' }))));
await check('Bia NÃO altera fingindo ser a Ana', assertFails(setDoc(doc(bia, 'products', code), product('ana', { ingredientsText: 'Água.' }))));
await check('ninguém apaga', assertFails(deleteDoc(doc(ana, 'products', code))));
await check('código no corpo diferente do documento', assertFails(setDoc(doc(bia, 'products', '7898994081623'), product('bia'))));
await check('código inválido', assertFails(setDoc(doc(bia, 'products', 'abc'), { ...product('bia'), barcode: 'abc' })));
await check('ingredientes vazios', assertFails(setDoc(doc(bia, 'products', '7898994081623'), product('bia', { barcode: '7898994081623', ingredientsText: '' }))));
await check('campo extra', assertFails(setDoc(doc(bia, 'products', '7898994081623'), product('bia', { barcode: '7898994081623', verified: true }))));
await check('data falsa', assertFails(setDoc(doc(bia, 'products', '7898994081623'), product('bia', { barcode: '7898994081623', updatedAt: new Date(2000, 0, 1) }))));
await check('Bia cria outro código', assertSucceeds(setDoc(doc(bia, 'products', '7898994081623'), product('bia', { barcode: '7898994081623' }))));
await check('users: Ana grava o próprio', assertSucceeds(setDoc(doc(ana, 'users', 'ana'), { name: 'Ana' })));
await check('users: Bia não lê o da Ana', assertFails(getDoc(doc(bia, 'users', 'ana'))));

await env.cleanup();
for (const [s, n] of results) console.log(s, n);
process.exit(results.some(([s]) => s === 'FALHOU') ? 1 : 0);
