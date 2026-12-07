# JoyEvents / Eventoza Security Checklist

## Authentication & Login
- [x] Existing login UI, fields, API endpoints, and user experience preserved
- [x] No MFA, 2FA, OTP, or biometric flows added
- [x] Passwords hashed with `bcryptjs` (cost factor 12 on new/reset passwords) and compared via `bcrypt.compare`
- [x] Generic login error (`"Invalid email or password."`) prevents user enumeration
- [x] Rate limiting applied to `POST /api/auth/login` (`authLoginLimiter`, skips successful logins)
- [x] Rate limiting applied to `/register`, `/forgot-password`, `/reset-password`, `/change-password` (`authSensitiveLimiter`)
- [x] Password reset tokens hashed with SHA-256 before database storage

## JWT & Token Handling
- [x] JWT signing and verification pinned to `HS256`
- [x] Minimal JWT payload (`sub`, `role`) — no passwords or secrets
- [x] Expired and invalid tokens rejected with `401`
- [x] Flutter stores tokens in `FlutterSecureStorage` and clears on `401`
- [x] React clears stale session on `401`/`403` from `/api/auth/me`
- [x] No tokens or passwords logged in backend, React, or Flutter

## Authorization & API Hardening
- [x] `helmet` security headers enabled (`X-Powered-By` disabled)
- [x] `express-mongo-sanitize` and `hpp` enabled globally
- [x] General `/api` rate limiter (`apiLimiter`) enabled
- [x] Admin-only routes in `settings.js` protected with `requireRole("admin")`
- [x] Duplicate un-role-guarded `approve`/`reject` routes removed from `bookings.js`
- [x] `User.toJSON` strips `passwordHash`, `resetPasswordToken`, `resetPasswordExpires`, `fcmTokens`
- [x] `updateUser` validates allowed roles (`user`, `merchant`) and statuses (`active`, `deactivated`)
- [x] RegExp input escaped in `services.js` category filter
- [x] `/health` endpoint no longer leaks internal counts or error details

## Environment Variables Required in Production
- `MONGO_URI` — MongoDB connection string
- `JWT_SECRET` — Strong, high-entropy random secret (at least 32+ characters)
- `ALLOWED_ORIGINS` — Comma-separated list of allowed frontend origins (e.g., `https://yourdomain.com`)
- `NODE_ENV=production` — Enables production `/health` redaction and HTTPS enforcement
- `FORCE_HTTPS=true` — Redirects plain HTTP requests to HTTPS when behind a TLS proxy
