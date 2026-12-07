import express from "express";
import { verifyToken, requireRole } from "../middleware/auth.js";
import { upload } from "../utils/upload.js";
import * as settingsController from "../controllers/settingsController.js";

const router = express.Router();

router.get("/platform", settingsController.getPlatformSettings);
router.post("/platform", verifyToken, requireRole("admin"), settingsController.savePlatformSettings);
router.get("/commission", settingsController.getCommissionRate);
router.post("/commission", verifyToken, requireRole("admin"), settingsController.saveCommissionRate);
router.get("/homepage", settingsController.getHomepageSettings);
router.post("/homepage", verifyToken, requireRole("admin"), settingsController.saveHomepageSettings);
router.post("/upload-image", verifyToken, requireRole("admin", "merchant"), upload.single("image"), settingsController.uploadImage);

export default router;
