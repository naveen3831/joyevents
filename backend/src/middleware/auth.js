import jwt from "jsonwebtoken";
import User from "../models/User.js";

export async function verifyToken(req, res, next) {
  try {
    const header = req.headers.authorization || "";
    if (!header.startsWith("Bearer ")) {
      return res.status(401).json({ error: "Unauthorized" });
    }
    const token = header.slice(7).trim();
    if (!token) return res.status(401).json({ error: "Unauthorized" });

    const secret = process.env.JWT_SECRET;
    if (!secret) {
      return res.status(500).json({ error: "Authentication service misconfigured" });
    }

    const payload = jwt.verify(token, secret, { algorithms: ["HS256"] });
    if (!payload || !payload.sub) {
      return res.status(401).json({ error: "Unauthorized" });
    }

    const user = await User.findById(payload.sub).select(
      "_id name email role status mobile avatar merchantStatus merchantDetails quotationAmount maxEvents maxServices walletBalance referralCode"
    );
    if (!user) return res.status(401).json({ error: "Unauthorized" });
    if (user.status === "deactivated") {
      return res.status(403).json({
        error: "Your account has been deactivated. Please contact the administrator.",
      });
    }
    if (user.role === "merchant" && !user.merchantStatus) {
      if (user.merchantDetails && user.merchantDetails.businessName) {
        user.merchantStatus =
          user.quotationAmount > 0 ? "quotation_sent" : "details_submitted";
      } else {
        user.merchantStatus = "details_pending";
      }
    }
    req.user = user;
    next();
  } catch (err) {
    if (err?.name === "TokenExpiredError") {
      return res.status(401).json({ error: "Session expired. Please sign in again." });
    }
    return res.status(401).json({ error: "Unauthorized" });
  }
}

export function requireRole(...roles) {
  return (req, res, next) => {
    if (!req.user) return res.status(401).json({ error: "Unauthorized" });
    if (!roles.includes(req.user.role)) {
      return res.status(403).json({ error: "Forbidden" });
    }
    next();
  };
}
