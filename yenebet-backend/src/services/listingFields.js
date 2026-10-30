// Fields shown as plain text in cards: only the values the owner form offers.
// Older listings can differ in capitals ("Semi-Furnished"), so those are matched
// to the form's spelling rather than thrown away.
const LISTING_CHOICES = { furn: ['Furnished', 'Semi-furnished', 'Unfurnished'], cond: ['Brand new', 'Excellent', 'Good', 'Fair'], mode: ['rent', 'sale'] };

export function safeListingFields(listing) {
  for (const [key, allowed] of Object.entries(LISTING_CHOICES)) {
    if (!(key in listing)) continue;
    const match = allowed.find((choice) => choice.toLowerCase() === String(listing[key]).trim().toLowerCase());
    if (match) listing[key] = match; else delete listing[key];
  }
  for (const [key, value] of Object.entries(listing)) if (typeof value === 'string' && !value.startsWith('data:image/')) listing[key] = value.replace(/[<>]/g, '').slice(0, 5000);
  return listing;
}
