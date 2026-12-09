import dotenv from "dotenv";
import bcrypt from "bcryptjs";
import mongoose from "mongoose";
import { connectDB } from "../src/config/db.js";
import User from "../src/models/User.js";

dotenv.config();

async function run() {
  await connectDB();

  // ── Seed admin user ──────────────────────────────────────────────────────
  const email    = process.env.ADMIN_EMAIL    || "admin@gmail.com";
  const name     = process.env.ADMIN_NAME     || "Admin";
  const password = process.env.ADMIN_PASSWORD || "Admin@123";

  const existing = await User.findOne({ email });
  if (existing) {
    const passwordHash = await bcrypt.hash(password, 10);
    existing.name         = name;
    existing.passwordHash = passwordHash;
    existing.role         = "admin";
    await existing.save();
    console.log("Admin user updated:", email);
  } else {
    const passwordHash = await bcrypt.hash(password, 10);
    await User.create({ name, email, passwordHash, role: "admin" });
    console.log("Admin user created:", email);
  }

  // ── Seed verification user ───────────────────────────────────────────────
  const verifyEmail    = "verification@gmail.com";
  const verifyName     = "Verification User";
  const verifyPassword = "verify@123";

  const existingVerify = await User.findOne({ email: verifyEmail });
  if (existingVerify) {
    const passwordHash = await bcrypt.hash(verifyPassword, 10);
    existingVerify.name         = verifyName;
    existingVerify.passwordHash = passwordHash;
    existingVerify.role         = "user";
    await existingVerify.save();
    console.log("Verification user updated:", verifyEmail);
  } else {
    const passwordHash = await bcrypt.hash(verifyPassword, 10);
    await User.create({ name: verifyName, email: verifyEmail, passwordHash, role: "user" });
    console.log("Verification user created:", verifyEmail);
  }

  await mongoose.connection.close();
  process.exit(0);
}

run().catch(async (err) => {
  console.error("Seed error:", err?.message || err);
  try { await mongoose.connection.close(); } catch {}
  process.exit(1);
});
