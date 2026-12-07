import "dotenv/config";
import express from "express";
import cors from "cors";
import helmet from "helmet";
import mongoSanitize from "express-mongo-sanitize";
import hpp from "hpp";
import dotenv from "dotenv";
import { fileURLToPath } from "url";
import { dirname, resolve } from "path";
import { existsSync } from "fs";
import { apiLimiter } from "./middleware/security.js";
import authRoutes from "./routes/auth.js";
import merchantRoutes from "./routes/merchant.js";
import bookingRoutes from "./routes/bookings.js";
import eventRoutes from "./routes/events.js";
import serviceRoutes from "./routes/services.js";
import categoryRoutes from "./routes/categories.js";
import notificationRoutes from "./routes/notifications.js";
import earningsRoutes from "./routes/earnings.js";
import marketingRoutes from "./routes/marketing.js";
import analyticsRoutes from "./routes/analytics.js";
import favoriteRoutes from "./routes/favorites.js";
import settingsRoutes from "./routes/settings.js";
import contactRoutes from "./routes/contact.js";
import recommendationRoutes from "./routes/recommendations.js";
import referralRoutes from "./routes/referrals.js";
import customServiceRoutes from "./routes/customServiceRequests.js";
import aiRoutes from "./routes/ai.js";
import { connectDB } from "./config/db.js";
import { getSmtpConfig, isSmtpConfigured } from "./utils/sendEmail.js";
import { emitResourceChanged, setupRealtime } from "./realtime.js";

const __filename = fileURLToPath(import.meta.url);
const __dirname = dirname(__filename);

dotenv.config({ path: resolve(__dirname, "../.env") });
if (!process.env.MONGO_URI) {
  const rootEnv = resolve(__dirname, "../../.env");
  dotenv.config({ path: rootEnv });
}

const app = express();
const PORT = process.env.PORT || 5000;
const isProduction = process.env.NODE_ENV === "production";

app.set("trust proxy", 1);
app.disable("x-powered-by");

// Enforce HTTPS in production when behind a TLS-terminating proxy
if (isProduction && process.env.FORCE_HTTPS === "true") {
  app.use((req, res, next) => {
    if (req.secure || req.headers["x-forwarded-proto"] === "https") {
      return next();
    }
    return res.redirect(301, `https://${req.headers.host}${req.originalUrl}`);
  });
}

// Security HTTP headers
app.use(
  helmet({
    crossOriginResourcePolicy: { policy: "cross-origin" },
  })
);

app.use(cors({
  origin: (origin, callback) => {
    const allowed = process.env.ALLOWED_ORIGINS;
    if (!allowed) {
      return callback(null, true);
    }
    const list = allowed.split(",").map(o => o.trim()).filter(Boolean);
    if (!origin || list.includes(origin)) {
      return callback(null, true);
    }
    return callback(new Error("CORS: origin not allowed"));
  },
  credentials: true,
}));
app.use(express.json({ limit: "10mb" }));
app.use(express.urlencoded({ limit: "10mb", extended: true }));
app.use(mongoSanitize());
app.use(hpp());
app.use("/api", apiLimiter);
app.use((req, res, next) => {
  res.on("finish", () => {
    if (!["POST", "PATCH", "PUT", "DELETE"].includes(req.method)) return;
    if (res.statusCode < 200 || res.statusCode >= 400) return;
    if (!req.originalUrl.startsWith("/api/")) return;

    const [resource = "unknown"] = req.originalUrl.replace(/^\/api\//, "").split("/");
    emitResourceChanged({
      resource,
      action: req.method.toLowerCase(),
      actorId: req.user?._id,
    });
  });
  next();
});

// Serve uploaded images as static files
app.use("/uploads", express.static(resolve(__dirname, "../uploads")));

app.get("/health", async (_req, res) => {
  try {
    const health = {
      status: "ok",
      uptime: process.uptime(),
      timestamp: new Date().toISOString(),
    };

    if (!isProduction) {
      health.environment = {
        nodeEnv: process.env.NODE_ENV,
        port: process.env.PORT,
        hasMongoUri: !!process.env.MONGO_URI,
        hasJwtSecret: !!process.env.JWT_SECRET,
      };
    }

    try {
      const mongoose = await import("mongoose");
      health.database =
        mongoose.default.connection.readyState === 1 ? "connected" : "disconnected";
    } catch {
      health.database = "error";
    }

    res.json(health);
  } catch {
    res.status(500).json({
      status: "error",
      uptime: process.uptime(),
    });
  }
});

app.use("/api/auth", authRoutes);
app.use("/api/bookings", bookingRoutes);
app.use("/api/events", eventRoutes);
app.use("/api/services", serviceRoutes);
app.use("/api/categories", categoryRoutes);
app.use("/api/notifications", notificationRoutes);
app.use("/api/earnings", earningsRoutes);
app.use("/api/marketing", marketingRoutes);
app.use("/api/analytics", analyticsRoutes);
app.use("/api/favorites", favoriteRoutes);
app.use("/api/settings", settingsRoutes);
app.use("/api/contact", contactRoutes);
app.use("/api/recommendations", recommendationRoutes);
app.use("/api/merchant", merchantRoutes);
app.use("/api/referrals", referralRoutes);
app.use("/api/custom-service-requests", customServiceRoutes);
app.use("/api/ai", aiRoutes);

if (process.env.SERVE_FRONTEND === "true") {
  const frontendDist = resolve(__dirname, "../../frontend/dist");
  if (existsSync(frontendDist)) {
    app.use(express.static(frontendDist));
    app.get("*", (_req, res) => {
      res.sendFile(resolve(frontendDist, "index.html"));
    });
    console.log("Serving frontend from:", frontendDist);
  }
}

// Global error handler — prevents stack traces or internal errors from leaking
app.use((err, _req, res, _next) => {
  if (err?.message?.startsWith("CORS:")) {
    return res.status(403).json({ error: "Origin not allowed" });
  }
  if (err?.name === "MulterError" || err?.message?.includes("Invalid image format")) {
    return res.status(400).json({ error: err.message });
  }
  console.error("[API ERROR]", err?.message || "Unexpected error");
  return res.status(err?.status || 500).json({ error: "Internal server error" });
});

async function logSmtpStatus() {
  if (!isSmtpConfigured()) {
    console.warn("[email] SMTP_USER / SMTP_PASS not set — password reset emails will fail");
    return;
  }
  const { user, host, port } = getSmtpConfig();
  try {
    const nodemailer = (await import("nodemailer")).default;
    const { pass, secure } = getSmtpConfig();
    const t = nodemailer.createTransport({
      host,
      port,
      secure,
      auth: { user, pass },
      requireTLS: !secure && port === 587,
    });
    await t.verify();
    console.log(`[email] SMTP ready (${user} via ${host}:${port})`);
  } catch (err) {
    console.error(
      `[email] SMTP login failed for ${user} — regenerate a Gmail App Password and update SMTP_PASS in backend/.env`
    );
    console.error(`[email] ${err.message}`);
  }
}

async function migrateLegacyWalletTransactions() {
  try {
    const Transaction = (await import("./models/Transaction.js")).default;

    // Fix legacy booking payments saved as withdrawal
    const bookingTxResult = await Transaction.updateMany(
      {
        type: "withdrawal",
        description: { $regex: /^Paid for booking/i }
      },
      { $set: { type: "booking_payment" } }
    );

    // Fix legacy deposits saved as refund
    const depositTxResult = await Transaction.updateMany(
      {
        type: "refund",
        description: { $regex: /^Wallet deposit/i }
      },
      { $set: { type: "deposit" } }
    );

    // Fix referral_bonus records incorrectly saved as booking_payment or withdrawal
    const referralFixResult = await Transaction.updateMany(
      {
        type: { $in: ["booking_payment", "withdrawal"] },
        description: { $regex: /^Referral bonus/i }
      },
      { $set: { type: "referral_bonus" } }
    );

    // Fix refund records incorrectly saved as booking_payment or withdrawal
    const refundFixResult = await Transaction.updateMany(
      {
        type: { $in: ["booking_payment", "withdrawal"] },
        description: { $regex: /^Refund for/i }
      },
      { $set: { type: "refund" } }
    );

    const total = bookingTxResult.modifiedCount + depositTxResult.modifiedCount +
      referralFixResult.modifiedCount + refundFixResult.modifiedCount;
    if (total > 0) {
      console.log(
        `[migration] Wallet transaction types fixed: ${bookingTxResult.modifiedCount} booking payments, ` +
        `${depositTxResult.modifiedCount} deposits, ${referralFixResult.modifiedCount} referral bonuses, ` +
        `${refundFixResult.modifiedCount} refunds.`
      );
    }
  } catch (e) {
    console.error("[migration] Legacy wallet transaction migration error:", e.message);
  }
}

async function start() {
  try {
    await connectDB();
    await migrateLegacyWalletTransactions();
    logSmtpStatus().catch(() => {});

    const server = app.listen(PORT, "0.0.0.0", () => {
      console.log(`API server running on http://0.0.0.0:${PORT}`);
    });
    setupRealtime(server);
    
    server.on("error", (err) => {
      if (err && err.code === "EADDRINUSE") {
        console.error(`Port ${PORT} is already in use.`);
        process.exit(1);
      } else {
        console.error("Server error:", err);
      }
    });

    process.on("uncaughtException", (err) => {
      console.error("Uncaught Exception (server kept alive):", err?.message || err);
    });
    process.on("unhandledRejection", (reason) => {
      console.error("Unhandled Rejection (server kept alive):", reason?.message || reason);
    });
  } catch (error) {
    console.error("Failed to start server:", error);
  }
}

start();

process.on('uncaughtException', (error) => {
  console.error('Uncaught Exception:', error);
});

process.on('unhandledRejection', (reason, promise) => {
  console.error('Unhandled Rejection at:', promise, 'reason:', reason);
});
