// The people of the seeded data. One list feeds both the SQL that creates
// the accounts and the script that fills the flats, so both always agree.
//
// Every account signs in with SEED_PASSWORD. Emails use example.com, a
// domain reserved for examples: no mail can ever reach a real person.

export const SEED_PASSWORD = 'Piso2026';

/// The account shown in the presentation: she lives in all four flats.
export const paula = { email: 'paula.demo@example.com', displayName: 'Paula' };

/// Her flatmates, a different group in each flat.
export const flatmates = Array.from({ length: 18 }, (_, i) => ({
  email: `companero${i + 1}@example.com`,
  displayName: `Compañero ${i + 1}`,
}));

export const people = [paula, ...flatmates];
