import dotenv from "dotenv";
import mongoose from "mongoose";
import { connectDB } from "../src/config/db.js";
import User from "../src/models/User.js";
import Service from "../src/models/Service.js";
import Event from "../src/models/Event.js";
import { uploadToCloudinary } from "../src/utils/cloudinary.js";

dotenv.config();

const SERVICES_DATA = [
  {
    name: "Home Cleaning & Setup",
    description: "Quick and thorough home cleaning before and after small family gatherings or parties.",
    price: 1500,
    category: "Cleaning",
    highlights: ["Living room & kitchen", "Eco-friendly supplies", "Same-day service"],
    imageUrl: "https://images.unsplash.com/photo-1581578731548-c6464f3c3d69?w=800&q=80",
  },
  {
    name: "Birthday Cake & Bakery",
    description: "Freshly baked custom birthday cakes, cupcakes, and pastries for everyday celebrations.",
    price: 1200,
    category: "Food & Beverage",
    highlights: ["Freshly baked", "Eggless options", "Home delivery"],
    imageUrl: "https://images.unsplash.com/photo-1578985545062-69928b1d9587?w=800&q=80",
  },
  {
    name: "Flower Bouquet Delivery",
    description: "Fresh daily flower bouquets and simple table arrangements for birthdays, anniversaries, and home visits.",
    price: 800,
    category: "Decor",
    highlights: ["Fresh roses & lilies", "Hand-tied bouquets", "On-time delivery"],
    imageUrl: "https://images.unsplash.com/photo-1563241527-3004b7be0ee0?w=800&q=80",
  },
  {
    name: "Family Photography",
    description: "Friendly photographer for birthday parties, baby showers, and family get-togethers.",
    price: 3500,
    category: "Media",
    highlights: ["2-hour coverage", "50 edited photos", "Digital album"],
    imageUrl: "https://images.unsplash.com/photo-1542038784456-1ea8e935640e?w=800&q=80",
  },
  {
    name: "DJ & Sound Setup",
    description: "Compact speaker system and DJ playlist setup for house parties and terrace gatherings.",
    price: 2500,
    category: "Entertainment",
    highlights: ["2 wireless mics", "Bluetooth & DJ mixer", "Setup included"],
    imageUrl: "https://images.unsplash.com/photo-1516450360452-9312f5e86fc7?w=800&q=80",
  },
  {
    name: "Home Catering Tiffin",
    description: "Homestyle buffet meals and snacks for 15 to 50 guests with serving utensils.",
    price: 4500,
    category: "Food & Beverage",
    highlights: ["Veg & non-veg menus", "Hot delivery", "Serving plates included"],
    imageUrl: "https://images.unsplash.com/photo-1555244162-803834f70033?w=800&q=80",
  },
  {
    name: "Balloon Decoration",
    description: "Colorful balloon arches, backdrop banners, and fairy lights for home birthday parties.",
    price: 1800,
    category: "Decor",
    highlights: ["Custom color theme", "Happy Birthday backdrop", "Quick 1-hour setup"],
    imageUrl: "https://images.unsplash.com/photo-1530103862676-de8c9debad1d?w=800&q=80",
  },
  {
    name: "Tent & Chair Rental",
    description: "Simple outdoor canopy tent, folding chairs, and tables for backyard or society events.",
    price: 2200,
    category: "Logistics",
    highlights: ["20 chairs & 2 tables", "Waterproof canopy", "Pickup & drop included"],
    imageUrl: "https://images.unsplash.com/photo-1519167758481-83f550bb49b3?w=800&q=80",
  },
  {
    name: "Mehendi Artist",
    description: "Traditional and simple modern henna designs for family functions and festivals.",
    price: 1500,
    category: "Beauty",
    highlights: ["Natural henna", "Bridal & guest designs", "Home visit"],
    imageUrl: "https://images.unsplash.com/photo-1595981267035-7b04ca84a82d?w=800&q=80",
  },
  {
    name: "Car & Guest Pickup",
    description: "Clean AC sedan or SUV for airport pickups and local guest transport.",
    price: 2000,
    category: "Logistics",
    highlights: ["Experienced driver", "AC vehicle", "4-hour local package"],
    imageUrl: "https://images.unsplash.com/photo-1549317661-bd32c8ce0db2?w=800&q=80",
  },
];

const EVENTS_DATA = [
  {
    title: "Weekend Yoga in the Park",
    description: "A refreshing morning yoga and breathing session in the local park for all age groups.",
    datetime: new Date("2026-12-20T07:00:00"),
    location: "Central Park Lawn",
    price: 200,
    category: "Wellness",
    imageUrl: "https://images.unsplash.com/photo-1544367567-0f2fcb009e0b?w=800&q=80",
  },
  {
    title: "Neighborhood Food Fair",
    description: "Enjoy homemade snacks, street food stalls, and fresh juices with family and neighbors.",
    datetime: new Date("2026-12-22T17:00:00"),
    location: "Community Ground",
    price: 150,
    category: "Food",
    imageUrl: "https://images.unsplash.com/photo-1555939594-58d7cb561ad1?w=800&q=80",
  },
  {
    title: "Kids Drawing Workshop",
    description: "Fun weekend drawing and coloring session for kids aged 5 to 12 with art supplies provided.",
    datetime: new Date("2026-12-24T10:30:00"),
    location: "City Library Hall",
    price: 300,
    category: "Workshop",
    imageUrl: "https://images.unsplash.com/photo-1513364776144-60967b0f800f?w=800&q=80",
  },
  {
    title: "Sunday Farmers Market",
    description: "Shop fresh organic vegetables, fruits, honey, and homemade bread directly from local farmers.",
    datetime: new Date("2026-12-27T08:00:00"),
    location: "Greenfield Square",
    price: 100,
    category: "Market",
    imageUrl: "https://images.unsplash.com/photo-1488459716781-31db52582fe9?w=800&q=80",
  },
  {
    title: "Acoustic Music Evening",
    description: "Relaxing live guitar and singing evening at a cozy outdoor cafe.",
    datetime: new Date("2026-12-28T18:30:00"),
    location: "Garden Cafe",
    price: 350,
    category: "Music",
    imageUrl: "https://images.unsplash.com/photo-1511671782779-c97d3d27a1d4?w=800&q=80",
  },
  {
    title: "Home Gardening Meetup",
    description: "Learn simple tips for growing herbs, tomatoes, and indoor plants on your balcony.",
    datetime: new Date("2026-12-30T09:30:00"),
    location: "Botanical Nursery",
    price: 250,
    category: "Workshop",
    imageUrl: "https://images.unsplash.com/photo-1416879595882-3373a0480b5b?w=800&q=80",
  },
  {
    title: "Community Book Swap",
    description: "Bring your finished books and exchange them for new reads over a cup of coffee.",
    datetime: new Date("2027-01-03T11:00:00"),
    location: "Corner Bookshop",
    price: 100,
    category: "Community",
    imageUrl: "https://images.unsplash.com/photo-1524995997946-a1c2e315a42f?w=800&q=80",
  },
  {
    title: "Family Movie Night",
    description: "Outdoor big-screen family movie screening with popcorn and beanbags.",
    datetime: new Date("2027-01-05T19:00:00"),
    location: "Lakeside Amphitheater",
    price: 250,
    category: "Entertainment",
    imageUrl: "https://images.unsplash.com/photo-1489599849927-2ee91cede3ba?w=800&q=80",
  },
  {
    title: "Morning Cycling Club",
    description: "Easy 10 km morning group cycling ride followed by breakfast.",
    datetime: new Date("2027-01-08T06:30:00"),
    location: "Lakeview Gate",
    price: 150,
    category: "Sports",
    imageUrl: "https://images.unsplash.com/photo-1541625602330-2277a4c46182?w=800&q=80",
  },
  {
    title: "Local Craft & Pottery Fair",
    description: "Browse handmade clay pots, candles, and everyday home decor by local artisans.",
    datetime: new Date("2027-01-10T10:00:00"),
    location: "Town Hall Courtyard",
    price: 200,
    category: "Market",
    imageUrl: "https://images.unsplash.com/photo-1565193566173-7a0ee3dbe261?w=800&q=80",
  },
];

async function fetchImageBuffer(url) {
  const res = await fetch(url);
  if (res.ok) {
    const arrBuf = await res.arrayBuffer();
    return Buffer.from(arrBuf);
  }
  const fallback = await fetch("https://images.unsplash.com/photo-1519167758481-83f550bb49b3?w=800&q=80");
  if (!fallback.ok) throw new Error(`Failed to fetch image: ${url} (${res.status})`);
  const arrBuf = await fallback.arrayBuffer();
  return Buffer.from(arrBuf);
}

async function run() {
  await connectDB();

  const merchant =
    (await User.findOne({ email: "merchant@gmail.com" })) ||
    (await User.findOne({ role: "merchant" }));

  if (!merchant) {
    throw new Error("No merchant user found in MongoDB.");
  }

  console.log(`Found merchant: ${merchant.email} (${merchant._id})`);

  // Ensure merchant has enough slot limits for 10 services and 10 events
  if ((merchant.maxEvents || 0) < 10 || (merchant.maxServices || 0) < 10) {
    merchant.maxEvents = Math.max(merchant.maxEvents || 0, 10);
    merchant.maxServices = Math.max(merchant.maxServices || 0, 10);
    await merchant.save();
  }

  // Upload and seed 10 services
  const createdServices = [];
  for (const item of SERVICES_DATA) {
    const buffer = await fetchImageBuffer(item.imageUrl);
    const uploaded = await uploadToCloudinary(buffer, "joyevents/services");
    const service = await Service.create({
      name: item.name,
      description: item.description,
      price: item.price,
      category: item.category,
      highlights: item.highlights,
      image: uploaded.url,
      imagePublicId: uploaded.public_id,
      gallery: [uploaded.url],
      active: true,
      createdBy: merchant._id,
    });
    createdServices.push(service.name);
    console.log(`Service created + uploaded to Cloudinary: ${service.name}`);
  }

  // Upload and seed 10 events
  const createdEvents = [];
  for (const item of EVENTS_DATA) {
    const buffer = await fetchImageBuffer(item.imageUrl);
    const uploaded = await uploadToCloudinary(buffer, "joyevents/events");
    const event = await Event.create({
      title: item.title,
      description: item.description,
      datetime: item.datetime,
      location: item.location,
      price: item.price,
      category: item.category,
      status: "upcoming",
      image: uploaded.url,
      imagePublicId: uploaded.public_id,
      gallery: [uploaded.url],
      createdBy: merchant._id,
    });
    createdEvents.push(event.title);
    console.log(`Event created + uploaded to Cloudinary: ${event.title}`);
  }

  console.log(`\nDone! Created ${createdServices.length} services and ${createdEvents.length} events for ${merchant.email}.`);
  await mongoose.connection.close();
  process.exit(0);
}

run().catch(async (err) => {
  console.error("Seed merchant data error:", err?.message || err);
  try { await mongoose.connection.close(); } catch {}
  process.exit(1);
});
