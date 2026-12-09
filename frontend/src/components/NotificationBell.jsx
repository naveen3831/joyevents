import { useState, useEffect, useRef } from "react";
import { Bell, Trash2, X, CheckCheck } from "lucide-react";
import { useAuth } from "@/contexts/AuthContext";
import { motion, AnimatePresence } from "framer-motion";
import { Button } from "@/components/ui/button";
import { useNavigate, useLocation } from "react-router-dom";
import { apiGetNotifications, apiMarkNotificationAsRead, apiMarkAllNotificationsAsRead, apiDeleteNotification } from "@/lib/api";
import { useRealtimeEvent } from "@/hooks/useRealtimeEvent";
import { formatDistanceToNow } from "date-fns";

const NotificationBell = ({ buttonClassName = "", iconClassName = "" }) => {
    const { token } = useAuth();
    const navigate = useNavigate();
    const location = useLocation();
    const [notifications, setNotifications] = useState([]);
    const [unreadCount, setUnreadCount] = useState(0);
    const [isOpen, setIsOpen] = useState(false);
    const [loading, setLoading] = useState(false);

    const containerRef = useRef(null);

    useRealtimeEvent("notification:created", (payload) => {
        if (!token) return;
        setUnreadCount((prev) => prev + 1);
        if (payload && payload._id) {
            setNotifications((prev) => [payload, ...prev.filter((n) => n._id !== payload._id)].slice(0, 10));
        }
    });

    // Close notification dropdown whenever user navigates to another page
    useEffect(() => {
        setIsOpen(false);
    }, [location.pathname, location.search]);

    // Handle outside click and Escape key when dropdown is open
    useEffect(() => {
        if (!isOpen)
            return;

        const handleOutsideClick = (event) => {
            if (containerRef.current && !containerRef.current.contains(event.target)) {
                setIsOpen(false);
            }
        };

        const handleEscape = (event) => {
            if (event.key === "Escape") {
                setIsOpen(false);
            }
        };

        document.addEventListener("mousedown", handleOutsideClick);
        document.addEventListener("keydown", handleEscape);

        return () => {
            document.removeEventListener("mousedown", handleOutsideClick);
            document.removeEventListener("keydown", handleEscape);
        };
    }, [isOpen]);

    const resolvePath = (url) => {
        if (!url)
            return "/";
        // Map legacy URLs to modern nested dashboard URLs
        if (url === "/my-requests")
            return "/customer-dashboard/bookings";
        if (url === "/merchant-bookings")
            return "/merchant-dashboard/bookings";
        if (url === "/merchant-earnings")
            return "/merchant-dashboard/earnings";
        if (url === "/merchant-marketing")
            return "/merchant-dashboard/marketing";
        return url;
    };

    const handleNotificationClick = (notification) => {
        if (notification.status === "unread") {
            handleMarkAsRead(notification._id);
        }
        setIsOpen(false);
        if (notification.actionUrl) {
            navigate(resolvePath(notification.actionUrl));
        }
    };

    // Load unread count on mount and poll every 30s
    useEffect(() => {
        if (!token)
            return;
        const fetchCount = async () => {
            try {
                const data = await apiGetNotifications(token, { limit: 1 });
                setUnreadCount(data.unreadCount || 0);
            }
            catch { }
        };
        fetchCount();
        const interval = setInterval(fetchCount, 30000);
        return () => clearInterval(interval);
    }, [token]);

    useEffect(() => {
        if (!token)
            return;
        const handleRealtimeNotification = (event) => {
            const notification = event.detail;
            if (!notification?._id)
                return;
            setUnreadCount(prev => prev + (notification.status === "unread" ? 1 : 0));
            setNotifications(prev => {
                if (prev.some(item => item._id === notification._id))
                    return prev;
                return [notification, ...prev].slice(0, 10);
            });
        };
        const handleRealtimeResourceChanged = (event) => {
            if (event.detail?.resource === "notifications") {
                loadNotifications();
            }
        };
        window.addEventListener("realtime:notification", handleRealtimeNotification);
        window.addEventListener("realtime:resource-changed", handleRealtimeResourceChanged);
        return () => {
            window.removeEventListener("realtime:notification", handleRealtimeNotification);
            window.removeEventListener("realtime:resource-changed", handleRealtimeResourceChanged);
        };
    }, [token]);

    // Full load when dropdown opens
    useEffect(() => {
        if (isOpen && token) {
            loadNotifications();
        }
    }, [isOpen, token]);

    const loadNotifications = async () => {
        if (!token)
            return;
        try {
            setLoading(true);
            const data = await apiGetNotifications(token, { limit: 10 });
            setNotifications(data.notifications);
            setUnreadCount(data.unreadCount);
        }
        catch (error) {
        }
        finally {
            setLoading(false);
        }
    };

    const handleMarkAsRead = async (id) => {
        if (!token)
            return;
        try {
            await apiMarkNotificationAsRead(id, token);
            setNotifications(prev => prev.map(n => n._id === id ? { ...n, status: "read" } : n));
            setUnreadCount(prev => Math.max(0, prev - 1));
        }
        catch (error) {
        }
    };

    const handleMarkAllAsRead = async () => {
        if (!token)
            return;
        try {
            await apiMarkAllNotificationsAsRead(token);
            setNotifications(prev => prev.map(n => ({ ...n, status: "read" })));
            setUnreadCount(0);
        }
        catch (error) {
        }
    };

    const handleDelete = async (id) => {
        if (!token)
            return;
        try {
            const target = notifications.find(n => n._id === id);
            await apiDeleteNotification(id, token);
            setNotifications(prev => prev.filter(n => n._id !== id));
            if (target?.status === "unread") {
                setUnreadCount(prev => Math.max(0, prev - 1));
            }
        }
        catch (error) {
        }
    };

    return (
        <div ref={containerRef} className="relative inline-block">
            <Button variant="ghost" onClick={() => setIsOpen(!isOpen)} className={`flex items-center justify-center rounded-xl border transition-all relative shrink-0 shadow-sm ${buttonClassName ? buttonClassName : "w-11 h-11 rounded-xl"} ${isOpen ? "bg-primary/15 border-primary/30 text-primary shadow-sm" : "bg-secondary/80 border-border/80 text-foreground/80 hover:bg-secondary hover:text-primary"}`} title="Notifications">
              <Bell className={`${iconClassName ? iconClassName : "h-5 w-5"} transition-colors ${isOpen ? "text-primary fill-primary/20" : "text-foreground/80"}`}/>
              {unreadCount > 0 && (<>
                  <span className={`absolute -top-1 -right-1 flex h-4 min-w-[1rem] px-0.5 items-center justify-center rounded-full text-[8px] font-bold shadow-glow border border-background z-10 ${isOpen ? "bg-primary text-primary-foreground" : "bg-primary text-primary-foreground"}`}>
                    {unreadCount > 9 ? "9+" : unreadCount}
                  </span>
                  <span className="absolute -top-1 -right-1 h-4 w-4 rounded-full bg-primary/40 animate-ping opacity-60 pointer-events-none"/>
                </>)}
            </Button>

            <AnimatePresence>
                {isOpen && (
                    <motion.div
                        initial={{ opacity: 0, y: 12 }}
                        animate={{ opacity: 1, y: 0 }}
                        exit={{ opacity: 0, y: 12 }}
                        transition={{ duration: 0.18, ease: "easeOut" }}
                        className="fixed inset-0 z-[100] flex flex-col bg-background text-foreground sm:absolute sm:inset-auto sm:right-0 sm:mt-2 sm:w-96 sm:max-h-[520px] sm:rounded-2xl sm:border sm:border-border sm:bg-card sm:text-card-foreground sm:shadow-elevated overflow-hidden"
                    >
                        {/* Header */}
                        <div className="flex items-center justify-between px-4 py-3.5 sm:py-3 border-b border-border/80 bg-background/95 sm:bg-card backdrop-blur-sm shrink-0">
                            <div className="flex items-center gap-2.5">
                                <h3 className="font-semibold text-base sm:text-sm tracking-tight">Notifications</h3>
                                {unreadCount > 0 && (
                                    <span className="bg-primary/10 text-primary text-xs sm:text-[11px] font-semibold px-2 py-0.5 rounded-full">
                                        {unreadCount} new
                                    </span>
                                )}
                            </div>
                            <div className="flex items-center gap-1">
                                {unreadCount > 0 && (
                                    <Button
                                        variant="ghost"
                                        size="sm"
                                        onClick={handleMarkAllAsRead}
                                        className="h-8 px-2.5 text-xs font-medium text-primary hover:text-primary hover:bg-primary/10 gap-1.5"
                                    >
                                        <CheckCheck className="h-3.5 w-3.5" />
                                        Mark all read
                                    </Button>
                                )}
                                <Button
                                    variant="ghost"
                                    size="icon"
                                    onClick={() => setIsOpen(false)}
                                    className="h-8 w-8 rounded-full text-muted-foreground hover:text-foreground sm:hidden"
                                    aria-label="Close notifications"
                                >
                                    <X className="h-5 w-5" />
                                </Button>
                            </div>
                        </div>

                        {/* Notification List */}
                        <div className="flex-1 overflow-y-auto divide-y divide-border/60">
                            {loading ? (
                                <div className="flex flex-col items-center justify-center py-16 px-4 text-sm text-muted-foreground">
                                    <div className="animate-spin h-5 w-5 border-2 border-primary border-t-transparent rounded-full mb-3" />
                                    <span>Loading notifications…</span>
                                </div>
                            ) : notifications.length === 0 ? (
                                <div className="flex flex-col items-center justify-center py-20 sm:py-12 px-6 text-center">
                                    <div className="h-12 w-12 rounded-full bg-secondary/80 flex items-center justify-center mb-3">
                                        <Bell className="h-5 w-5 text-muted-foreground/60" />
                                    </div>
                                    <p className="text-sm font-medium text-foreground">You're all caught up</p>
                                    <p className="text-xs text-muted-foreground mt-1">New updates and alerts will appear here.</p>
                                </div>
                            ) : (
                                notifications.map((notification) => (
                                    <motion.div
                                        key={notification._id}
                                        initial={{ opacity: 0 }}
                                        animate={{ opacity: 1 }}
                                        exit={{ opacity: 0, height: 0 }}
                                        className={`px-4 py-4 sm:py-3.5 hover:bg-secondary/40 active:bg-secondary/60 transition-colors cursor-pointer ${
                                            notification.status === "unread" ? "bg-primary/[0.04]" : ""
                                        }`}
                                        onClick={() => handleNotificationClick(notification)}
                                    >
                                        <div className="flex items-start gap-3">
                                            <div className="mt-1.5 shrink-0">
                                                <span
                                                    className={`block h-2 w-2 rounded-full ${
                                                        notification.status === "unread"
                                                            ? "bg-primary"
                                                            : "bg-transparent"
                                                    }`}
                                                />
                                            </div>
                                            <div className="flex-1 min-w-0">
                                                <div className="flex items-start justify-between gap-2">
                                                    <p
                                                        className={`text-sm leading-snug ${
                                                            notification.status === "unread"
                                                                ? "font-semibold text-foreground"
                                                                : "font-medium text-foreground/80"
                                                        }`}
                                                    >
                                                        {notification.title}
                                                    </p>
                                                    <button
                                                        onClick={(e) => {
                                                            e.stopPropagation();
                                                            handleDelete(notification._id);
                                                        }}
                                                        className="shrink-0 text-muted-foreground/40 hover:text-destructive transition-colors p-1 -mr-1 rounded-md"
                                                        aria-label="Delete notification"
                                                    >
                                                        <Trash2 className="h-3.5 w-3.5" />
                                                    </button>
                                                </div>
                                                <p className="text-xs sm:text-[13px] text-muted-foreground mt-1 leading-relaxed line-clamp-3 sm:line-clamp-2">
                                                    {notification.message}
                                                </p>
                                                <span className="text-[11px] text-muted-foreground/60 mt-1.5 block">
                                                    {formatDistanceToNow(new Date(notification.createdAt), { addSuffix: true })}
                                                </span>
                                            </div>
                                        </div>
                                    </motion.div>
                                ))
                            )}
                        </div>
                    </motion.div>
                )}
            </AnimatePresence>
        </div>
    );
};
export default NotificationBell;
