/**
 * Money rules. This file is the ONLY source of truth for fees:
 * the app shows a number for display, but what is charged comes from here.
 */

/** 3% from EACH side (buyer/renter and owner/craftsman). */
export const COMMISSION_RATE = 0.03;

/** Smallest fee we ever charge, in piasters (100 = 1 EGP). */
export const MIN_FEE_CENTS = 100;

/** Largest deal price accepted (EGP). Mirrors firestore.rules. */
export const MAX_PRICE_EGP = 1_000_000;

export function toCents(egp: number): number {
  return Math.round(egp * 100);
}

/** Fee in piasters for one side of a deal worth [priceCents]. */
export function feeCents(priceCents: number): number {
  return Math.max(MIN_FEE_CENTS, Math.floor((priceCents * 3 + 50) / 100));
}

/** Abuse limits (per user). */
export const MAX_DEALS_PER_DAY = 30;
export const MAX_PENDING_PROOFS = 5;
export const MAX_FAWRY_REQUESTS_PER_DAY = 20;

/** How long a Fawry reference number stays payable. */
export const FAWRY_EXPIRY_HOURS = 24;
