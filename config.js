/* =====================================================================
   BAKERY SETTINGS: shared by the website (index.html) and the
   owner's app (admin.html). Edit this file only.
   ===================================================================== */
window.BAKERY = {
  // ---- The bakery ----------------------------------------------------
  name: "Home Bakes",               // shown in the title, footer, messages and pages
  logoTop: "H",                     // letter on the top tier of the cake logo ("" = show the name as text instead)
  logoBottom: "BAKES",              // word on the bottom tier (keep it short, about 4-6 letters)
  theme: "noir",                    // website look: "atelier" | "noir" | "studio" | "blush"

  // ---- Contact -------------------------------------------------------
  whatsapp: "",                     // country code + number, digits only, e.g. "919812345678". Orders arrive here.
  phoneShown: "",                   // how the number is shown on the site, e.g. "+91 98123 45678" ("" hides it)
  noticeDays: 1,                    // how many days ahead orders must be placed
  hours: "10 am – 8 pm",
  area: "Within 5 km",
  instagram: "",                    // full link to the bakery's Instagram ("" hides it)
  fssai: "",                        // FSSAI registration number ("" hides it)

  // ---- Payment (shown on the payment page after an order is confirmed) ----
  upiId: "",                        // the bakery's UPI ID, e.g. "yourbakery@okaxis". Payments go here!
  upiName: "",                      // name shown in the customer's UPI app ("" uses the bakery name)

  // ---- Database (Supabase → Project Settings → API, or "Connect") ----
  // Leave both empty to run in DEMO MODE: sample menu, nothing saved, admin app works with any login.
  supabaseUrl: "",
  supabaseKey: ""                   // the public "publishable" key (sb_publishable_…), NEVER the secret key
};

/* Built-in menu. Photos: free Pexels stock photos (pexels.com/license) saved in photos/, placeholders until she uploads her own.
   Built-in menu. Shown on the website only if Supabase isn't set up yet
   (or can't be reached), and used by the owner's app in demo mode.
   Once Supabase is connected, the menu lives in the database instead. */
window.BAKERY_DEFAULT_MENU = [
  {name:"Chocolate Truffle",category:"Classic",description:"Rich chocolate sponge layered with dark chocolate ganache.",price_half:450,price_1kg:800,price_2kg:1550,tag:"Bestseller",available:true,color:"#4a2618",top_color:"#2b140c",image_url:"photos/stock-truffle.jpg"},
  {name:"Butterscotch",category:"Classic",description:"Soft vanilla sponge with butterscotch cream and crunchy praline.",price_half:380,price_1kg:650,price_2kg:1250,tag:"",available:true,color:"#e8b46a",top_color:"#f6dfb0",image_url:"photos/stock-butterscotch.jpg"},
  {name:"Black Forest",category:"Classic",description:"Chocolate sponge, whipped cream, cherries and chocolate shavings.",price_half:380,price_1kg:650,price_2kg:1250,tag:"",available:true,color:"#3d1f14",top_color:"#fff4ef",image_url:"photos/stock-black-forest.jpg"},
  {name:"Pineapple",category:"Fruit",description:"Light vanilla sponge with fresh cream and pineapple chunks.",price_half:330,price_1kg:550,price_2kg:1050,tag:"",available:true,color:"#f6e3a1",top_color:"#fff7d6",image_url:"photos/stock-pineapple.jpg"},
  {name:"Red Velvet",category:"Premium",description:"Velvety red cocoa sponge with smooth cream cheese frosting.",price_half:480,price_1kg:850,price_2kg:1650,tag:"Popular",available:true,color:"#b3202f",top_color:"#fff5f2",image_url:"photos/stock-red-velvet.jpg"},
  {name:"Rasmalai",category:"Premium",description:"Saffron-cardamom sponge with rasmalai cream and pistachios.",price_half:500,price_1kg:900,price_2kg:1750,tag:"",available:true,color:"#f3e2b8",top_color:"#fff8e7",image_url:"photos/stock-rasmalai.jpg"},
  {name:"Blueberry",category:"Fruit",description:"Vanilla sponge with blueberry compote and whipped cream.",price_half:480,price_1kg:850,price_2kg:1650,tag:"",available:true,color:"#6b5ca5",top_color:"#eae6ff",image_url:"photos/stock-blueberry.jpg"},
  {name:"Fresh Fruit",category:"Fruit",description:"Vanilla sponge topped with seasonal fresh fruits and cream.",price_half:450,price_1kg:800,price_2kg:1550,tag:"",available:true,color:"#f5e6c8",top_color:"#fffaf0",image_url:"photos/stock-fresh-fruit.jpg"},
  {name:"Chocolate Hazelnut",category:"Premium",description:"Chocolate sponge with hazelnut praline cream and roasted nuts.",price_half:520,price_1kg:950,price_2kg:1850,tag:"",available:true,color:"#6b3e26",top_color:"#a86b3c",image_url:"photos/stock-hazelnut.jpg"},
  {name:"Mango",category:"Fruit",description:"Fresh mango cream cake. Back when mangoes are in season.",price_half:420,price_1kg:750,price_2kg:1450,tag:"",available:false,color:"#f8b133",top_color:"#ffe08a",image_url:"photos/stock-mango.jpg"}
];

/* Built-in extras (candles, knife…). Like the menu: shown only if Supabase isn't
   set up; once it is, she edits extras in her app. */
window.BAKERY_DEFAULT_ADDONS = [
  {name:"Birthday candles", price:30, available:true},
  {name:"Number candle", price:50, available:true, ask:"Age"},
  {name:"Cake knife", price:20, available:true},
  {name:'"Happy Birthday" topper', price:100, available:true}
];

/* Drawn cake, used wherever a cake has no photo yet. */
window.BAKERY_CAKE_SVG = function (c) {
  const ok = v => /^#[0-9a-f]{3,8}$/i.test(v || "") ? v : null;
  const sp = ok(c.color) || "#c98a5a", tp = ok(c.top_color) || "#fff4ef";
  const top = /forest|fruit|cherry/i.test(c.name || "")
    ? '<circle cx="78" cy="44" r="9" fill="#c8102e"/><circle cx="122" cy="44" r="9" fill="#c8102e"/><circle cx="100" cy="38" r="9" fill="#c8102e"/><circle cx="97" cy="35" r="2.5" fill="#fff" opacity=".7"/>'
    : '<circle cx="100" cy="40" r="10" fill="#e0245e"/><circle cx="97" cy="37" r="3" fill="#fff" opacity=".6"/>';
  return `<svg viewBox="0 0 200 150" aria-hidden="true"><ellipse cx="100" cy="132" rx="82" ry="10" fill="#3b1d14" opacity=".12"/><ellipse cx="100" cy="124" rx="84" ry="12" fill="#fff"/><path d="M36 62h128v54c0 7-29 12-64 12s-64-5-64-12z" fill="${sp}"/><path d="M140 62h24v54c0 5-10 9-24 11z" fill="#000" opacity=".14"/><path d="M40 70v40" stroke="#fff" stroke-width="5" opacity=".18" stroke-linecap="round"/><path d="M36 88c0 6 29 11 64 11s64-5 64-11" stroke="${tp}" stroke-width="6" fill="none" opacity=".9"/><ellipse cx="100" cy="62" rx="64" ry="14" fill="${tp}"/><path d="M36 62c0 8 29 14 64 14s64-6 64-14v8c-4 0-4 10-9 10s-5-14-10-14-4 18-10 18-5-14-10-14-4 8-9 8-5-8-10-8-4 14-9 14-5-14-10-14-4 9-9 9-5-12-10-12-4 6-9 6-4-6-9-6z" fill="${tp}"/>${top}</svg>`;
};
