import assert from 'node:assert/strict';
import test from 'node:test';

import { safeListingFields } from '../src/services/listingFields.js';

test('an old spelling is kept and corrected, not lost', () => {
  assert.equal(safeListingFields({ furn: 'Semi-Furnished' }).furn, 'Semi-furnished');
  assert.equal(safeListingFields({ cond: 'brand new' }).cond, 'Brand new');
});

test('values the form does not offer are still removed', () => {
  assert.equal('furn' in safeListingFields({ furn: 'Palace' }), false);
  assert.equal('mode' in safeListingFields({ mode: 'gift' }), false);
});

test('what the owner ticked survives a save', () => {
  const clean = safeListingFields({ amen: ['Internet ready', 'Garden'], parking: 2, furn: 'Furnished', cond: 'Good' });
  assert.deepEqual(clean.amen, ['Internet ready', 'Garden']);
  assert.equal(clean.parking, 2);
});

test('text cannot carry markup into a listing', () => {
  assert.equal(safeListingFields({ title: '<b>Home</b>' }).title, 'bHome/b');
});
