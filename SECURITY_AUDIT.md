# JoyEvents / Eventoza Final Security Audit

**Date:** 2026-12-07  
**Scope:** Final Security Review of Node.js/Express Backend, React Frontend, and Flutter Mobile App  
**Constraint:** Existing login UI, login model, API structure, and role-based experience preserved (no MFA, 2FA, OTP, or biometric login added; JWT storage in React kept in `localStorage`).

---

## 1. Final Security Status Matrix

| Category | Status | Summary |
| :--- | :--- | :--- |
| **1. Security Headers & Helmet** | **FIXED** | `helmet` (`crossOriginResourcePolicy: "cross-origin"`), `x-powered-by` disabled, `trust proxy` enabled. |
| **2. CORS Policy** | **FIXED** | Supports strict `ALLOWED_ORIGINS` allowlist with `credentials: true` (dev fallback only when `ALLOWED_ORIGINS` is unset). |
| **3. Rate Limiting** | **FIXED** | `authLoginLimiter` (`skipSuccessfulRequests: true`), `authSensitiveLimiter`, and general `apiLimiter` active. |
| **4. Password Security** | **SECURE / FIXED** | `bcryptjs` (cost 12 for new/reset passwords), `bcrypt.compare`, `User.toJSON` strips `passwordHash`, SHA-256 hashed reset tokens with 1h expiry. |
| **5. Login Error & Input Hardening** | **FIXED** | Strict string type checks on `email`/`password`/`token`; generic `"Invalid email or password."` response. |
| **6. JWT Security** | **FIXED** | `HS256` pinned on `jwt.sign` & `jwt.verify`, minimal `{ sub, role }` payload, fail-closed on missing `JWT_SECRET`, `TokenExpiredError` handled cleanly. |
| **7. Role & RBAC Authorization** | **FIXED** | `requireRole` enforced on admin/merchant endpoints, `settings.js` POST routes locked to `admin` (`upload-image` to `admin`/`merchant`), duplicate unguarded `bookings.js` routes removed, `updateUser` role/status allowlisted. |
| **8. IDOR / Access Control** | **SECURE** | All parameterized routes (`:id`, `:userId`, `:ticketId`, etc.) verified to check ownership or admin role (`bookings`, `events`, `services`, `contact`, `notifications`, `categories`, `merchant`). |
| **9. Mass Assignment** | **SECURE / FIXED** | No `Model.create(req.body)` or `findByIdAndUpdate(..., req.body)` found; `updateUser` and `updateProfile` use explicit field allowlists. |
| **10. MongoDB & NoSQL Injection** | **FIXED** | `express-mongo-sanitize` + `hpp` active globally; `escapeRegex()` applied on dynamic regex filters; string type checks on auth inputs. |
| **11. React XSS & Session Handling** | **SECURE / FIXED** | 0 `dangerouslySetInnerHTML` usages; `AuthContext` clears `localStorage` on `401`/`403` from `/api/auth/me`. |
| **12. File Upload Security** | **FIXED** | Memory storage, MIME allowlist, 10 MB limit, and `settingsController.uploadImage` local fallback now derives extension strictly from allowlisted MIME types (no `originalname` extension trust). |
| **13. Error Handling & Logging** | **FIXED** | Global Express error handler prevents stack leaks; removed `details: error.message` from booking cancellation 500s; `/health` redacted in production; zero tokens/passwords logged. |
| **14. Flutter Security** | **SECURE** | `FlutterSecureStorage` used for `auth_token` (no `SharedPreferences`), no `badCertificateCallback`, no token/password logging, 401 clears stored token. |
| **15. Firebase Security** | **SECURE** | No Firebase Admin credentials in `frontend/` or `mobile/`; Admin SDK initialized only on backend via env/path. |
| **16. Dependency Vulnerabilities** | **NEEDS REVIEW** | Non-breaking `npm audit fix` applied (backend: 20 → 3; frontend: 12 → 9). Remaining items require major breaking upgrades or package replacement (`cloudinary@2`, `nodemailer@10`, `react-router-dom@7`, `zod@4`, `xlsx`, `vitest@5`). |
| **17. MFA / 2FA / OTP** | **NOT APPLICABLE** | Intentionally excluded per project requirements. |

---

## 2. Dependency Audit Details

### Backend (`npm audit --omit=dev` after safe `npm audit fix`)
- **Upgraded:** 29 transitive packages via non-breaking `npm audit fix` (reduced production vulnerabilities from 20 to 3).
- **Intentionally Not Upgraded:**
  - `cloudinary` (`<2.7.0`, high) — fix requires `cloudinary@2.11.0` (major breaking change).
  - `nodemailer` (`<=10.1.3`, high) — fix requires `nodemailer@10.6.4` (major breaking change).
  - `qs` (`2.2.5 - 6.16.0`, moderate) — transitive dependency.

### Frontend (`npm audit` after safe `npm audit fix`)
- **Upgraded:** 23 packages via non-breaking `npm audit fix` (reduced total vulnerabilities from 12 to 9).
- **Intentionally Not Upgraded:**
  - `react-router-dom` / `react-router` (high) — fix requires `react-router-dom@7.18.7` (major breaking change).
  - `zod` (high) — fix requires `zod@4.6.7` (major breaking change).
  - `xlsx` (high) — no upstream fix available; consider migrating to `exceljs` or server-side export.
  - `vitest` / `@vitest/mocker` / `tinypool` (moderate/critical, **devDependencies only**, not shipped in production bundle) — fix requires `vitest@5.1.2`.
  - `postcss-selector-parser` via `@tailwindcss/typography` (moderate, build-time CSS tooling).

---

## 3. Manual Testing Recommended Against Live MongoDB
- End-to-end login with live DB accounts (`user`, `merchant`, `admin`), account lockout/rate-limit threshold verification (16th failed login returns `429`), password reset email link flow, and Flutter app login/logout against the deployed backend.
