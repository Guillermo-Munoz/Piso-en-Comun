// The people of the seeded data. One list feeds both the SQL that creates
// the accounts and the script that fills the flats, so both always agree.
//
// Every account signs in with SEED_PASSWORD. Emails use example.com, a
// domain reserved for examples: no mail can ever reach a real person.

export const SEED_PASSWORD = 'Piso2026';

/// The account shown in the presentation: she lives in all four flats.
export const paula = { email: 'paula.demo@example.com', displayName: 'Paula' };

/// Her flatmates (1 to 18, a different group in each of her flats) and the
/// people of the other flats (19 to 94). With the four older demo accounts,
/// the admin and the author's own account, the project has 100 users.
export const flatmates = Array.from({ length: 94 }, (_, i) => ({
  email: `companero${i + 1}@example.com`,
  displayName: `Compañero ${i + 1}`,
}));

export const people = [paula, ...flatmates];
