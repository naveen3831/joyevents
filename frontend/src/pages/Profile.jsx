import { motion } from "framer-motion";
import { User, Edit2, Save, X, Shield, Store, UserCircle, Wallet, Gift, Sparkles, Calendar, ShieldCheck, Mail, CheckCircle, LogOut, ChevronRight, Ticket, Heart, Settings as SettingsIcon, HelpCircle, FileText, Trash2, Megaphone, BarChart3, QrCode, Inbox } from "lucide-react";
import { apiDeleteSelfAccount, apiCancelAccountDeletion } from "@/lib/api";
import { Button } from "@/components/ui/button";
import { Input } from "@/components/ui/input";
import { useEffect, useState } from "react";
import { useAuth } from "@/contexts/AuthContext";
import { toast } from "sonner";
import { API_URL } from "@/lib/config";
import { sanitizeNameInput, validateName, NAME_MAX_LENGTH, NAME_HINT } from "@/lib/validation";
import { Link, useNavigate } from "react-router-dom";
import { clearSession } from "@/lib/session";
import {
  AlertDialog,
  AlertDialogAction,
  AlertDialogCancel,
  AlertDialogContent,
  AlertDialogDescription,
  AlertDialogFooter,
  AlertDialogHeader,
  AlertDialogTitle,
} from "@/components/ui/alert-dialog";

const Profile = () => {
    const navigate = useNavigate();
    const { user, token, updateUser, setIsLoggedIn, setToken, setUser } = useAuth();
    const [editing, setEditing] = useState(false);
    const [name, setName] = useState("");
    const [loading, setLoading] = useState(false);
    const [showLogoutModal, setShowLogoutModal] = useState(false);
    const [showDeleteModal, setShowDeleteModal] = useState(false);
    const [deletePassword, setDeletePassword] = useState("");
    const [deleteReason, setDeleteReason] = useState("");
    const [deleteConfirmText, setDeleteConfirmText] = useState("");
    const [deleteLoading, setDeleteLoading] = useState(false);

    const handleRequestDeletion = async () => {
        if (!deletePassword) {
            toast.error("Please enter your password to confirm");
            return;
        }
        if (deleteConfirmText.trim().toUpperCase() !== "DELETE") {
            toast.error("Please type DELETE in capital letters to confirm");
            return;
        }
        setDeleteLoading(true);
        try {
            await apiDeleteSelfAccount(deletePassword, token, deleteReason.trim());
            updateUser({ deletionRequestStatus: "pending", deletionRequestReason: deleteReason.trim() });
            toast.success("Account deletion request submitted. Pending admin approval.");
            setShowDeleteModal(false);
            setDeletePassword("");
            setDeleteReason("");
            setDeleteConfirmText("");
        } catch (err) {
            toast.error(err?.message || "Failed to submit deletion request");
        } finally {
            setDeleteLoading(false);
        }
    };

    const handleCancelDeletion = async () => {
        setDeleteLoading(true);
        try {
            await apiCancelAccountDeletion(token);
            updateUser({ deletionRequestStatus: "none", deletionRequestReason: "" });
            toast.success("Account deletion request cancelled.");
        } catch (err) {
            toast.error(err?.message || "Failed to cancel deletion request");
        } finally {
            setDeleteLoading(false);
        }
    };

    const handleLogout = () => {
        sessionStorage.setItem("forceLoginNoRedirect", "1");
        setIsLoggedIn(false);
        setToken(null);
        setUser(null);
        localStorage.removeItem("token");
        localStorage.removeItem("user");
        localStorage.removeItem("role");
        localStorage.removeItem("authReturnTo");
        clearSession();
        sessionStorage.removeItem("bookingReturnTo");
        navigate("/login", { replace: true });
    };

    useEffect(() => {
        if (user) {
            setName(user.name || "");
        }
    }, [user]);

    const handleSave = async () => {
        const sanitizedName = sanitizeNameInput(name);
        if (!sanitizedName.trim()) {
            toast.error("Name cannot be empty");
            return;
        }
        const validationError = validateName(sanitizedName);
        if (validationError) {
            toast.error(validationError);
            return;
        }
        setLoading(true);
        try {
            setName(sanitizedName);
            const res = await fetch(`${API_URL}/api/auth/profile`, {
                method: "PATCH",
                headers: {
                    "Content-Type": "application/json",
                    Authorization: `Bearer ${token}`
                },
                body: JSON.stringify({ name: name.trim() })
            });
            const responseText = await res.text();
            let data;
            try {
                data = JSON.parse(responseText);
            } catch {
                throw new Error('Invalid response from server');
            }
            if (!res.ok) {
                throw new Error(data?.error || "Failed to update profile");
            }
            updateUser(data.user);
            setEditing(false);
            toast.success("Profile updated successfully!");
        } catch (e) {
            toast.error(e?.message || "Failed to update profile");
        } finally {
            setLoading(false);
        }
    };

    const handleCancel = () => {
        setName(user?.name || "");
        setEditing(false);
    };

    const getRoleBadge = (role) => {
        switch (role) {
            case "admin":
                return (
                    <span className="inline-flex items-center gap-1.5 px-3 py-1 rounded-md text-xs font-semibold bg-rose-500/10 text-rose-600 dark:text-rose-400 border border-rose-500/20 shrink-0">
                        <Shield className="h-3.5 w-3.5" /> Administrator
                    </span>
                );
            case "merchant":
                return (
                    <span className="inline-flex items-center gap-1.5 px-3 py-1 rounded-md text-xs font-semibold bg-blue-500/10 text-blue-600 dark:text-blue-400 border border-blue-500/20 shrink-0">
                        <Store className="h-3.5 w-3.5" /> Merchant / Organiser
                    </span>
                );
            default:
                return (
                    <span className="inline-flex items-center gap-1.5 px-3 py-1 rounded-md text-xs font-semibold bg-emerald-500/10 text-emerald-600 dark:text-emerald-400 border border-emerald-500/20 shrink-0">
                        <UserCircle className="h-3.5 w-3.5" /> Verified Customer
                    </span>
                );
        }
    };

    if (!user) {
        return (
            <div className="flex items-center justify-center min-h-[300px] text-xs text-muted-foreground">
                Loading profile...
            </div>
        );
    }

    return (
        <div className="w-full min-w-0 font-sans">
            <motion.div initial={{ opacity: 0, y: 10 }} animate={{ opacity: 1, y: 0 }} transition={{ duration: 0.2 }} className="w-full space-y-5">
                
                {/* Page Title Header (Solid dark title, compact line spacing) */}
                <div className="mb-4">
                    <h1 className="font-semibold text-2xl sm:text-3xl text-foreground tracking-tight">
                        Account Profile
                    </h1>
                    <p className="text-muted-foreground text-xs sm:text-sm mt-1">
                        Manage your account information and preferences.
                    </p>
                </div>

                {/* Main Compact Outer Card */}
                <div className="rounded-xl border border-border/70 bg-card p-5 sm:p-6 shadow-xs space-y-5">
                    
                    {/* Compact Profile Summary Banner (Height ~100px-115px) */}
                    <div className="flex flex-col sm:flex-row items-start sm:items-center justify-between gap-4 p-4 sm:p-5 rounded-lg border border-border/80 bg-slate-50/80 dark:bg-slate-900/60 min-h-[100px]">
                        <div className="flex items-center gap-3.5 min-w-0">
                            <div className="h-14 w-14 rounded-full bg-primary/10 border border-primary/20 flex items-center justify-center text-primary text-xl font-bold shrink-0 overflow-hidden">
                                {user.avatar ? (
                                    <img
                                        src={user.avatar}
                                        alt={user.name}
                                        className="h-full w-full object-cover rounded-full"
                                    />
                                ) : (
                                    user.name ? user.name.slice(0, 2).toUpperCase() : "U"
                                )}
                            </div>
                            <div className="min-w-0">
                                <h2 className="font-semibold text-lg text-foreground leading-tight truncate">{user.name}</h2>
                                <p className="text-xs text-muted-foreground flex items-center gap-1.5 mt-1 truncate">
                                    <Mail className="h-3.5 w-3.5 text-muted-foreground/70 shrink-0" />
                                    <span>{user.email}</span>
                                </p>
                            </div>
                        </div>
                        <div>
                            {getRoleBadge(user.role)}
                        </div>
                    </div>

                    {/* Personal Details Form Section */}
                    <div className="space-y-4">
                        <div className="flex items-center gap-2 border-b border-border/60 pb-2.5">
                            <ShieldCheck className="h-4.5 w-4.5 text-primary" />
                            <h3 className="font-semibold text-base text-foreground">Personal Details</h3>
                        </div>

                        <div className="grid grid-cols-1 md:grid-cols-2 gap-4">
                            
                            {/* Display Name Field */}
                            <div className="space-y-1.5">
                                <label className="block text-[11px] font-bold text-muted-foreground uppercase tracking-wider">
                                    Display Name
                                </label>
                                {editing ? (
                                    <div className="space-y-1.5">
                                        <div className="flex items-center gap-2">
                                            <Input
                                                value={name}
                                                onChange={(e) => setName(sanitizeNameInput(e.target.value))}
                                                placeholder="Enter your name"
                                                maxLength={NAME_MAX_LENGTH}
                                                className="flex-1 h-10 bg-background border-border text-xs rounded-md"
                                                disabled={loading}
                                            />
                                            <Button
                                                size="sm"
                                                onClick={handleSave}
                                                disabled={loading || !name.trim()}
                                                className="bg-primary text-primary-foreground hover:bg-primary/90 h-10 px-3.5 text-xs font-semibold rounded-md"
                                            >
                                                <Save className="h-3.5 w-3.5 mr-1" /> Save
                                            </Button>
                                            <Button
                                                size="sm"
                                                variant="outline"
                                                onClick={handleCancel}
                                                disabled={loading}
                                                className="h-10 px-3 rounded-md border-border"
                                            >
                                                <X className="h-3.5 w-3.5" />
                                            </Button>
                                        </div>
                                        <p className="text-[10px] text-muted-foreground">{NAME_HINT}</p>
                                    </div>
                                ) : (
                                    <div className="flex items-center justify-between gap-3 px-3.5 py-2.5 rounded-lg border border-border/80 bg-muted/20 h-11">
                                        <span className="text-xs font-semibold text-foreground truncate">{user.name}</span>
                                        <Button
                                            size="sm"
                                            variant="ghost"
                                            onClick={() => setEditing(true)}
                                            className="h-7 px-2.5 text-xs font-semibold text-primary hover:bg-primary/10 rounded-md shrink-0"
                                        >
                                            <Edit2 className="h-3.5 w-3.5 mr-1" /> Edit
                                        </Button>
                                    </div>
                                )}
                            </div>

                            {/* Email Field */}
                            <div className="space-y-1.5">
                                <label className="block text-[11px] font-bold text-muted-foreground uppercase tracking-wider">
                                    Email Address
                                </label>
                                <div className="flex items-center justify-between gap-3 px-3.5 py-2.5 rounded-lg border border-border/80 bg-muted/20 h-11">
                                    <span className="text-xs font-medium text-foreground truncate">{user.email}</span>
                                    <span className="inline-flex items-center gap-1 text-[11px] font-semibold text-emerald-600 dark:text-emerald-400 bg-emerald-500/10 px-2 py-0.5 rounded-md shrink-0">
                                        <CheckCircle className="h-3 w-3" /> Verified
                                    </span>
                                </div>
                            </div>
                        </div>
                    </div>

                    {/* Quick Shortcuts & Rewards Grid */}
                    <div className="space-y-3.5 pt-4 border-t border-border/60">
                        <div className="flex items-center gap-2 pb-0.5">
                            <Sparkles className="h-4.5 w-4.5 text-purple-500" />
                            <h3 className="font-semibold text-base text-foreground">Quick Shortcuts & Rewards</h3>
                        </div>

                        <div className="grid grid-cols-1 sm:grid-cols-3 gap-3.5">
                            <Link
                                to={
                                    user?.role === "admin" ? "/admin-dashboard/payments" :
                                    user?.role === "merchant" ? "/merchant-dashboard/earnings" :
                                    "/customer-dashboard/wallet"
                                }
                                className="group p-3.5 rounded-lg border border-border/70 bg-card hover:border-emerald-500/50 hover:bg-emerald-500/5 transition-all shadow-xs flex items-center gap-3"
                            >
                                <div className="h-10 w-10 rounded-md bg-emerald-500/15 text-emerald-600 dark:text-emerald-400 flex items-center justify-center shrink-0 group-hover:scale-105 transition-transform">
                                    <Wallet className="h-4.5 w-4.5" />
                                </div>
                                <div className="min-w-0">
                                    <h4 className="text-xs font-bold text-foreground group-hover:text-emerald-600 transition-colors truncate">
                                        {user?.role === "admin" ? "Payments & Wallet" : user?.role === "merchant" ? "Earnings & Wallet" : "My Wallet"}
                                    </h4>
                                    <p className="text-[11px] text-muted-foreground font-medium mt-0.5 truncate">
                                        {user?.role === "customer" ? `Balance: ₹${user?.walletBalance || 0}` : "View financial transactions"}
                                    </p>
                                </div>
                            </Link>

                            <Link
                                to={
                                    user?.role === "admin" ? "/admin-dashboard/referrals" :
                                    user?.role === "merchant" ? "/merchant-dashboard/referrals" :
                                    "/customer-dashboard/referral"
                                }
                                className="group p-3.5 rounded-lg border border-border/70 bg-card hover:border-pink-500/50 hover:bg-pink-500/5 transition-all shadow-xs flex items-center gap-3"
                            >
                                <div className="h-10 w-10 rounded-md bg-pink-500/15 text-pink-600 dark:text-pink-400 flex items-center justify-center shrink-0 group-hover:scale-105 transition-transform">
                                    <Gift className="h-4.5 w-4.5" />
                                </div>
                                <div className="min-w-0">
                                    <h4 className="text-xs font-bold text-foreground group-hover:text-pink-600 transition-colors truncate">Referrals & Rewards</h4>
                                    <p className="text-[11px] text-muted-foreground font-medium mt-0.5 truncate">Invite & reward programs</p>
                                </div>
                            </Link>

                            <Link
                                to={
                                    user?.role === "admin" ? "/admin-dashboard/ai-recommendations" :
                                    user?.role === "merchant" ? "/merchant-dashboard/ai-recommendations" :
                                    "/customer-dashboard/ai-recommendations"
                                }
                                className="group p-3.5 rounded-lg border border-border/70 bg-card hover:border-purple-500/50 hover:bg-purple-500/5 transition-all shadow-xs flex items-center gap-3"
                            >
                                <div className="h-10 w-10 rounded-md bg-purple-500/15 text-purple-600 dark:text-purple-400 flex items-center justify-center shrink-0 group-hover:scale-105 transition-transform">
                                    <Sparkles className="h-4.5 w-4.5" />
                                </div>
                                <div className="min-w-0">
                                    <h4 className="text-xs font-bold text-foreground group-hover:text-purple-600 transition-colors truncate">AI Picks</h4>
                                    <p className="text-[11px] text-muted-foreground font-medium mt-0.5 truncate">Smart recommendations</p>
                                </div>
                            </Link>
                        </div>
                    </div>

                    {/* Merchant Tools & Pages (All remaining merchant pages) */}
                    {user?.role === "merchant" && (
                        <div className="space-y-3.5 pt-4 border-t border-border/60">
                            <div className="flex items-center gap-2 pb-0.5">
                                <Store className="h-4.5 w-4.5 text-primary" />
                                <h3 className="font-semibold text-base text-foreground">Merchant Tools & Pages</h3>
                            </div>
                            <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-3 gap-2.5">
                                {[
                                    { to: "/merchant-dashboard/marketing", label: "Marketing Tools", icon: Megaphone },
                                    { to: "/merchant-dashboard/ai-recommendations", label: "AI Reach Stats", icon: Sparkles },
                                    { to: "/merchant-dashboard/analytics", label: "Event Analytics", icon: BarChart3 },
                                    { to: "/merchant-dashboard/qr-codes", label: "QR Codes", icon: QrCode },
                                    { to: "/merchant-dashboard/inbox", label: "Inbox", icon: Inbox },
                                    { to: "/merchant-dashboard/ticket-validation", label: "Ticket Validation", icon: Ticket },
                                    { to: "/merchant-dashboard/settings", label: "Settings", icon: SettingsIcon },
                                ].map((item) => {
                                    const Icon = item.icon;
                                    return (
                                        <Link
                                            key={item.to}
                                            to={item.to}
                                            className="flex items-center justify-between px-3.5 py-3 rounded-xl border border-border/70 bg-card hover:bg-secondary/50 hover:border-primary/40 transition-all"
                                        >
                                            <div className="flex items-center gap-3 min-w-0">
                                                <div className="h-8 w-8 rounded-lg bg-primary/10 text-primary flex items-center justify-center shrink-0">
                                                    <Icon className="h-4 w-4" />
                                                </div>
                                                <span className="text-sm font-medium text-foreground truncate">{item.label}</span>
                                            </div>
                                            <ChevronRight className="h-4 w-4 text-muted-foreground/60 shrink-0" />
                                        </Link>
                                    );
                                })}
                            </div>
                        </div>
                    )}

                    {/* Account Options & Shortcuts */}
                    <div className="space-y-3.5 pt-4 border-t border-border/60">
                        <div className="flex items-center gap-2 pb-0.5">
                            <SettingsIcon className="h-4.5 w-4.5 text-primary" />
                            <h3 className="font-semibold text-base text-foreground">Account & Navigation</h3>
                        </div>

                        <div className="grid grid-cols-1 sm:grid-cols-2 gap-2.5">
                            {user?.role === "customer" && (
                                <Link
                                    to="/customer-dashboard/bookings"
                                    className="p-3 rounded-xl border border-border/70 bg-card hover:bg-secondary/60 transition-colors flex items-center justify-between text-xs font-semibold text-foreground group"
                                >
                                    <div className="flex items-center gap-2.5">
                                        <Ticket className="h-4 w-4 text-primary shrink-0" />
                                        <span>My Bookings</span>
                                    </div>
                                    <ChevronRight className="h-4 w-4 text-muted-foreground group-hover:translate-x-0.5 transition-transform" />
                                </Link>
                            )}

                            <Link
                                to={
                                    user?.role === "admin" ? "/admin-dashboard/settings" :
                                    user?.role === "merchant" ? "/merchant-dashboard/settings" :
                                    "/customer-dashboard/settings"
                                }
                                className="p-3 rounded-xl border border-border/70 bg-card hover:bg-secondary/60 transition-colors flex items-center justify-between text-xs font-semibold text-foreground group"
                            >
                                <div className="flex items-center gap-2.5">
                                    <SettingsIcon className="h-4 w-4 text-primary shrink-0" />
                                    <span>Account Settings & Preferences</span>
                                </div>
                                <ChevronRight className="h-4 w-4 text-muted-foreground group-hover:translate-x-0.5 transition-transform" />
                            </Link>

                            {user?.role === "customer" && (
                                <Link
                                    to="/customer-dashboard/favorites"
                                    className="p-3 rounded-xl border border-border/70 bg-card hover:bg-secondary/60 transition-colors flex items-center justify-between text-xs font-semibold text-foreground group"
                                >
                                    <div className="flex items-center gap-2.5">
                                        <Heart className="h-4 w-4 text-rose-500 shrink-0" />
                                        <span>Saved & Favorites</span>
                                    </div>
                                    <ChevronRight className="h-4 w-4 text-muted-foreground group-hover:translate-x-0.5 transition-transform" />
                                </Link>
                            )}

                            {user?.role === "customer" && (
                                <Link
                                    to="/customer-dashboard/contact-organiser"
                                    className="p-3 rounded-xl border border-border/70 bg-card hover:bg-secondary/60 transition-colors flex items-center justify-between text-xs font-semibold text-foreground group"
                                >
                                    <div className="flex items-center gap-2.5">
                                        <HelpCircle className="h-4 w-4 text-blue-500 shrink-0" />
                                        <span>Help & Support</span>
                                    </div>
                                    <ChevronRight className="h-4 w-4 text-muted-foreground group-hover:translate-x-0.5 transition-transform" />
                                </Link>
                            )}
                        </div>
                    </div>

                    {/* Account Information */}
                    <div className="space-y-3.5 pt-4 border-t border-border/60">
                        <div className="flex items-center gap-2 pb-0.5">
                            <Calendar className="h-4.5 w-4.5 text-indigo-500" />
                            <h3 className="font-semibold text-base text-foreground">Account Summary</h3>
                        </div>

                        <div className="grid grid-cols-1 sm:grid-cols-2 gap-3.5">
                            <div className="p-3.5 rounded-lg border border-border/70 bg-muted/20 flex justify-between items-center text-xs">
                                <span className="font-medium text-muted-foreground">Member Since</span>
                                <span className="font-semibold text-foreground">
                                    {user.createdAt ? new Date(user.createdAt).toLocaleDateString('en-GB', { day: 'numeric', month: 'short', year: 'numeric' }) : 'N/A'}
                                </span>
                            </div>

                            <div className="p-3.5 rounded-lg border border-border/70 bg-muted/20 flex justify-between items-center text-xs">
                                <span className="font-medium text-muted-foreground">Last Profile Update</span>
                                <span className="font-semibold text-foreground">
                                    {user.updatedAt ? new Date(user.updatedAt).toLocaleDateString('en-GB', { day: 'numeric', month: 'short', year: 'numeric' }) : 'Recently'}
                                </span>
                            </div>
                        </div>
                    </div>

                    {/* Account Deletion Request Section (User & Partner, Mobile + Desktop) */}
                    {user.role !== "admin" && (
                        <div className="pt-4 border-t border-border/60">
                            {user.deletionRequestStatus === "pending" ? (
                                <div className="rounded-xl border border-amber-500/30 bg-amber-500/5 p-4 flex flex-col sm:flex-row sm:items-center justify-between gap-3">
                                    <div className="space-y-0.5">
                                        <p className="text-sm font-semibold text-amber-700 dark:text-amber-400">
                                            Account Deletion Pending
                                        </p>
                                        <p className="text-xs text-muted-foreground">
                                            Your deletion request is awaiting admin review.
                                        </p>
                                    </div>
                                    <Button
                                        type="button"
                                        variant="outline"
                                        size="sm"
                                        disabled={deleteLoading}
                                        onClick={handleCancelDeletion}
                                        className="rounded-xl h-9 text-xs font-semibold shrink-0"
                                    >
                                        {deleteLoading ? "Cancelling..." : "Cancel Request"}
                                    </Button>
                                </div>
                            ) : (
                                <button
                                    type="button"
                                    onClick={() => setShowDeleteModal(true)}
                                    className="w-full h-12 px-4 rounded-xl border border-border/70 bg-secondary/30 hover:bg-rose-500/5 hover:border-rose-500/30 text-muted-foreground hover:text-rose-600 dark:hover:text-rose-400 font-semibold text-sm flex items-center justify-between transition-all cursor-pointer"
                                >
                                    <div className="flex items-center gap-3">
                                        <Trash2 className="h-4.5 w-4.5 shrink-0" />
                                        <span>Request Account Deletion</span>
                                    </div>
                                    <ChevronRight className="h-4 w-4 shrink-0 opacity-60" />
                                </button>
                            )}
                        </div>
                    )}

                    {/* Dedicated Red Logout Row Button (At bottom of Account options) */}
                    <div className="pt-4 border-t border-border/60">
                        <button
                            type="button"
                            onClick={() => setShowLogoutModal(true)}
                            className="w-full h-12 px-4 rounded-xl border border-rose-500/30 bg-rose-500/5 hover:bg-rose-500/10 dark:bg-rose-500/10 dark:hover:bg-rose-500/20 text-rose-600 dark:text-rose-400 font-semibold text-sm sm:text-base flex items-center justify-between transition-all cursor-pointer shadow-2xs active:scale-[0.99]"
                        >
                            <div className="flex items-center gap-3">
                                <LogOut className="h-5 w-5 text-rose-600 dark:text-rose-400 shrink-0" />
                                <span>Logout</span>
                            </div>
                            <ChevronRight className="h-4 w-4 text-rose-500/70 shrink-0" />
                        </button>
                    </div>

                </div>
            </motion.div>

            {/* Logout Confirmation Modal */}
            <AlertDialog open={showLogoutModal} onOpenChange={setShowLogoutModal}>
                <AlertDialogContent className="rounded-2xl max-w-sm sm:max-w-md">
                    <AlertDialogHeader>
                        <AlertDialogTitle className="flex items-center gap-2 text-rose-600 dark:text-rose-400 font-bold">
                            <LogOut className="h-5 w-5" /> Logout?
                        </AlertDialogTitle>
                        <AlertDialogDescription className="text-xs sm:text-sm pt-1 text-muted-foreground leading-relaxed">
                            Are you sure you want to log out of your Eventoza account?
                        </AlertDialogDescription>
                    </AlertDialogHeader>
                    <AlertDialogFooter className="gap-2 sm:gap-0 pt-2">
                        <AlertDialogCancel className="rounded-xl h-10 text-xs font-semibold cursor-pointer">
                            Cancel
                        </AlertDialogCancel>
                        <AlertDialogAction
                            onClick={handleLogout}
                            className="bg-rose-600 hover:bg-rose-700 text-white rounded-xl h-10 text-xs font-semibold cursor-pointer"
                        >
                            Logout
                        </AlertDialogAction>
                    </AlertDialogFooter>
                </AlertDialogContent>
            </AlertDialog>

            {/* Request Account Deletion Modal */}
            <AlertDialog open={showDeleteModal} onOpenChange={setShowDeleteModal}>
                <AlertDialogContent className="inset-0 left-0 top-0 translate-x-0 translate-y-0 w-screen h-[100dvh] max-w-none rounded-none flex flex-col justify-between p-6 sm:inset-auto sm:left-[50%] sm:top-[50%] sm:-translate-x-1/2 sm:-translate-y-1/2 sm:w-full sm:h-auto sm:max-w-md sm:rounded-2xl">
                    <div>
                        <AlertDialogHeader>
                            <AlertDialogTitle className="flex items-center gap-2 text-rose-600 dark:text-rose-400 font-bold text-lg sm:text-base">
                                <Trash2 className="h-5 w-5" /> Request Account Deletion
                            </AlertDialogTitle>
                            <AlertDialogDescription className="text-sm pt-2 text-muted-foreground leading-relaxed">
                                This will submit an account deletion request for admin approval. Enter your password and type <strong>DELETE</strong> to confirm.
                            </AlertDialogDescription>
                        </AlertDialogHeader>
                        <div className="space-y-3.5 py-5">
                            <Input
                                type="password"
                                placeholder="Enter your password"
                                value={deletePassword}
                                onChange={(e) => setDeletePassword(e.target.value)}
                                className="h-11 rounded-xl text-sm"
                            />
                            <Input
                                placeholder="Reason (optional)"
                                value={deleteReason}
                                onChange={(e) => setDeleteReason(e.target.value)}
                                className="h-11 rounded-xl text-sm"
                            />
                            <Input
                                placeholder='Type "DELETE" to confirm'
                                value={deleteConfirmText}
                                onChange={(e) => setDeleteConfirmText(e.target.value)}
                                className="h-11 rounded-xl text-sm"
                            />
                        </div>
                    </div>
                    <AlertDialogFooter className="gap-2 sm:gap-0 pt-2">
                        <AlertDialogCancel className="rounded-xl h-10 text-xs font-semibold cursor-pointer">
                            Cancel
                        </AlertDialogCancel>
                        <AlertDialogAction
                            onClick={(e) => {
                                e.preventDefault();
                                handleRequestDeletion();
                            }}
                            disabled={deleteLoading}
                            className="bg-rose-600 hover:bg-rose-700 text-white rounded-xl h-10 text-xs font-semibold cursor-pointer"
                        >
                            {deleteLoading ? "Submitting..." : "Submit Request"}
                        </AlertDialogAction>
                    </AlertDialogFooter>
                </AlertDialogContent>
            </AlertDialog>
        </div>
    );
};

export default Profile;
