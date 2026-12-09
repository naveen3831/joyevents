import rateLimit from "express-rate-limit";

/**
 * Rate limiter for POST /api/auth/login.
 * Skips successful logins so normal users are never locked out,
 * while blocking brute-force and credential-stuffing bursts.
 */
export const authLoginLimiter = rateLimit({
  windowMs: 15 * 60 * 1000, // 15 minutes
  max: 100,
  skipSuccessfulRequests: true,
  standardHeaders: true,
  legacyHeaders: false,
  message: { error: "Too many login attempts. Please try again after 15 minutes." },
});

/**
 * Rate limiter for sensitive authentication endpoints
 * (register, forgot-password, reset-password, change-password).
 */
export const authSensitiveLimiter = rateLimit({
  windowMs: 15 * 60 * 1000,
  max: 100,
  standardHeaders: true,
  legacyHeaders: false,
  message: { error: "Too many requests. Please try again later." },
});

/**
 * General API rate limiter to mitigate automated scraping and abuse.
 */
export const apiLimiter = rateLimit({
  windowMs: 15 * 60 * 1000,
  max: 5000,
  standardHeaders: true,
  legacyHeaders: false,
  message: { error: "Too many requests. Please slow down and try again." },
});

/**
 * Escapes RegExp metacharacters from user-supplied strings to prevent ReDoS.
 */
export function escapeRegex(value) {
  return String(value).replace(/[.*+?^${}()|[\]\\]/g, "\\$&");
}
