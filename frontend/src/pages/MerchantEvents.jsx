import { useNavigate } from "react-router-dom";
import { useRealtimeRefresh } from "@/hooks/useRealtimeRefresh";
import { formatCurrency, formatEventSchedule } from "@/lib/utils";
import { useGsapStagger } from "@/lib/gsapAnimations";
import { Calendar, Trash2, Pencil, Plus, ImageIcon, Loader2, AlertCircle, X, Clock, MapPin, IndianRupee, Upload, Ticket, Eye, ToggleLeft, ToggleRight, Video, MoreVertical } from "lucide-react";
import MerchantLayout from "@/components/MerchantLayout";
import AdminLayout from "@/components/AdminLayout";
import PageHeader from "@/components/common/PageHeader";
import { Input } from "@/components/ui/input";
import { Button } from "@/components/ui/button";
import { Label } from "@/components/ui/label";
import { Textarea } from "@/components/ui/textarea";
import {
  DropdownMenu,
  DropdownMenuContent,
  DropdownMenuItem,
  DropdownMenuTrigger,
} from "@/components/ui/dropdown-menu";
import { useEffect, useRef, useState } from "react";
import { useAuth } from "@/contexts/AuthContext";
import { apiListMyEvents, apiCreateEventWithImage, apiUpdateEventWithImage, apiDeleteEvent, apiListCategories, apiCreateCategory } from "@/lib/api";
import { API_URL } from "@/lib/config";
import { toast } from "sonner";
import LocationAutocomplete from "@/components/LocationAutocomplete";
const imgSrc = (image) => !image ? "" : image.startsWith("http") ? image : `${API_URL}${image}`;
const EMPTY_FORM = {
    title: "", description: "", date: "", time: "", location: "", price: "", category: "General", status: "upcoming", maxAttendees: ""
};
const ALLOWED_FORMATS = ['image/jpeg', 'image/jpg', 'image/png', 'image/webp'];
const MAX_SIZE_MB = 5;
const MAX_SIZE_BYTES = MAX_SIZE_MB * 1024 * 1024;
const validateImage = (file) => {
    const extension = file.name.substring(file.name.lastIndexOf('.')).toLowerCase();
    const validExtensions = ['.jpg', '.jpeg', '.png', '.webp'];
    if (!validExtensions.includes(extension) && !ALLOWED_FORMATS.includes(file.type)) {
        return { isValid: false, error: "Only JPG, JPEG, PNG, and WEBP formats are allowed." };
    }
    if (file.size > MAX_SIZE_BYTES) {
        return { isValid: false, error: `Image size must not exceed ${MAX_SIZE_MB}MB.` };
    }
    return { isValid: true };
};
const getTodayString = () => {
    const today = new Date();
    const yyyy = today.getFullYear();
    const mm = String(today.getMonth() + 1).padStart(2, '0');
    const dd = String(today.getDate()).padStart(2, '0');
    return `${yyyy}-${mm}-${dd}`;
};
const MerchantEvents = ({ layout = "merchant" } = {}) => {
    const PageLayout = layout === "admin" ? AdminLayout : MerchantLayout;
    const { token } = useAuth();
    const navigate = useNavigate();
    const [events, setEvents] = useState([]);
    const [categories, setCategories] = useState([]);
    const [loading, setLoading] = useState(true);
    const [showModal, setShowModal] = useState(false);
    const [editingId, setEditingId] = useState(null);
    const [form, setForm] = useState(EMPTY_FORM);
    const [imageFile, setImageFile] = useState(null);
    const [imagePreview, setImagePreview] = useState("");
    const [galleryFiles, setGalleryFiles] = useState([]);
    const [galleryPreviews, setGalleryPreviews] = useState([]);
    const [deletingId, setDeletingId] = useState(null);
    const [eventType, setEventType] = useState("fullService");
    const [ticketedType, setTicketedType] = useState(null);
    const [selectedSession, setSelectedSession] = useState(null);
    const [ticketTypes, setTicketTypes] = useState([]);
    const fileInputRef = useRef(null);
    const galleryInputRef = useRef(null);
    const [showNewCatInput, setShowNewCatInput] = useState(false);
    const [newCatName, setNewCatName] = useState("");
    const [newCatError, setNewCatError] = useState("");
    const [formErrors, setFormErrors] = useState({});
    const [ticketError, setTicketError] = useState("");
    const [creatingCat, setCreatingCat] = useState(false);
    const [togglingLiveId, setTogglingLiveId] = useState(null);

    const handleToggleLive = async (ev, e) => {
        if (e) e.stopPropagation();
        setTogglingLiveId(ev._id);
        try {
            const newLiveStatus = !ev.live;
            const formData = new FormData();
            formData.append('live', newLiveStatus.toString());
            await apiUpdateEventWithImage(ev._id, formData, token);
            setEvents(prev => prev.map(item => item._id === ev._id ? { ...item, live: newLiveStatus } : item));
            toast.success(`Event ${newLiveStatus ? "marked as" : "removed from"} Live`);
        }
        catch (error) {
            toast.error("Failed to update live status");
        }
        finally {
            setTogglingLiveId(null);
        }
    };
    const gridRef = useGsapStagger([events]);
    const handleCreateCategory = async () => {
        const trimmed = newCatName.trim();
        setNewCatError("");
        if (!trimmed) {
            setNewCatError("Please enter a category name");
            toast.error("Please enter a category name");
            return;
        }
        if (trimmed.length > 50) {
            setNewCatError("Category name cannot exceed 50 characters");
            toast.error("Category name cannot exceed 50 characters");
            return;
        }
        if (categories.some(c => c.toLowerCase() === trimmed.toLowerCase())) {
            setNewCatError("Category already exists");
            toast.error("Category already exists");
            return;
        }
        setCreatingCat(true);
        try {
            await apiCreateCategory(trimmed, "event", token);
            toast.success("Category created successfully!");
            setCategories(prev => [...prev, trimmed]);
            setForm(prev => ({ ...prev, category: trimmed }));
            setShowNewCatInput(false);
            setNewCatName("");
        }
        catch (e) {
            toast.error(e?.message || "Failed to create category");
        }
        finally {
            setCreatingCat(false);
        }
    };
    const loadEvents = async () => {
        try {
            const [eventsRes, catsRes] = await Promise.all([
                apiListMyEvents(token).catch(() => ({ events: [] })),
                apiListCategories("event").catch(() => ({ categories: [] }))
            ]);
            const loadedEvents = eventsRes.events || [];
            const dbCategories = catsRes.categories || [];
            // Events are already filtered by backend to show only merchant's own events
            setEvents(loadedEvents);
            const allCategories = Array.from(new Set([
                ...dbCategories.map((c) => c.name),
                ...loadedEvents.map((e) => e.category || "General")
            ]));
            setCategories(allCategories);
        }
        catch {
            toast.error("Failed to load events");
        }
        finally {
            setLoading(false);
        }
    };
    useEffect(() => { loadEvents(); }, []);
    useRealtimeRefresh(["events"], loadEvents);
    const openCreate = () => {
        if (layout === "admin") {
            navigate("/admin-dashboard/my-events/new");
        } else {
            navigate("/create-event");
        }
    };
    const openEdit = (ev) => {
        if (layout === "admin") {
            navigate(`/admin-dashboard/my-events/${ev._id}/edit`);
        } else {
            navigate(`/merchant-dashboard/events/${ev._id}/edit`);
        }
    };
    const handleDelete = async (id) => {
        if (!confirm("Delete this event?"))
            return;
        setDeletingId(id);
        try {
            await apiDeleteEvent(id, token);
            toast.success("Event deleted");
            loadEvents();
        }
        catch (e) {
            toast.error(e?.message || "Failed to delete event");
        }
        finally {
            setDeletingId(null);
        }
    };
    const handleSubmit = async (e) => {
        e.preventDefault();
        if (!token)
            return;
        setFormErrors({});
        setTicketError("");
        try {
            // Field validations
            if (!form.title || !form.title.trim()) {
                setFormErrors({ title: "Event title is required" });
                toast.error("Event title is required");
                return;
            }
            if (form.title.length > 100) {
                setFormErrors({ title: "Event title cannot exceed 100 characters" });
                toast.error("Event title cannot exceed 100 characters");
                return;
            }
            if (!form.description || !form.description.trim()) {
                setFormErrors({ description: "Event description is required" });
                toast.error("Event description is required");
                return;
            }
            if (form.description.length > 1000) {
                setFormErrors({ description: "Event description cannot exceed 1000 characters" });
                toast.error("Event description cannot exceed 1000 characters");
                return;
            }
            if (!form.date) {
                toast.error("Event date is required");
                return;
            }
            if (form.date < getTodayString()) {
                toast.error("Event date cannot be in the past. Please select today or a future date.");
                return;
            }
            if (!form.time) {
                toast.error("Event time is required");
                return;
            }
            if (!form.location || !form.location.trim()) {
                setFormErrors({ location: "Event location is required" });
                toast.error("Event location is required");
                return;
            }
            if (form.location.length > 150) {
                setFormErrors({ location: "Event location cannot exceed 150 characters" });
                toast.error("Event location cannot exceed 150 characters");
                return;
            }
            if (form.category && form.category.length > 50) {
                setFormErrors({ category: "Category cannot exceed 50 characters" });
                toast.error("Category cannot exceed 50 characters");
                return;
            }
            if (eventType === "fullService") {
                if (form.price === "" || isNaN(Number(form.price)) || Number(form.price) < 1) {
                    setFormErrors({ price: "Please enter a valid price (must be 1 or greater)" });
                    toast.error("Please enter a valid price (must be 1 or greater)");
                    return;
                }
                if (form.maxAttendees !== "" && (isNaN(Number(form.maxAttendees)) || Number(form.maxAttendees) < 0)) {
                    setFormErrors({ maxAttendees: "Max Attendees must be a valid number (0 or greater)" });
                    toast.error("Max Attendees must be a valid number (0 or greater)");
                    return;
                }
            }
            else {
                if (!ticketedType) {
                    setTicketError("Please select ticketed event type (Normal or Day/Night)");
                    toast.error("Please select ticketed event type (Normal or Day/Night)");
                    return;
                }
                if (ticketedType === "normal") {
                    const tiers = ["Silver", "Gold", "Diamond"];
                    for (let i = 0; i < 3; i++) {
                        const t = ticketTypes[i];
                        const name = tiers[i];
                        if (!t?.price || isNaN(Number(t.price)) || Number(t.price) < 1) {
                            setTicketError(`Please enter a valid price for the ${name} ticket tier (must be 1 or greater)`);
                            toast.error(`Please enter a valid price for the ${name} ticket tier (must be 1 or greater)`);
                            return;
                        }
                        if (!t?.available || isNaN(Number(t.available)) || Number(t.available) < 1) {
                            setTicketError(`Available quantity for the ${name} ticket tier must be at least 1`);
                            toast.error(`Available quantity for the ${name} ticket tier must be at least 1`);
                            return;
                        }
                    }
                }
                else if (ticketedType === "dayNight") {
                    const tiers = ["Silver", "Gold", "Diamond"];
                    for (let i = 0; i < 6; i++) {
                        const t = ticketTypes[i];
                        const name = tiers[i % 3];
                        const session = i < 3 ? "Day" : "Night";
                        if (!t?.price || isNaN(Number(t.price)) || Number(t.price) < 1) {
                            setTicketError(`Please enter a valid price for the ${session} session ${name} ticket tier (must be 1 or greater)`);
                            toast.error(`Please enter a valid price for the ${session} session ${name} ticket tier (must be 1 or greater)`);
                            return;
                        }
                        if (!t?.available || isNaN(Number(t.available)) || Number(t.available) < 1) {
                            setTicketError(`Available quantity for the ${session} session ${name} ticket tier must be at least 1`);
                            toast.error(`Available quantity for the ${session} session ${name} ticket tier must be at least 1`);
                            return;
                        }
                    }
                }
            }
            const formData = new FormData();
            formData.append('title', form.title);
            formData.append('description', form.description);
            formData.append('date', form.date);
            formData.append('time', form.time);
            formData.append('location', form.location);
            formData.append('category', form.category);
            formData.append('status', form.status);
            formData.append('eventType', eventType);
            if (eventType === "fullService") {
                formData.append('price', String(form.price));
                if (form.maxAttendees)
                    formData.append('maxAttendees', String(form.maxAttendees));
            }
            else {
                formData.append('price', '0');
                if (ticketedType === "normal") {
                    // Normal tickets - single session
                    formData.append('hasMultipleSessions', 'false');
                    formData.append('tickets', JSON.stringify([
                        { type: 'silver', price: parseFloat(ticketTypes[0]?.price || '0'), available: parseInt(ticketTypes[0]?.available || '100') },
                        { type: 'gold', price: parseFloat(ticketTypes[1]?.price || '0'), available: parseInt(ticketTypes[1]?.available || '100') },
                        { type: 'diamond', price: parseFloat(ticketTypes[2]?.price || '0'), available: parseInt(ticketTypes[2]?.available || '100') }
                    ]));
                }
                else if (ticketedType === "dayNight") {
                    // Day/Night sessions - separate tickets for each
                    formData.append('hasMultipleSessions', 'true');
                    formData.append('sessions', JSON.stringify({
                        day: {
                            enabled: true,
                            time: "09:00 AM",
                            tickets: [
                                { type: 'silver', price: parseFloat(ticketTypes[0]?.price || '0'), available: parseInt(ticketTypes[0]?.available || '100') },
                                { type: 'gold', price: parseFloat(ticketTypes[1]?.price || '0'), available: parseInt(ticketTypes[1]?.available || '100') },
                                { type: 'diamond', price: parseFloat(ticketTypes[2]?.price || '0'), available: parseInt(ticketTypes[2]?.available || '100') }
                            ]
                        },
                        night: {
                            enabled: true,
                            time: "06:00 PM",
                            tickets: [
                                { type: 'silver', price: parseFloat(ticketTypes[3]?.price || '0'), available: parseInt(ticketTypes[3]?.available || '100') },
                                { type: 'gold', price: parseFloat(ticketTypes[4]?.price || '0'), available: parseInt(ticketTypes[4]?.available || '100') },
                                { type: 'diamond', price: parseFloat(ticketTypes[5]?.price || '0'), available: parseInt(ticketTypes[5]?.available || '100') }
                            ]
                        }
                    }));
                }
            }
            if (imageFile) {
                formData.append('image', imageFile);
            }
            // Add gallery images
            galleryFiles.forEach((file) => {
                formData.append('gallery', file);
            });
            if (editingId) {
                await apiUpdateEventWithImage(editingId, formData, token);
                toast.success("Event updated successfully!");
                // Dispatch custom event to notify other pages about the update
                window.dispatchEvent(new CustomEvent('eventUpdated', { detail: { eventId: editingId } }));
                // Also dispatch a global update event
                window.dispatchEvent(new CustomEvent('globalEventUpdate'));
            }
            else {
                await apiCreateEventWithImage(formData, token);
                toast.success("Event created successfully!");
                // Dispatch custom event to notify other pages about the new event
                window.dispatchEvent(new CustomEvent('eventCreated'));
                window.dispatchEvent(new CustomEvent('globalEventUpdate'));
            }
            setShowModal(false);
            loadEvents();
        }
        catch (err) {
            toast.error(err?.message || "Operation failed");
        }
    };
    const handleGalleryUpload = (e) => {
        if (e.target.files && e.target.files.length > 0) {
            const filesArray = Array.from(e.target.files);
            const validFiles = [];
            const validPreviews = [];
            for (const file of filesArray) {
                const validation = validateImage(file);
                if (!validation.isValid) {
                    toast.error(`${file.name}: ${validation.error}`);
                }
                else {
                    validFiles.push(file);
                    validPreviews.push(URL.createObjectURL(file));
                }
            }
            if (validFiles.length > 0) {
                setGalleryFiles(prev => [...prev, ...validFiles].slice(0, 4));
                setGalleryPreviews(prev => [...prev, ...validPreviews].slice(0, 4));
            }
            e.target.value = "";
        }
    };
    const removeGalleryImage = (index) => {
        setGalleryFiles(prev => prev.filter((_, i) => i !== index));
        setGalleryPreviews(prev => prev.filter((_, i) => i !== index));
    };
    return (<PageLayout>
      <div className="w-full min-w-0 space-y-5 font-sans">
        <PageHeader
          title="My Events"
          subtitle="Manage your created events — edit or delete your listing entries."
          breadcrumbs={[
            { label: "Merchant Portal", to: "/merchant-dashboard" },
            { label: "Events & Services" },
            { label: "My Events" },
          ]}
          actions={
            <Button onClick={openCreate} className="bg-primary text-primary-foreground hover:bg-primary/90 rounded-xl text-xs font-semibold h-9.5 sm:h-9 px-4">
              <Plus className="mr-1.5 h-4 w-4"/> Add Event
            </Button>
          }
        />

        {loading ? (<div className="flex items-center justify-center py-16 text-muted-foreground gap-2">
            <Loader2 className="h-5 w-5 animate-spin"/> Loading…
          </div>) : events.length === 0 ? (<div className="rounded-xl border border-border bg-card p-10 text-center flex flex-col items-center">
            <AlertCircle className="mx-auto mb-3 h-8 w-8 opacity-30 text-muted-foreground"/>
            <p className="text-muted-foreground">No events yet. Create your first event to get started. Only your events are shown here.</p>
          </div>) : (<div ref={gridRef} className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-3 gap-3.5 sm:gap-5">
            {events.map((ev) => {
              const itemName = ev.title;
              const schedule = formatEventSchedule(ev);

              const allTickets = [];
              if (ev.hasMultipleSessions && ev.sessions) {
                  ["day", "night"].forEach((s) => {
                      if (ev.sessions[s]?.enabled && ev.sessions[s]?.tickets) {
                          ev.sessions[s].tickets.forEach((t) => {
                              const existing = allTickets.find(x => x.type === t.type);
                              if (existing) {
                                  existing.available += t.available || 0;
                                  existing.sold += t.sold || 0;
                              }
                              else
                                  allTickets.push({ type: t.type, available: t.available || 0, sold: t.sold || 0 });
                          });
                      }
                  });
              }
              else if (ev.tickets?.length) {
                  ev.tickets.forEach((t) => allTickets.push({ type: t.type, available: t.available || 0, sold: t.sold || 0 }));
              }
              const totalSold = allTickets.reduce((s, t) => s + t.sold, 0);
              const totalCapacity = allTickets.reduce((s, t) => s + t.available, 0);

              const priceText = ev.eventType === "ticketed"
                ? (() => {
                    const allPrices = [];
                    if (ev.hasMultipleSessions && ev.sessions) {
                        ["day", "night"].forEach((s) => { if (ev.sessions[s]?.enabled)
                            ev.sessions[s].tickets?.forEach((t) => { if (t.price > 0)
                                allPrices.push(t.price); }); });
                    }
                    else {
                        (ev.tickets || []).forEach((t) => { if (t.price > 0)
                            allPrices.push(t.price); });
                    }
                    if (!allPrices.length)
                        return "Free";
                    const min = Math.min(...allPrices), max = Math.max(...allPrices);
                    return min === max ? `${formatCurrency(min)}` : `${formatCurrency(min)} – ${formatCurrency(max)}`;
                })()
                : `${formatCurrency(ev.price)}`;

              const attendeesText = ev.eventType === "ticketed"
                ? `${totalSold}${totalCapacity > 0 ? ` / ${totalCapacity}` : ''}`
                : `${ev.attendeesCount || 0}${ev.maxAttendees > 0 ? ` / ${ev.maxAttendees}` : ''}`;

              return (
                <div
                  key={ev._id}
                  onClick={() => navigate(layout === "admin" ? `/admin-dashboard/events/${ev._id}` : `/merchant-dashboard/events/${ev._id}`)}
                  className="group rounded-2xl border border-border/80 bg-card overflow-hidden flex flex-col hover:border-primary/40 transition-all cursor-pointer shadow-2xs h-auto w-full min-w-0 box-border"
                >
                  {/* Image (compact max 140px-165px height on mobile) */}
                  <div className="relative overflow-hidden bg-secondary flex-shrink-0 h-[140px] sm:h-[165px] w-full">
                    {imgSrc(ev.image) ? (
                      <img src={imgSrc(ev.image)} alt={ev.title} className="h-full w-full object-cover transition-transform duration-500 group-hover:scale-105"/>
                    ) : (
                      <div className="flex h-full items-center justify-center bg-gradient-mesh text-primary/30">
                        <ImageIcon className="h-10 w-10 opacity-30"/>
                      </div>
                    )}
                    <div className="absolute inset-0 bg-gradient-to-t from-black/60 via-black/20 to-transparent pointer-events-none"/>
                    
                    {/* Primary Status Overlay (Single placement on image) */}
                    <span className={`absolute top-2.5 left-2.5 rounded-full px-2.5 py-0.5 text-[10px] font-bold capitalize backdrop-blur-md shadow-2xs ${
                      ev.status === "upcoming" ? "bg-blue-600/90 text-white" : ev.status === "ongoing" ? "bg-emerald-600/90 text-white" : "bg-gray-700/90 text-white"
                    }`}>
                      {ev.status}
                    </span>

                    {/* Category or Live Badge */}
                    {ev.live ? (
                      <span className="absolute top-2.5 right-2.5 rounded-full bg-red-500 text-white px-2 py-0.5 text-[10px] font-bold flex items-center gap-1 backdrop-blur-md shadow-2xs animate-pulse">
                        <Video className="h-3 w-3"/> LIVE
                      </span>
                    ) : (
                      <span className="absolute top-2.5 right-2.5 rounded-full bg-black/60 backdrop-blur-md px-2.5 py-0.5 text-[10px] font-semibold text-white">
                        {ev.category}
                      </span>
                    )}
                  </div>

                  {/* Info Body */}
                  <div className="p-3.5 sm:p-4 flex flex-col flex-1 min-w-0 justify-between">
                    <div>
                      <h3 className="font-bold text-base sm:text-[17px] text-foreground line-clamp-2 leading-snug" title={itemName}>
                        {itemName}
                      </h3>
                      
                      {/* Date & Location Metadata */}
                      <div className="space-y-1.5 text-xs text-muted-foreground mt-2">
                        {schedule.dateText && (
                          <div className="flex items-center gap-1.5 font-medium">
                            <Calendar className="h-3.5 w-3.5 text-primary shrink-0" />
                            <span className="truncate">
                              {schedule.dateText}
                              {schedule.isMultiDay ? ` (${schedule.badgeText})` : schedule.timeText ? ` • ${schedule.timeText}` : ""}
                            </span>
                          </div>
                        )}
                        {ev.location && (
                          <div className="flex items-center gap-1.5 font-medium" title={ev.location}>
                            <MapPin className="h-3.5 w-3.5 text-primary shrink-0" />
                            <span className="truncate">{ev.location}</span>
                          </div>
                        )}
                      </div>

                      {/* Stats Grid: Price & Attendees */}
                      <div className="grid grid-cols-2 gap-2 p-2.5 rounded-xl bg-secondary/40 border border-border/50 text-xs mt-2.5">
                        <div className="min-w-0">
                          <p className="text-[10px] text-muted-foreground uppercase font-semibold tracking-wider mb-0.5">Price</p>
                          <p className="font-bold text-foreground font-mono text-sm sm:text-base truncate">{priceText}</p>
                        </div>
                        <div className="min-w-0">
                          <p className="text-[10px] text-muted-foreground uppercase font-semibold tracking-wider mb-0.5">Attendees</p>
                          <p className="font-bold text-foreground font-mono text-sm sm:text-base truncate">{attendeesText}</p>
                        </div>
                      </div>
                    </div>

                    {/* Live Event Toggle */}
                    <div className="mt-2.5 flex items-center justify-between border-t border-border/50 pt-2.5" onClick={(e) => e.stopPropagation()}>
                      <span className="text-xs font-medium text-muted-foreground flex items-center gap-1.5">
                        <Video className={`h-3.5 w-3.5 ${ev.live ? "text-red-500 animate-pulse" : "text-muted-foreground"}`} />
                        {ev.live ? (
                          <span className="text-red-500 font-bold">Live Event</span>
                        ) : (
                          <span>{ev.eventType === "ticketed" ? "Ticketed Event" : "Regular Event"}</span>
                        )}
                      </span>

                      <button
                        type="button"
                        onClick={(e) => handleToggleLive(ev, e)}
                        disabled={togglingLiveId === ev._id}
                        className="flex items-center gap-1.5 px-2.5 py-1 rounded-lg hover:bg-secondary transition-colors cursor-pointer disabled:opacity-50 min-h-[38px] touch-target"
                        title={ev.live ? "Remove from live events" : "Mark as live event"}
                      >
                        <span className="text-[11px] font-semibold text-muted-foreground">
                          {ev.live ? "Live" : "Not Live"}
                        </span>
                        {togglingLiveId === ev._id ? (
                          <Loader2 className="h-4 w-4 animate-spin text-muted-foreground" />
                        ) : ev.live ? (
                          <ToggleRight className="h-6 w-6 text-red-500" />
                        ) : (
                          <ToggleLeft className="h-6 w-6 text-muted-foreground" />
                        )}
                      </button>
                    </div>

                    {/* Action Footer Row */}
                    <div className="mt-2.5 flex items-center gap-2 border-t border-border/50 pt-2.5" onClick={(e) => e.stopPropagation()}>
                      <Button
                        size="sm"
                        variant="outline"
                        className="flex-1 h-9 rounded-xl font-semibold border-border/80 hover:bg-secondary text-xs flex items-center justify-center gap-1.5 cursor-pointer"
                        onClick={(e) => {
                          e.stopPropagation();
                          navigate(layout === "admin" ? `/admin-dashboard/events/${ev._id}` : `/merchant-dashboard/events/${ev._id}`);
                        }}
                      >
                        Manage Event
                      </Button>

                      <DropdownMenu>
                        <DropdownMenuTrigger asChild>
                          <button
                            onClick={(e) => e.stopPropagation()}
                            className="h-9 w-9 rounded-xl border border-border/80 bg-card hover:bg-secondary text-muted-foreground hover:text-foreground flex items-center justify-center transition-colors cursor-pointer shrink-0"
                            aria-label="Event options"
                          >
                            <MoreVertical className="h-4 w-4" />
                          </button>
                        </DropdownMenuTrigger>
                        <DropdownMenuContent align="end" className="w-44 p-1 bg-card border-border shadow-md rounded-xl text-foreground">
                          <DropdownMenuItem
                            onClick={(e) => {
                              e.stopPropagation();
                              navigate(layout === "admin" ? `/admin-dashboard/events/${ev._id}` : `/merchant-dashboard/events/${ev._id}`);
                            }}
                            className="px-2.5 py-1.5 text-xs font-medium rounded-lg cursor-pointer hover:bg-muted"
                          >
                            <Eye className="h-3.5 w-3.5 mr-2 text-muted-foreground" /> View Details
                          </DropdownMenuItem>

                          <DropdownMenuItem
                            onClick={(e) => {
                              e.stopPropagation();
                              openEdit(ev);
                            }}
                            className="px-2.5 py-1.5 text-xs font-medium rounded-lg cursor-pointer hover:bg-muted"
                          >
                            <Pencil className="h-3.5 w-3.5 mr-2 text-muted-foreground" /> Edit Event
                          </DropdownMenuItem>

                          <DropdownMenuItem
                            onClick={(e) => handleToggleLive(ev, e)}
                            disabled={togglingLiveId === ev._id}
                            className="px-2.5 py-1.5 text-xs font-medium rounded-lg cursor-pointer hover:bg-muted"
                          >
                            <Video className="h-3.5 w-3.5 mr-2 text-muted-foreground" /> {ev.live ? "Stop Live" : "Go Live"}
                          </DropdownMenuItem>

                          <DropdownMenuItem
                            disabled={deletingId === ev._id}
                            onClick={(e) => {
                              e.stopPropagation();
                              handleDelete(ev._id);
                            }}
                            className="px-2.5 py-1.5 text-xs font-medium text-rose-600 dark:text-rose-400 rounded-lg cursor-pointer hover:bg-rose-500/10 focus:bg-rose-500/10"
                          >
                            <Trash2 className="h-3.5 w-3.5 mr-2 text-rose-600 dark:text-rose-400" /> Delete Event
                          </DropdownMenuItem>
                        </DropdownMenuContent>
                      </DropdownMenu>
                    </div>
                  </div>
                </div>
              );
            })}
          </div>)}

        {/* Modal */}
        {showModal && (<div className="fixed inset-0 z-50 flex items-center justify-center bg-black/50 backdrop-blur-sm">
            <div className="relative w-full max-w-2xl rounded-2xl border border-border bg-card p-6 shadow-xl max-h-[90vh] overflow-y-auto">
              <button className="absolute top-4 right-4 text-muted-foreground hover:text-foreground" onClick={() => setShowModal(false)}>
                <X className="h-5 w-5"/>
              </button>

              <h2 className="font-display text-2xl font-bold mb-1">
                {editingId ? "Edit Event" : "Create New Event"}
              </h2>
              <p className="text-sm text-muted-foreground mb-6">
                {editingId ? "Update event details" : "Fill in the details to publish your event"}
              </p>

              <form onSubmit={handleSubmit} className="space-y-4">
                {/* Image Upload */}
                <div>
                  <Label className="text-sm text-muted-foreground mb-2 block">Event Cover Image (JPG, PNG, WEBP. Max 5MB)</Label>
                  <div className="flex h-48 cursor-pointer items-center justify-center rounded-xl border-2 border-dashed border-border bg-card transition-colors hover:border-primary" onClick={() => fileInputRef.current?.click()}>
                    <input ref={fileInputRef} type="file" accept=".jpg,.jpeg,.png,.webp" onChange={(e) => {
                if (e.target.files && e.target.files[0]) {
                    const file = e.target.files[0];
                    const validation = validateImage(file);
                    if (!validation.isValid) {
                        toast.error(validation.error);
                        e.target.value = ""; // clear input
                        return;
                    }
                    setImageFile(file);
                    setImagePreview(URL.createObjectURL(file));
                }
            }} className="hidden"/>
                    {imagePreview ? (<img src={imagePreview} alt="Preview" className="h-full w-full object-cover rounded-xl"/>) : (<div className="text-center">
                        <ImageIcon className="mx-auto h-8 w-8 text-muted-foreground"/>
                        <p className="mt-2 text-sm text-muted-foreground">Click to upload event cover image</p>
                      </div>)}
                  </div>
                </div>

                {/* Gallery Images Upload */}
                <div>
                  <Label className="text-sm text-muted-foreground mb-2 block flex items-center gap-2">
                    <Upload className="h-4 w-4"/>
                    Gallery Images (Up to 4 images. JPG, PNG, WEBP. Max 5MB each)
                  </Label>
                  <div className="flex h-32 cursor-pointer items-center justify-center rounded-xl border-2 border-dashed border-border bg-card transition-colors hover:border-primary" onClick={() => galleryInputRef.current?.click()}>
                    <input ref={galleryInputRef} type="file" accept=".jpg,.jpeg,.png,.webp" multiple onChange={handleGalleryUpload} className="hidden"/>
                    {galleryPreviews.length === 0 ? (<div className="text-center">
                        <ImageIcon className="mx-auto h-8 w-8 text-muted-foreground"/>
                        <p className="mt-2 text-sm text-muted-foreground">Click to upload gallery images (max 4)</p>
                      </div>) : (<div className="grid grid-cols-4 gap-2 p-2">
                        {galleryPreviews.map((preview, idx) => (<div key={idx} className="relative aspect-square overflow-hidden rounded-lg">
                            <img src={preview} alt={`Gallery ${idx + 1}`} className="h-full w-full object-cover"/>
                            <button type="button" onClick={() => removeGalleryImage(idx)} className="absolute top-1 right-1 rounded-full bg-red-500 p-1 text-white hover:bg-red-600">
                              <X className="h-3 w-3"/>
                            </button>
                          </div>))}
                        {galleryPreviews.length < 4 && (<div className="flex h-full items-center justify-center bg-gradient-mesh text-primary/30">
                            <Plus className="h-6 w-6"/>
                          </div>)}
                      </div>)}
                  </div>
                  {galleryPreviews.length > 0 && (<p className="mt-2 text-xs text-muted-foreground">
                      {galleryPreviews.length} / 4 images selected
                    </p>)}
                </div>

                <div>
                  <div className="flex justify-between items-center">
                    <Label className="text-sm text-muted-foreground">Event Title</Label>
                    <span className="text-xs text-muted-foreground">{(form.title || '').length}/100</span>
                  </div>
                  <Input value={form.title} onChange={(e) => {
                setForm({ ...form, title: e.target.value });
                if (formErrors.title)
                    setFormErrors(prev => ({ ...prev, title: "" }));
            }} placeholder="Enter event title" maxLength={100} required aria-invalid={Boolean(formErrors.title)}/>
                  {formErrors.title && <p className="text-xs text-destructive mt-1">{formErrors.title}</p>}
                </div>

                <div>
                  <div className="flex justify-between items-center">
                    <Label className="text-sm text-muted-foreground">Description</Label>
                    <span className="text-xs text-muted-foreground">{(form.description || '').length}/1000</span>
                  </div>
                  <Textarea value={form.description} onChange={(e) => {
                setForm({ ...form, description: e.target.value });
                if (formErrors.description)
                    setFormErrors(prev => ({ ...prev, description: "" }));
            }} placeholder="Describe your event..." rows={3} maxLength={1000} required aria-invalid={Boolean(formErrors.description)}/>
                  {formErrors.description && <p className="text-xs text-destructive mt-1">{formErrors.description}</p>}
                </div>

                {/* Event Type Selection */}
                <div>
                  <Label className="text-sm text-muted-foreground font-semibold mb-2 block">Event Type</Label>
                  <div className="grid grid-cols-2 gap-3">
                    <button type="button" onClick={() => {
                setEventType("fullService");
                setSelectedSession(null);
                setTicketTypes([]);
            }} className={`p-3 rounded-lg border-2 transition-all font-medium ${eventType === "fullService"
                ? "border-primary bg-primary/10 text-primary"
                : "border-border bg-card hover:border-primary/50"}`}>
                      <div className="text-lg">🎉</div>
                      Single Ticket Event
                    </button>
                    <button type="button" onClick={() => {
                setEventType("ticketed");
                setSelectedSession(null);
                setTicketTypes([]);
            }} className={`p-3 rounded-lg border-2 transition-all font-medium ${eventType === "ticketed"
                ? "border-primary bg-primary/10 text-primary"
                : "border-border bg-card hover:border-primary/50"}`}>
                      <div className="text-lg">🎫</div>
                      Ticketed Event
                    </button>
                  </div>
                </div>

                {/* Session Type Selection - Show for ticketed events as dropdown */}
                {eventType === "ticketed" && (<div>
                    <Label className="text-sm text-muted-foreground font-semibold mb-2 block">Ticketed Event Type</Label>
                    <select value={ticketedType || ""} onChange={(e) => {
                    const value = e.target.value;
                    setTicketedType(value || null);
                    setTicketTypes([]);
                }} className="w-full rounded-md border border-border bg-card px-3 py-2 text-sm text-foreground">
                      <option value="">Select ticket type...</option>
                      <option value="normal">🎫 Normal Tickets (Single Session)</option>
                      <option value="dayNight">☀️🌙 Day/Night Sessions (Separate Sessions)</option>
                    </select>
                  </div>)}

                {/* Ticket Types Section - Show for normal tickets */}
                {eventType === "ticketed" && ticketedType === "normal" && (<div className="p-4 rounded-lg bg-purple-500/10 border border-purple-500/20">
                    <Label className="text-sm text-muted-foreground font-semibold mb-3 block">
                      🎫 Normal Tickets - Ticket Pricing & Availability
                    </Label>
                    <p className="text-xs text-muted-foreground mb-4">Set prices and available quantity for each ticket tier</p>
                    <div className="grid gap-4">
                      <div className="grid grid-cols-2 gap-3">
                        <div>
                          <Label className="text-sm text-muted-foreground flex items-center gap-1"><Ticket className="h-3 w-3"/> 🥈 Silver Price (₹)</Label>
                          <Input type="number" min="1" step="1" value={ticketTypes[0]?.price || ""} onChange={(e) => {
                    const updated = [...ticketTypes];
                    if (!updated[0])
                        updated[0] = { name: "silver", price: "", available: "100" };
                    updated[0].price = e.target.value;
                    setTicketTypes(updated);
                }} placeholder="Price (min ₹1)" className="mt-1 bg-card border-border" required/>
                        </div>
                        <div>
                          <Label className="text-sm text-muted-foreground">Available Tickets</Label>
                          <Input type="number" min="1" value={ticketTypes[0]?.available || "100"} onChange={(e) => {
                    const updated = [...ticketTypes];
                    if (!updated[0])
                        updated[0] = { name: "silver", price: "", available: "100" };
                    updated[0].available = e.target.value;
                    setTicketTypes(updated);
                }} placeholder="Quantity" className="mt-1 bg-card border-border" required/>
                        </div>
                      </div>
                      <div className="grid grid-cols-2 gap-3">
                        <div>
                          <Label className="text-sm text-muted-foreground flex items-center gap-1"><Ticket className="h-3 w-3"/> 🥇 Gold Price (₹)</Label>
                          <Input type="number" min="1" step="1" value={ticketTypes[1]?.price || ""} onChange={(e) => {
                    const updated = [...ticketTypes];
                    if (!updated[1])
                        updated[1] = { name: "gold", price: "", available: "100" };
                    updated[1].price = e.target.value;
                    setTicketTypes(updated);
                }} placeholder="Price (min ₹1)" className="mt-1 bg-card border-border" required/>
                        </div>
                        <div>
                          <Label className="text-sm text-muted-foreground">Available Tickets</Label>
                          <Input type="number" min="1" value={ticketTypes[1]?.available || "100"} onChange={(e) => {
                    const updated = [...ticketTypes];
                    if (!updated[1])
                        updated[1] = { name: "gold", price: "", available: "100" };
                    updated[1].available = e.target.value;
                    setTicketTypes(updated);
                }} placeholder="Quantity" className="mt-1 bg-card border-border" required/>
                        </div>
                      </div>
                      <div className="grid grid-cols-2 gap-3">
                        <div>
                          <Label className="text-sm text-muted-foreground flex items-center gap-1"><Ticket className="h-3 w-3"/> 💎 Diamond Price (₹)</Label>
                          <Input type="number" min="1" step="1" value={ticketTypes[2]?.price || ""} onChange={(e) => {
                    const updated = [...ticketTypes];
                    if (!updated[2])
                        updated[2] = { name: "diamond", price: "", available: "100" };
                    updated[2].price = e.target.value;
                    setTicketTypes(updated);
                }} placeholder="Price (min ₹1)" className="mt-1 bg-card border-border" required/>
                        </div>
                        <div>
                          <Label className="text-sm text-muted-foreground">Available Tickets</Label>
                          <Input type="number" min="1" value={ticketTypes[2]?.available || "100"} onChange={(e) => {
                    const updated = [...ticketTypes];
                    if (!updated[2])
                        updated[2] = { name: "diamond", price: "", available: "100" };
                    updated[2].available = e.target.value;
                    setTicketTypes(updated);
                }} placeholder="Quantity" className="mt-1 bg-card border-border" required/>
                        </div>
                      </div>
                    </div>
                  </div>)}
                {ticketError && (<p className="text-xs text-destructive mt-2">{ticketError}</p>)}

                {/* Ticket Types Section - Show for day/night sessions */}
                {eventType === "ticketed" && ticketedType === "dayNight" && (<div className="p-4 rounded-lg bg-purple-500/10 border border-purple-500/20">
                    <Label className="text-sm text-muted-foreground font-semibold mb-3 block">
                      ☀️🌙 Day & Night Sessions - Ticket Pricing & Availability
                    </Label>
                    <p className="text-xs text-muted-foreground mb-4">Set separate prices and quantities for day and night sessions</p>
                    
                    {/* Day Session Tickets */}
                    <div className="mb-6 p-3 rounded-lg bg-blue-500/10 border border-blue-500/20">
                      <p className="text-sm font-semibold text-blue-600 mb-3">☀️ Day Session (09:00 AM)</p>
                      <div className="grid gap-4">
                        <div className="grid grid-cols-2 gap-3">
                          <div>
                            <Label className="text-sm text-muted-foreground flex items-center gap-1"><Ticket className="h-3 w-3"/> 🥈 Silver Price (₹)</Label>
                            <Input type="number" min="1" step="1" value={ticketTypes[0]?.price || ""} onChange={(e) => {
                    const updated = [...ticketTypes];
                    if (!updated[0])
                        updated[0] = { name: "silver", price: "", available: "100" };
                    updated[0].price = e.target.value;
                    setTicketTypes(updated);
                }} placeholder="Price (min ₹1)" className="mt-1 bg-card border-border" required/>
                          </div>
                          <div>
                            <Label className="text-sm text-muted-foreground">Available Tickets</Label>
                            <Input type="number" min="1" value={ticketTypes[0]?.available || "100"} onChange={(e) => {
                    const updated = [...ticketTypes];
                    if (!updated[0])
                        updated[0] = { name: "silver", price: "", available: "100" };
                    updated[0].available = e.target.value;
                    setTicketTypes(updated);
                }} placeholder="Quantity" className="mt-1 bg-card border-border" required/>
                          </div>
                        </div>
                        <div className="grid grid-cols-2 gap-3">
                          <div>
                            <Label className="text-sm text-muted-foreground flex items-center gap-1"><Ticket className="h-3 w-3"/> 🥇 Gold Price (₹)</Label>
                            <Input type="number" min="1" step="1" value={ticketTypes[1]?.price || ""} onChange={(e) => {
                    const updated = [...ticketTypes];
                    if (!updated[1])
                        updated[1] = { name: "gold", price: "", available: "100" };
                    updated[1].price = e.target.value;
                    setTicketTypes(updated);
                }} placeholder="Price (min ₹1)" className="mt-1 bg-card border-border" required/>
                          </div>
                          <div>
                            <Label className="text-sm text-muted-foreground">Available Tickets</Label>
                            <Input type="number" min="1" value={ticketTypes[1]?.available || "100"} onChange={(e) => {
                    const updated = [...ticketTypes];
                    if (!updated[1])
                        updated[1] = { name: "gold", price: "", available: "100" };
                    updated[1].available = e.target.value;
                    setTicketTypes(updated);
                }} placeholder="Quantity" className="mt-1 bg-card border-border" required/>
                          </div>
                        </div>
                        <div className="grid grid-cols-2 gap-3">
                          <div>
                            <Label className="text-sm text-muted-foreground flex items-center gap-1"><Ticket className="h-3 w-3"/> 💎 Diamond Price (₹)</Label>
                            <Input type="number" min="1" step="1" value={ticketTypes[2]?.price || ""} onChange={(e) => {
                    const updated = [...ticketTypes];
                    if (!updated[2])
                        updated[2] = { name: "diamond", price: "", available: "100" };
                    updated[2].price = e.target.value;
                    setTicketTypes(updated);
                }} placeholder="Price (min ₹1)" className="mt-1 bg-card border-border" required/>
                          </div>
                          <div>
                            <Label className="text-sm text-muted-foreground">Available Tickets</Label>
                            <Input type="number" min="1" value={ticketTypes[2]?.available || "100"} onChange={(e) => {
                    const updated = [...ticketTypes];
                    if (!updated[2])
                        updated[2] = { name: "diamond", price: "", available: "100" };
                    updated[2].available = e.target.value;
                    setTicketTypes(updated);
                }} placeholder="Quantity" className="mt-1 bg-card border-border" required/>
                          </div>
                        </div>
                      </div>
                    </div>

                    {/* Night Session Tickets */}
                    <div className="p-3 rounded-lg bg-indigo-500/10 border border-indigo-500/20">
                      <p className="text-sm font-semibold text-indigo-600 mb-3">🌙 Night Session (06:00 PM)</p>
                      <div className="grid gap-4">
                        <div className="grid grid-cols-2 gap-3">
                          <div>
                            <Label className="text-sm text-muted-foreground flex items-center gap-1"><Ticket className="h-3 w-3"/> 🥈 Silver Price (₹)</Label>
                            <Input type="number" min="1" step="1" value={ticketTypes[3]?.price || ""} onChange={(e) => {
                    const updated = [...ticketTypes];
                    if (!updated[3])
                        updated[3] = { name: "silver", price: "", available: "100" };
                    updated[3].price = e.target.value;
                    setTicketTypes(updated);
                }} placeholder="Price (min ₹1)" className="mt-1 bg-card border-border" required/>
                          </div>
                          <div>
                            <Label className="text-sm text-muted-foreground">Available Tickets</Label>
                            <Input type="number" min="1" value={ticketTypes[3]?.available || "100"} onChange={(e) => {
                    const updated = [...ticketTypes];
                    if (!updated[3])
                        updated[3] = { name: "silver", price: "", available: "100" };
                    updated[3].available = e.target.value;
                    setTicketTypes(updated);
                }} placeholder="Quantity" className="mt-1 bg-card border-border" required/>
                          </div>
                        </div>
                        <div className="grid grid-cols-2 gap-3">
                          <div>
                            <Label className="text-sm text-muted-foreground flex items-center gap-1"><Ticket className="h-3 w-3"/> 🥇 Gold Price (₹)</Label>
                            <Input type="number" min="1" step="1" value={ticketTypes[4]?.price || ""} onChange={(e) => {
                    const updated = [...ticketTypes];
                    if (!updated[4])
                        updated[4] = { name: "gold", price: "", available: "100" };
                    updated[4].price = e.target.value;
                    setTicketTypes(updated);
                }} placeholder="Price (min ₹1)" className="mt-1 bg-card border-border" required/>
                          </div>
                          <div>
                            <Label className="text-sm text-muted-foreground">Available Tickets</Label>
                            <Input type="number" min="1" value={ticketTypes[4]?.available || "100"} onChange={(e) => {
                    const updated = [...ticketTypes];
                    if (!updated[4])
                        updated[4] = { name: "gold", price: "", available: "100" };
                    updated[4].available = e.target.value;
                    setTicketTypes(updated);
                }} placeholder="Quantity" className="mt-1 bg-card border-border" required/>
                          </div>
                        </div>
                        <div className="grid grid-cols-2 gap-3">
                          <div>
                            <Label className="text-sm text-muted-foreground flex items-center gap-1"><Ticket className="h-3 w-3"/> 💎 Diamond Price (₹)</Label>
                            <Input type="number" min="1" step="1" value={ticketTypes[5]?.price || ""} onChange={(e) => {
                    const updated = [...ticketTypes];
                    if (!updated[5])
                        updated[5] = { name: "diamond", price: "", available: "100" };
                    updated[5].price = e.target.value;
                    setTicketTypes(updated);
                }} placeholder="Price (min ₹1)" className="mt-1 bg-card border-border" required/>
                          </div>
                          <div>
                            <Label className="text-sm text-muted-foreground">Available Tickets</Label>
                            <Input type="number" min="1" value={ticketTypes[5]?.available || "100"} onChange={(e) => {
                    const updated = [...ticketTypes];
                    if (!updated[5])
                        updated[5] = { name: "diamond", price: "", available: "100" };
                    updated[5].available = e.target.value;
                    setTicketTypes(updated);
                }} placeholder="Quantity" className="mt-1 bg-card border-border" required/>
                          </div>
                        </div>
                      </div>
                    </div>
                  </div>)}

                <div className="grid grid-cols-2 gap-4">
                  <div>
                    <Label className="text-sm text-muted-foreground flex items-center gap-1"><Calendar className="h-3 w-3"/> Date</Label>
                    <Input type="date" value={form.date} min={getTodayString()} onChange={(e) => setForm({ ...form, date: e.target.value })} required/>
                  </div>
                  <div>
                    <Label className="text-sm text-muted-foreground flex items-center gap-1"><Clock className="h-3 w-3"/> Time</Label>
                    <Input type="time" value={form.time} onChange={(e) => setForm({ ...form, time: e.target.value })} required/>
                  </div>
                </div>

                <div>
                  <div className="flex justify-between items-center mb-1">
                    <Label className="text-sm text-muted-foreground flex items-center gap-1"><MapPin className="h-3 w-3"/> Location</Label>
                    <span className="text-xs text-muted-foreground">{(form.location || '').length}/150</span>
                  </div>
                  <LocationAutocomplete
                    value={form.location}
                    onChange={(val) => {
                      setForm(prev => ({ ...prev, location: val }));
                      if (formErrors.location) setFormErrors(prev => ({ ...prev, location: "" }));
                    }}
                    onSelect={(payload) => {
                      if (payload?.address) {
                        setForm(prev => ({ ...prev, location: payload.address }));
                        if (formErrors.location) setFormErrors(prev => ({ ...prev, location: "" }));
                      }
                    }}
                    placeholder="Event venue name or address"
                    maxLength={150}
                    required
                    error={formErrors.location}
                  />
                </div>

                <div className="grid grid-cols-2 gap-4">
                  {eventType === "fullService" && (<div>
                      <Label className="text-sm text-muted-foreground flex items-center gap-1"><IndianRupee className="h-3 w-3"/> Price (₹)</Label>
                      <Input type="number" min="1" step="1" value={form.price} onChange={(e) => {
                    setForm({ ...form, price: e.target.value });
                    if (formErrors.price)
                        setFormErrors(prev => ({ ...prev, price: "" }));
                }} placeholder="1" required aria-invalid={Boolean(formErrors.price)}/>
                      {formErrors.price && <p className="text-xs text-destructive mt-1">{formErrors.price}</p>}
                    </div>)}
                  <div>
                    <Label className="text-sm text-muted-foreground">Category</Label>
                    <select value={form.category} onChange={(e) => {
                const val = e.target.value;
                if (val === "__new__") {
                    setShowNewCatInput(true);
                    setForm({ ...form, category: "" });
                }
                else {
                    setForm({ ...form, category: val });
                    setShowNewCatInput(false);
                }
                if (formErrors.category)
                    setFormErrors(prev => ({ ...prev, category: "" }));
            }} className="w-full rounded-md border border-border bg-card px-3 py-2 text-sm text-foreground" required>
                      <option value="">Select category...</option>
                      {categories.map((cat) => (<option key={cat} value={cat}>{cat}</option>))}
                      <option value="__new__" className="text-primary font-semibold font-bold">+ Create New Category</option>
                    </select>

                    {showNewCatInput && (<div className="mt-2 flex gap-2">
                        <Input value={newCatName} onChange={(e) => setNewCatName(e.target.value)} placeholder="New category name" maxLength={50} className="flex-1"/>
                        <Button type="button" onClick={handleCreateCategory} disabled={creatingCat} size="sm" className="bg-primary hover:bg-primary/95 text-primary-foreground">
                          {creatingCat ? <Loader2 className="h-4 w-4 animate-spin"/> : "Add"}
                        </Button>
                        <Button type="button" onClick={() => {
                    setShowNewCatInput(false);
                    setNewCatName("");
                    setForm({ ...form, category: categories[0] || "General" });
                }} variant="ghost" size="sm">
                          Cancel
                        </Button>
                      </div>)}
                  </div>
                </div>

                {/* Max Attendees - fullService only */}
                {eventType === "fullService" && (<div>
                    <Label className="text-sm text-muted-foreground flex items-center gap-1">
                      👥 Max Attendees <span className="text-xs text-muted-foreground ml-1">(0 = unlimited)</span>
                    </Label>
                    <Input type="number" min="0" step="1" max="9999" value={form.maxAttendees} onChange={(e) => {
                    setForm({ ...form, maxAttendees: e.target.value });
                    if (formErrors.maxAttendees)
                        setFormErrors(prev => ({ ...prev, maxAttendees: "" }));
                }} placeholder="e.g. 100 (leave 0 for unlimited)"/>
                    {formErrors.maxAttendees && <p className="text-xs text-destructive mt-1">{formErrors.maxAttendees}</p>}
                  </div>)}

                <div>
                  <Label className="text-sm text-muted-foreground">Status</Label>
                  <select value={form.status} onChange={(e) => setForm({ ...form, status: e.target.value })} className="w-full rounded-md border border-border bg-card px-3 py-2 text-sm text-foreground">
                    <option value="upcoming">Upcoming</option>
                    <option value="ongoing">Ongoing</option>
                    <option value="completed">Completed</option>
                  </select>
                </div>

                <div className="flex gap-3 pt-4">
                  <Button type="submit" className="flex-1 bg-gradient-primary text-primary-foreground hover:opacity-90" size="lg">
                    {editingId ? "Update Event" : "Create Event"}
                  </Button>
                  <Button type="button" variant="outline" onClick={() => setShowModal(false)} size="lg">
                    Cancel
                  </Button>
                </div>
              </form>
            </div>
          </div>)}
      </div>
    </PageLayout>);
};
export default MerchantEvents;
