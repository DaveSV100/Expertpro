import '../models/models.dart';
import 'mock_database.dart';

/// Realistic demo data covering every collection so the full app can be
/// exercised end to end. Demo logins (password: `demo1234`):
///   customer:  maria@demo.com
///   provider:  carlos@demo.com
///   company:   info@voltedge.com
///   admin:     admin@expertpro.com
class SeedData {
  static void populate(MockDatabase db) {
    final now = DateTime.now();
    DateTime ago({int d = 0, int h = 0}) =>
        now.subtract(Duration(days: d, hours: h));
    DateTime ahead({int d = 0, int h = 0}) =>
        now.add(Duration(days: d, hours: h));

    // ---------------- Categories ----------------
    db.categories.addAll(const [
      ServiceCategory(id: 'cat-plumbing', name: 'Plumbing', iconName: 'plumbing', description: 'Leaks, installs, drains and water heaters', trending: true),
      ServiceCategory(id: 'cat-electrical', name: 'Electrical', iconName: 'electrical_services', description: 'Wiring, panels, lighting and EV chargers', trending: true),
      ServiceCategory(id: 'cat-hvac', name: 'HVAC', iconName: 'hvac', description: 'Heating, cooling and ventilation'),
      ServiceCategory(id: 'cat-cleaning', name: 'Cleaning', iconName: 'cleaning_services', description: 'Home, office and deep cleaning', trending: true),
      ServiceCategory(id: 'cat-carpentry', name: 'Carpentry', iconName: 'carpenter', description: 'Custom builds, repairs and installs'),
      ServiceCategory(id: 'cat-painting', name: 'Painting', iconName: 'format_paint', description: 'Interior and exterior painting'),
      ServiceCategory(id: 'cat-it', name: 'IT & Networks', iconName: 'computer', description: 'Computers, WiFi, smart home and security'),
      ServiceCategory(id: 'cat-appliance', name: 'Appliance Repair', iconName: 'kitchen', description: 'Washers, dryers, fridges and ovens'),
      ServiceCategory(id: 'cat-landscaping', name: 'Landscaping', iconName: 'grass', description: 'Lawns, gardens and outdoor projects'),
      ServiceCategory(id: 'cat-engineering', name: 'Engineering & Design', iconName: 'architecture', description: 'Structural, CAD and inspections'),
    ]);

    db.subcategories.addAll(const [
      ServiceSubcategory(id: 'sub-leak', categoryId: 'cat-plumbing', name: 'Leak Repair'),
      ServiceSubcategory(id: 'sub-heater', categoryId: 'cat-plumbing', name: 'Water Heaters'),
      ServiceSubcategory(id: 'sub-drain', categoryId: 'cat-plumbing', name: 'Drain Cleaning'),
      ServiceSubcategory(id: 'sub-panel', categoryId: 'cat-electrical', name: 'Panel Upgrades'),
      ServiceSubcategory(id: 'sub-lighting', categoryId: 'cat-electrical', name: 'Lighting'),
      ServiceSubcategory(id: 'sub-ev', categoryId: 'cat-electrical', name: 'EV Chargers'),
      ServiceSubcategory(id: 'sub-ac', categoryId: 'cat-hvac', name: 'AC Repair'),
      ServiceSubcategory(id: 'sub-furnace', categoryId: 'cat-hvac', name: 'Furnace Service'),
      ServiceSubcategory(id: 'sub-deep', categoryId: 'cat-cleaning', name: 'Deep Cleaning'),
      ServiceSubcategory(id: 'sub-moveout', categoryId: 'cat-cleaning', name: 'Move-out Cleaning'),
      ServiceSubcategory(id: 'sub-cabinets', categoryId: 'cat-carpentry', name: 'Cabinets'),
      ServiceSubcategory(id: 'sub-interior', categoryId: 'cat-painting', name: 'Interior'),
      ServiceSubcategory(id: 'sub-wifi', categoryId: 'cat-it', name: 'WiFi & Networking'),
      ServiceSubcategory(id: 'sub-smarthome', categoryId: 'cat-it', name: 'Smart Home'),
      ServiceSubcategory(id: 'sub-washer', categoryId: 'cat-appliance', name: 'Washer & Dryer'),
      ServiceSubcategory(id: 'sub-lawn', categoryId: 'cat-landscaping', name: 'Lawn Care'),
      ServiceSubcategory(id: 'sub-structural', categoryId: 'cat-engineering', name: 'Structural Reports'),
    ]);

    // ---------------- Users ----------------
    AppUser u(String id, String email, UserRole role, String name,
        {String? phone, bool done = true}) {
      final user = AppUser(
        id: id, email: email, password: 'demo1234', role: role, name: name,
        phone: phone ?? '+1 555 010 ${id.hashCode % 9000 + 1000}',
        createdAt: ago(d: 200), onboardingComplete: done,
      );
      db.users.add(user);
      return user;
    }

    // Admin
    u('admin-1', 'admin@expertpro.com', UserRole.admin, 'Alex Admin');

    // Customers
    u('cust-1', 'maria@demo.com', UserRole.customer, 'Maria González');
    u('cust-2', 'james@demo.com', UserRole.customer, 'James Carter');
    u('cust-3', 'priya@demo.com', UserRole.customer, 'Priya Sharma');
    u('cust-4', 'lucas@demo.com', UserRole.customer, 'Lucas Mendoza');

    db.customerProfiles.addAll([
      CustomerProfile(userId: 'cust-1', preferredCategoryIds: ['cat-plumbing', 'cat-cleaning']),
      CustomerProfile(userId: 'cust-2', preferredCategoryIds: ['cat-it']),
      CustomerProfile(userId: 'cust-3', preferredCategoryIds: ['cat-electrical', 'cat-hvac']),
      CustomerProfile(userId: 'cust-4', preferredCategoryIds: ['cat-landscaping']),
    ]);

    db.addresses.addAll([
      Address(id: 'addr-1', userId: 'cust-1', label: 'Home', line1: '742 Maple Ave', city: 'Austin', state: 'TX', zip: '78701', isDefault: true),
      Address(id: 'addr-2', userId: 'cust-1', label: 'Office', line1: '500 Congress Ave, Suite 200', city: 'Austin', state: 'TX', zip: '78704'),
      Address(id: 'addr-3', userId: 'cust-2', label: 'Home', line1: '18 Birchwood Ln', city: 'Austin', state: 'TX', zip: '78745', isDefault: true),
      Address(id: 'addr-4', userId: 'cust-3', label: 'Home', line1: '2204 Rio Grande St', city: 'Austin', state: 'TX', zip: '78705', isDefault: true),
      Address(id: 'addr-5', userId: 'cust-4', label: 'Home', line1: '901 Oakcrest Dr', city: 'Round Rock', state: 'TX', zip: '78664', isDefault: true),
    ]);

    // Providers
    u('prov-1', 'carlos@demo.com', UserRole.provider, 'Carlos Rivera');
    u('prov-2', 'dana@demo.com', UserRole.provider, 'Dana Whitfield');
    u('prov-3', 'omar@demo.com', UserRole.provider, 'Omar Haddad');
    u('prov-4', 'sofia@demo.com', UserRole.provider, 'Sofía Delgado');
    u('prov-5', 'ken@demo.com', UserRole.provider, 'Ken Nakamura');
    u('prov-6', 'lena@demo.com', UserRole.provider, 'Lena Petrova');
    u('prov-7', 'mike@demo.com', UserRole.provider, 'Mike O’Brien');
    u('prov-8', 'rosa@demo.com', UserRole.provider, 'Rosa Fuentes');

    db.providerProfiles.addAll([
      ProviderProfile(
        userId: 'prov-1', headline: 'Master Plumber · Same-day service',
        bio: 'Licensed master plumber with 12 years of residential and light-commercial experience. Specializing in leak detection, tankless water heaters and full repipes. Clean work, upfront pricing, satisfaction guaranteed.',
        categoryIds: ['cat-plumbing'], skills: ['Leak detection', 'Tankless heaters', 'Repiping', 'Gas lines'],
        certifications: ['TX Master Plumber M-40512', 'Backflow Prevention'], licenses: ['M-40512'],
        yearsExperience: 12, serviceArea: 'Austin metro · 25 mi radius', hourlyRate: 95, calloutFee: 49,
        verification: VerificationStatus.verified, instantBooking: true, featured: true,
        rating: 4.9, reviewCount: 214, completedJobs: 480, responseRate: 0.98, completionRate: 0.99, responseMinutes: 12,
      ),
      ProviderProfile(
        userId: 'prov-2', headline: 'Licensed Electrician · EV charger expert',
        bio: 'Residential electrician focused on panel upgrades, EV charger installs and whole-home surge protection. Tesla and ChargePoint certified installer.',
        categoryIds: ['cat-electrical'], skills: ['Panel upgrades', 'EV chargers', 'Recessed lighting', 'Surge protection'],
        certifications: ['TX Journeyman 88231', 'Tesla Certified Installer'], licenses: ['J-88231'],
        yearsExperience: 9, serviceArea: 'Austin + Round Rock', hourlyRate: 110, calloutFee: 59,
        verification: VerificationStatus.verified, instantBooking: true, featured: true,
        rating: 4.8, reviewCount: 167, completedJobs: 350, responseRate: 0.95, completionRate: 0.97, responseMinutes: 25,
      ),
      ProviderProfile(
        userId: 'prov-3', headline: 'HVAC Engineer · Energy-efficient systems',
        bio: 'Mechanical engineer turned HVAC specialist. Diagnostics-first approach: I fix the root cause, not the symptom. Mini-splits, heat pumps and smart thermostats.',
        categoryIds: ['cat-hvac', 'cat-engineering'], skills: ['Heat pumps', 'Mini-splits', 'Load calculations', 'Smart thermostats'],
        certifications: ['EPA 608 Universal', 'NATE Certified'], licenses: ['TACLA-77120'],
        yearsExperience: 11, serviceArea: 'Greater Austin', hourlyRate: 120, calloutFee: 79,
        verification: VerificationStatus.verified, instantBooking: false,
        rating: 4.9, reviewCount: 98, completedJobs: 210, responseRate: 0.92, completionRate: 0.98, responseMinutes: 45,
      ),
      ProviderProfile(
        userId: 'prov-4', headline: 'Premium Home & Office Cleaning',
        bio: 'Detail-obsessed cleaning specialist. Eco-friendly products, hotel-grade standards, flexible scheduling. Recurring plans available with loyalty discounts.',
        categoryIds: ['cat-cleaning'], skills: ['Deep cleaning', 'Move-out cleaning', 'Office cleaning', 'Eco products'],
        certifications: ['ISSA CMI Certified'],
        yearsExperience: 7, serviceArea: 'Austin central + south', hourlyRate: 45, calloutFee: 0,
        verification: VerificationStatus.verified, instantBooking: true,
        rating: 4.7, reviewCount: 312, completedJobs: 890, responseRate: 0.99, completionRate: 0.96, responseMinutes: 8,
      ),
      ProviderProfile(
        userId: 'prov-5', headline: 'IT & Smart Home Consultant',
        bio: 'Former enterprise network engineer. I design rock-solid home WiFi, smart-home automation and small-office networks. No jargon, just systems that work.',
        categoryIds: ['cat-it'], skills: ['Mesh WiFi', 'Home Assistant', 'Security cameras', 'Small office IT'],
        certifications: ['CCNA', 'CompTIA Network+'],
        yearsExperience: 14, serviceArea: 'Austin metro (remote available)', hourlyRate: 90, calloutFee: 0,
        verification: VerificationStatus.verified, instantBooking: true,
        rating: 5.0, reviewCount: 76, completedJobs: 140, responseRate: 0.97, completionRate: 1.0, responseMinutes: 15,
      ),
      ProviderProfile(
        userId: 'prov-6', headline: 'Interior Painter · Color consultations',
        bio: 'Fine-finish interior painting with free color consultation. Cabinets, accent walls and full repaints. Meticulous prep and dust-free sanding.',
        categoryIds: ['cat-painting'], skills: ['Cabinet refinishing', 'Color consulting', 'Wallpaper removal'],
        yearsExperience: 8, serviceArea: 'Austin + Cedar Park', hourlyRate: 55, calloutFee: 0,
        verification: VerificationStatus.pending, instantBooking: false,
        rating: 4.6, reviewCount: 54, completedJobs: 120, responseRate: 0.88, completionRate: 0.94, responseMinutes: 120,
      ),
      ProviderProfile(
        userId: 'prov-7', headline: 'Carpenter & Handyman · Custom builds',
        bio: 'Third-generation carpenter. Built-ins, decks, door installs and the long tail of home repairs done right the first time.',
        categoryIds: ['cat-carpentry'], skills: ['Built-ins', 'Decks', 'Trim work', 'Door installation'],
        yearsExperience: 18, serviceArea: 'Austin metro', hourlyRate: 75, calloutFee: 25,
        verification: VerificationStatus.verified, instantBooking: true,
        rating: 4.8, reviewCount: 142, completedJobs: 310, responseRate: 0.9, completionRate: 0.97, responseMinutes: 90,
      ),
      ProviderProfile(
        userId: 'prov-8', headline: 'Appliance Repair · All major brands',
        bio: 'Factory-trained appliance technician for Samsung, LG, Whirlpool and Bosch. Most repairs completed in a single visit with parts on the truck.',
        categoryIds: ['cat-appliance'], skills: ['Washers', 'Refrigerators', 'Ovens', 'Dishwashers'],
        certifications: ['Samsung Factory Certified', 'EPA 608 Type I'],
        yearsExperience: 10, serviceArea: 'Austin + Pflugerville', hourlyRate: 85, calloutFee: 39,
        verification: VerificationStatus.unverified, instantBooking: true,
        rating: 4.5, reviewCount: 89, completedJobs: 260, responseRate: 0.85, completionRate: 0.93, responseMinutes: 60,
      ),
    ]);

    // Companies
    u('comp-1', 'info@voltedge.com', UserRole.company, 'VoltEdge Electrical Co.');
    u('comp-2', 'hello@sparklepro.com', UserRole.company, 'SparklePro Cleaning');

    db.companyProfiles.addAll([
      CompanyProfile(
        userId: 'comp-1', legalName: 'VoltEdge Electrical LLC',
        description: 'Full-service electrical contractor with a 6-person licensed crew. Residential, commercial and solar-ready installations across Central Texas.',
        website: 'voltedge.example.com', teamSize: 6, foundedYear: 2015,
        teamMemberUserIds: ['prov-2'],
      ),
      CompanyProfile(
        userId: 'comp-2', legalName: 'SparklePro Services Inc.',
        description: 'Commercial and residential cleaning teams with background-checked staff, insured up to \$2M, serving 400+ recurring clients.',
        website: 'sparklepro.example.com', teamSize: 14, foundedYear: 2018,
        teamMemberUserIds: ['prov-4'],
      ),
    ]);

    db.providerProfiles.addAll([
      ProviderProfile(
        userId: 'comp-1', headline: 'Electrical contractor · 6 licensed pros',
        bio: 'VoltEdge handles everything from a flickering light to a full commercial fit-out. Same-week scheduling, 2-year workmanship warranty.',
        categoryIds: ['cat-electrical'], skills: ['Commercial wiring', 'Solar prep', 'Panel upgrades', 'Generators'],
        certifications: ['TECL 34009'], licenses: ['TECL-34009'],
        yearsExperience: 11, serviceArea: 'Central Texas', hourlyRate: 125, calloutFee: 0,
        verification: VerificationStatus.verified, instantBooking: true, featured: true,
        rating: 4.7, reviewCount: 230, completedJobs: 1200, responseRate: 0.96, completionRate: 0.98, responseMinutes: 30,
      ),
      ProviderProfile(
        userId: 'comp-2', headline: 'Cleaning teams for homes & offices',
        bio: 'Background-checked, insured cleaning crews. Recurring plans, one-time deep cleans and post-construction cleanup.',
        categoryIds: ['cat-cleaning'], skills: ['Recurring plans', 'Post-construction', 'Office cleaning'],
        yearsExperience: 8, serviceArea: 'Austin metro', hourlyRate: 50, calloutFee: 0,
        verification: VerificationStatus.verified, instantBooking: true,
        rating: 4.6, reviewCount: 410, completedJobs: 2600, responseRate: 0.99, completionRate: 0.95, responseMinutes: 10,
      ),
    ]);

    // ---------------- Services ----------------
    db.services.addAll([
      Service(id: 'svc-1', providerUserId: 'prov-1', categoryId: 'cat-plumbing', subcategoryId: 'sub-leak', title: 'Leak Detection & Repair', description: 'Electronic leak detection and same-visit repair for most pipe leaks. Includes camera inspection where needed.', price: 95, durationMinutes: 90, aiTags: ['leak', 'pipe', 'water damage', 'urgent']),
      Service(id: 'svc-2', providerUserId: 'prov-1', categoryId: 'cat-plumbing', subcategoryId: 'sub-heater', title: 'Tankless Water Heater Install', description: 'Supply and install of tankless water heater, including gas line check and permit handling.', price: 1850, fixedPrice: true, instantBooking: false, durationMinutes: 300, aiTags: ['water heater', 'tankless', 'install']),
      Service(id: 'svc-3', providerUserId: 'prov-1', categoryId: 'cat-plumbing', subcategoryId: 'sub-drain', title: 'Drain Cleaning', description: 'Hydro-jet or auger drain clearing for kitchen, bath and main lines. Camera verification included.', price: 149, fixedPrice: true, durationMinutes: 60, aiTags: ['drain', 'clog', 'sewer']),
      Service(id: 'svc-4', providerUserId: 'prov-2', categoryId: 'cat-electrical', subcategoryId: 'sub-ev', title: 'EV Charger Installation (Level 2)', description: 'Level 2 EV charger install including 240V circuit, breaker and permit. Tesla Wall Connector or universal.', price: 650, fixedPrice: true, durationMinutes: 240, aiTags: ['ev', 'charger', 'tesla', '240v']),
      Service(id: 'svc-5', providerUserId: 'prov-2', categoryId: 'cat-electrical', subcategoryId: 'sub-panel', title: 'Electrical Panel Upgrade', description: '200A panel upgrade with whole-home surge protection. City permit and inspection included.', price: 2400, fixedPrice: true, instantBooking: false, durationMinutes: 480, aiTags: ['panel', 'breaker', '200 amp']),
      Service(id: 'svc-6', providerUserId: 'prov-2', categoryId: 'cat-electrical', subcategoryId: 'sub-lighting', title: 'Recessed Lighting (per 6 lights)', description: 'Six LED recessed lights installed with dimmer. Clean cuts, patched and paint-ready.', price: 590, fixedPrice: true, durationMinutes: 240, aiTags: ['lighting', 'led', 'dimmer']),
      Service(id: 'svc-7', providerUserId: 'prov-3', categoryId: 'cat-hvac', subcategoryId: 'sub-ac', title: 'AC Diagnostic & Repair', description: 'Full-system diagnostic with written findings. Repair quoted before any work begins.', price: 120, durationMinutes: 90, aiTags: ['ac', 'cooling', 'not cooling', 'freon']),
      Service(id: 'svc-8', providerUserId: 'prov-3', categoryId: 'cat-hvac', subcategoryId: 'sub-furnace', title: 'Heat Pump Installation Consult', description: 'Engineering-grade load calculation and heat pump system design with itemized quote.', price: 200, fixedPrice: true, instantBooking: false, durationMinutes: 120, aiTags: ['heat pump', 'energy', 'install']),
      Service(id: 'svc-9', providerUserId: 'prov-4', categoryId: 'cat-cleaning', subcategoryId: 'sub-deep', title: 'Deep Cleaning (3bd/2ba)', description: 'Top-to-bottom deep clean: baseboards, inside appliances, bathrooms descaled, floors hand-finished.', price: 280, fixedPrice: true, durationMinutes: 300, aiTags: ['deep clean', 'house']),
      Service(id: 'svc-10', providerUserId: 'prov-4', categoryId: 'cat-cleaning', subcategoryId: 'sub-moveout', title: 'Move-out Cleaning', description: 'Deposit-back guarantee move-out clean, including oven, fridge and cabinet interiors.', price: 340, fixedPrice: true, durationMinutes: 360, aiTags: ['move out', 'deposit', 'rental']),
      Service(id: 'svc-11', providerUserId: 'prov-5', categoryId: 'cat-it', subcategoryId: 'sub-wifi', title: 'Whole-Home Mesh WiFi Setup', description: 'Site survey, mesh system install and optimization. Guaranteed coverage in every room.', price: 250, fixedPrice: true, durationMinutes: 180, aiTags: ['wifi', 'internet', 'slow', 'mesh']),
      Service(id: 'svc-12', providerUserId: 'prov-5', categoryId: 'cat-it', subcategoryId: 'sub-smarthome', title: 'Smart Home Automation Setup', description: 'Locks, lights, cameras and routines configured under one app. Walkthrough training included.', price: 90, durationMinutes: 120, aiTags: ['smart home', 'camera', 'automation']),
      Service(id: 'svc-13', providerUserId: 'prov-6', categoryId: 'cat-painting', subcategoryId: 'sub-interior', title: 'Interior Room Painting', description: 'Walls, trim and ceiling, two coats premium paint, full prep and clean-up. Per standard room.', price: 420, fixedPrice: true, instantBooking: false, durationMinutes: 480, aiTags: ['paint', 'interior', 'walls']),
      Service(id: 'svc-14', providerUserId: 'prov-7', categoryId: 'cat-carpentry', subcategoryId: 'sub-cabinets', title: 'Custom Built-in Shelving', description: 'Design and build custom built-ins. Hardwood or paint-grade, scribed to your walls.', price: 85, instantBooking: false, durationMinutes: 480, aiTags: ['shelving', 'built-in', 'custom']),
      Service(id: 'svc-15', providerUserId: 'prov-7', categoryId: 'cat-carpentry', title: 'Handyman Half-Day', description: 'Four hours of skilled carpentry/handyman work. Knock out your whole punch list.', price: 290, fixedPrice: true, durationMinutes: 240, aiTags: ['handyman', 'repairs', 'punch list']),
      Service(id: 'svc-16', providerUserId: 'prov-8', categoryId: 'cat-appliance', subcategoryId: 'sub-washer', title: 'Washer/Dryer Repair', description: 'Diagnosis and repair of all major brands. \$39 diagnostic fee waived with repair.', price: 85, durationMinutes: 90, aiTags: ['washer', 'dryer', 'not spinning', 'leaking']),
      Service(id: 'svc-17', providerUserId: 'comp-1', categoryId: 'cat-electrical', title: 'Commercial Electrical Fit-out', description: 'Office and retail electrical build-outs by a licensed crew. Plans, permits and inspections handled.', price: 125, instantBooking: false, durationMinutes: 480, aiTags: ['commercial', 'office', 'build out']),
      Service(id: 'svc-18', providerUserId: 'comp-2', categoryId: 'cat-cleaning', title: 'Recurring Office Cleaning', description: 'Nightly or weekly office cleaning with QA checklists and a dedicated crew lead.', price: 50, durationMinutes: 120, aiTags: ['office', 'recurring', 'janitorial']),
      Service(id: 'svc-19', providerUserId: 'prov-3', categoryId: 'cat-engineering', subcategoryId: 'sub-structural', title: 'Pre-purchase HVAC/Mechanical Inspection', description: 'Engineer-written inspection report on HVAC, ductwork and mechanical systems before you buy.', price: 350, fixedPrice: true, instantBooking: false, durationMinutes: 180, aiTags: ['inspection', 'report', 'home purchase']),
      Service(id: 'svc-20', providerUserId: 'prov-6', categoryId: 'cat-painting', title: 'Cabinet Refinishing', description: 'Factory-smooth sprayed finish on kitchen cabinets. Doors finished off-site in a dust-free booth.', price: 1900, fixedPrice: true, instantBooking: false, durationMinutes: 480, aiTags: ['cabinets', 'kitchen', 'refinish']),
    ]);

    // ---------------- Availability ----------------
    var arId = 1;
    for (final p in ['prov-1', 'prov-2', 'prov-3', 'prov-4', 'prov-5', 'prov-6', 'prov-7', 'prov-8', 'comp-1', 'comp-2']) {
      for (var d = 1; d <= 6; d++) {
        db.availabilityRules.add(AvailabilityRule(
          id: 'avail-${arId++}', providerUserId: p, weekday: d,
          startHour: d == 6 ? 9 : 8, endHour: d == 6 ? 14 : 18,
          enabled: d != 6 || p != 'prov-3',
        ));
      }
    }
    db.blackoutDates.addAll([
      BlackoutDate(id: 'bo-1', providerUserId: 'prov-1', date: ahead(d: 6), reason: 'Trade certification course'),
      BlackoutDate(id: 'bo-2', providerUserId: 'prov-4', date: ahead(d: 3), reason: 'Personal day'),
    ]);

    // ---------------- Portfolios ----------------
    db.portfolios.addAll([
      Portfolio(id: 'pf-1', providerUserId: 'prov-1', title: 'Recent plumbing projects', description: 'A selection of repipes, heater installs and leak repairs.'),
      Portfolio(id: 'pf-2', providerUserId: 'prov-2', title: 'EV charger & panel work', description: 'Clean installs, labeled panels, happy inspectors.'),
      Portfolio(id: 'pf-3', providerUserId: 'prov-4', title: 'Before & after transformations'),
      Portfolio(id: 'pf-4', providerUserId: 'prov-7', title: 'Custom carpentry showcase'),
      Portfolio(id: 'pf-5', providerUserId: 'comp-1', title: 'Commercial projects'),
      Portfolio(id: 'pf-6', providerUserId: 'prov-6', title: 'Painting portfolio'),
    ]);

    var pmId = 1;
    void media(String pf, int seed, String caption, {bool ba = false, List<String> tags = const []}) {
      db.portfolioMedia.add(PortfolioMedia(
        id: 'pm-${pmId++}', portfolioId: pf, type: MediaType.image,
        url: 'https://picsum.photos/seed/expertpro$seed/640/420',
        caption: caption, isBeforeAfter: ba, aiTags: tags,
      ));
    }

    media('pf-1', 11, 'Tankless heater install — Travis Heights', tags: ['water heater', 'install']);
    media('pf-1', 12, 'Full copper repipe, 1950s bungalow', tags: ['repipe', 'copper']);
    media('pf-1', 13, 'Slab leak located and repaired', ba: true, tags: ['leak', 'slab']);
    media('pf-2', 21, 'Tesla Wall Connector, garage install', tags: ['ev charger', 'tesla']);
    media('pf-2', 22, '200A panel upgrade with surge protection', tags: ['panel', 'surge']);
    media('pf-3', 31, 'Move-out kitchen — before/after', ba: true, tags: ['kitchen', 'deep clean']);
    media('pf-3', 32, 'Office break room deep clean', tags: ['office']);
    media('pf-4', 41, 'Floor-to-ceiling oak built-ins', tags: ['built-in', 'oak']);
    media('pf-4', 42, 'Cedar deck with hidden fasteners', tags: ['deck', 'cedar']);
    media('pf-5', 51, 'Retail fit-out, 4,000 sq ft', tags: ['commercial', 'retail']);
    media('pf-6', 61, 'Cabinet refinish — navy lowers', ba: true, tags: ['cabinets', 'paint']);
    media('pf-6', 62, 'Living room accent wall', tags: ['accent wall']);

    // ---------------- Bookings ----------------
    db.bookings.addAll([
      Booking(
        id: 'bk-1', customerUserId: 'cust-1', providerUserId: 'prov-1', serviceId: 'svc-3',
        type: BookingType.instant, status: BookingStatus.completed,
        scheduledAt: ago(d: 21), addressText: '742 Maple Ave, Austin, TX 78701',
        description: 'Kitchen sink draining very slowly, gurgling sound.',
        notes: 'Gate code 4421. Dog is friendly.', price: 149, fee: 14.9,
        createdAt: ago(d: 23), updatedAt: ago(d: 21),
        aiSummary: 'Slow kitchen drain with gurgling — likely partial clog in branch line; hydro-jet recommended.',
      ),
      Booking(
        id: 'bk-2', customerUserId: 'cust-1', providerUserId: 'prov-4', serviceId: 'svc-9',
        type: BookingType.instant, status: BookingStatus.confirmed,
        scheduledAt: ahead(d: 2, h: 3), addressText: '742 Maple Ave, Austin, TX 78701',
        description: 'Deep clean before in-laws visit. Focus on kitchen and bathrooms.',
        price: 280, fee: 28, createdAt: ago(d: 1), updatedAt: ago(d: 1),
        aiSummary: 'Pre-guest deep clean of 3bd/2ba; priority on kitchen and both bathrooms.',
      ),
      Booking(
        id: 'bk-3', customerUserId: 'cust-2', providerUserId: 'prov-5', serviceId: 'svc-11',
        type: BookingType.instant, status: BookingStatus.inProgress,
        scheduledAt: ago(h: 2), addressText: '18 Birchwood Ln, Austin, TX 78745',
        description: 'WiFi dead zones upstairs, video calls dropping in home office.',
        price: 250, fee: 25, createdAt: ago(d: 3), updatedAt: ago(h: 2),
        aiSummary: 'Coverage gaps on second floor affecting WFH video calls; mesh survey and 3-node install planned.',
      ),
      Booking(
        id: 'bk-4', customerUserId: 'cust-3', providerUserId: 'prov-2', serviceId: 'svc-4',
        type: BookingType.quote, status: BookingStatus.quoted,
        scheduledAt: ahead(d: 7), addressText: '2204 Rio Grande St, Austin, TX 78705',
        description: 'Need Level 2 charger for new Ioniq 5. Panel is in the garage, about 10 ft from desired charger spot.',
        attachmentNames: ['garage_panel.jpg', 'parking_spot.jpg'],
        price: 690, fee: 69, createdAt: ago(d: 2), updatedAt: ago(d: 1),
        aiSummary: 'EV charger install for Hyundai Ioniq 5; short 10 ft run from garage panel — straightforward job.',
      ),
      Booking(
        id: 'bk-5', customerUserId: 'cust-3', providerUserId: 'prov-3', serviceId: 'svc-7',
        type: BookingType.instant, status: BookingStatus.completed,
        scheduledAt: ago(d: 40), addressText: '2204 Rio Grande St, Austin, TX 78705',
        description: 'AC blowing warm air, outside unit makes clicking noise.',
        price: 120, fee: 12, createdAt: ago(d: 42), updatedAt: ago(d: 40),
        aiSummary: 'Warm air + clicking condenser — classic failed capacitor symptoms; replaced on site.',
      ),
      Booking(
        id: 'bk-6', customerUserId: 'cust-4', providerUserId: 'prov-7', serviceId: 'svc-14',
        type: BookingType.quote, status: BookingStatus.pendingQuote,
        scheduledAt: ahead(d: 10), addressText: '901 Oakcrest Dr, Round Rock, TX 78664',
        description: 'Want built-in bookshelves around the fireplace, roughly 12 ft wide wall, 9 ft ceilings. Paint-grade is fine.',
        attachmentNames: ['fireplace_wall.jpg'],
        price: 0, createdAt: ago(h: 5), updatedAt: ago(h: 5),
        aiSummary: 'Custom paint-grade built-ins flanking a fireplace on a 12 ft wall with 9 ft ceilings.',
      ),
      Booking(
        id: 'bk-7', customerUserId: 'cust-2', providerUserId: 'prov-8', serviceId: 'svc-16',
        type: BookingType.instant, status: BookingStatus.cancelled,
        scheduledAt: ago(d: 8), addressText: '18 Birchwood Ln, Austin, TX 78745',
        description: 'Dryer not heating.', price: 85, fee: 8.5,
        createdAt: ago(d: 10), updatedAt: ago(d: 9),
        cancellationReason: 'Customer resolved issue (lint duct was blocked).',
      ),
      Booking(
        id: 'bk-8', customerUserId: 'cust-1', providerUserId: 'prov-2', serviceId: 'svc-6',
        type: BookingType.instant, status: BookingStatus.completed,
        scheduledAt: ago(d: 60), addressText: '742 Maple Ave, Austin, TX 78701',
        description: 'Six recessed lights in living room with dimmer.',
        price: 590, fee: 59, createdAt: ago(d: 63), updatedAt: ago(d: 60),
      ),
      Booking(
        id: 'bk-9', customerUserId: 'cust-4', providerUserId: 'comp-2', serviceId: 'svc-18',
        type: BookingType.instant, status: BookingStatus.disputed,
        scheduledAt: ago(d: 5), addressText: '901 Oakcrest Dr, Round Rock, TX 78664',
        description: 'One-time office clean for home office suite.',
        price: 150, fee: 15, createdAt: ago(d: 7), updatedAt: ago(d: 4),
      ),
      Booking(
        id: 'bk-10', customerUserId: 'cust-3', providerUserId: 'prov-6', serviceId: 'svc-13',
        type: BookingType.quote, status: BookingStatus.pendingConfirmation,
        scheduledAt: ahead(d: 4), addressText: '2204 Rio Grande St, Austin, TX 78705',
        description: 'Paint two bedrooms, light gray, ceilings included.',
        price: 840, fee: 84, createdAt: ago(d: 3), updatedAt: ago(h: 20),
        aiSummary: 'Two-bedroom repaint incl. ceilings in light gray; quote accepted, awaiting provider confirmation.',
      ),
    ]);

    db.bookingMessages.addAll([
      BookingMessage(id: 'bm-1', bookingId: 'bk-1', text: 'Booking created', at: ago(d: 23)),
      BookingMessage(id: 'bm-2', bookingId: 'bk-1', text: 'Provider confirmed', at: ago(d: 22), byUserId: 'prov-1'),
      BookingMessage(id: 'bm-3', bookingId: 'bk-1', text: 'Job completed — drain cleared and camera-verified', at: ago(d: 21), byUserId: 'prov-1'),
      BookingMessage(id: 'bm-4', bookingId: 'bk-3', text: 'Provider en route', at: ago(h: 3), byUserId: 'prov-5'),
      BookingMessage(id: 'bm-5', bookingId: 'bk-3', text: 'Work started', at: ago(h: 2), byUserId: 'prov-5'),
      BookingMessage(id: 'bm-6', bookingId: 'bk-4', text: 'Quote sent: \$690', at: ago(d: 1), byUserId: 'prov-2'),
      BookingMessage(id: 'bm-7', bookingId: 'bk-9', text: 'Dispute opened by customer', at: ago(d: 4), byUserId: 'cust-4'),
    ]);

    // ---------------- Quotes ----------------
    db.quotes.addAll([
      Quote(
        id: 'qt-1', bookingId: 'bk-4', providerUserId: 'prov-2', customerUserId: 'cust-3',
        status: QuoteStatus.sent, amount: 690,
        scopeOfWork: 'Install customer-supplied Level 2 charger. New 50A breaker, ~10 ft conduit run from garage panel, permit and inspection included.',
        estimatedDuration: 'Half day', createdAt: ago(d: 1), aiAssisted: true,
      ),
      Quote(
        id: 'qt-2', bookingId: 'bk-6', providerUserId: 'prov-7', customerUserId: 'cust-4',
        status: QuoteStatus.requested, amount: 0,
        scopeOfWork: '', createdAt: ago(h: 5),
      ),
      Quote(
        id: 'qt-3', bookingId: 'bk-10', providerUserId: 'prov-6', customerUserId: 'cust-3',
        status: QuoteStatus.accepted, amount: 840,
        scopeOfWork: 'Two bedrooms (~12x12), walls + ceilings, two coats Sherwin-Williams Repose Gray. Full prep, furniture protection, clean-up.',
        estimatedDuration: '2 days', createdAt: ago(d: 3), respondedAt: ago(h: 20), aiAssisted: true,
      ),
    ]);

    // ---------------- Payments & payouts ----------------
    db.payments.addAll([
      Payment(id: 'pay-1', bookingId: 'bk-1', customerUserId: 'cust-1', providerUserId: 'prov-1', amount: 149, fee: 14.9, status: PaymentStatus.released, method: PaymentMethod.card, createdAt: ago(d: 21)),
      Payment(id: 'pay-2', bookingId: 'bk-2', customerUserId: 'cust-1', providerUserId: 'prov-4', amount: 280, fee: 28, status: PaymentStatus.held, method: PaymentMethod.applePay, createdAt: ago(d: 1)),
      Payment(id: 'pay-3', bookingId: 'bk-3', customerUserId: 'cust-2', providerUserId: 'prov-5', amount: 250, fee: 25, status: PaymentStatus.held, method: PaymentMethod.card, createdAt: ago(d: 3), promoCode: 'WELCOME10', discount: 25),
      Payment(id: 'pay-4', bookingId: 'bk-5', customerUserId: 'cust-3', providerUserId: 'prov-3', amount: 120, fee: 12, status: PaymentStatus.released, method: PaymentMethod.googlePay, createdAt: ago(d: 40)),
      Payment(id: 'pay-5', bookingId: 'bk-7', customerUserId: 'cust-2', providerUserId: 'prov-8', amount: 85, fee: 8.5, status: PaymentStatus.refunded, method: PaymentMethod.card, createdAt: ago(d: 10)),
      Payment(id: 'pay-6', bookingId: 'bk-8', customerUserId: 'cust-1', providerUserId: 'prov-2', amount: 590, fee: 59, status: PaymentStatus.released, method: PaymentMethod.card, createdAt: ago(d: 60)),
      Payment(id: 'pay-7', bookingId: 'bk-9', customerUserId: 'cust-4', providerUserId: 'comp-2', amount: 150, fee: 15, status: PaymentStatus.held, method: PaymentMethod.paypal, createdAt: ago(d: 7)),
    ]);

    db.payouts.addAll([
      Payout(id: 'po-1', providerUserId: 'prov-1', amount: 134.1, status: PayoutStatus.paid, createdAt: ago(d: 18), paymentIds: ['pay-1']),
      Payout(id: 'po-2', providerUserId: 'prov-3', amount: 108, status: PayoutStatus.paid, createdAt: ago(d: 37), paymentIds: ['pay-4']),
      Payout(id: 'po-3', providerUserId: 'prov-2', amount: 531, status: PayoutStatus.paid, createdAt: ago(d: 56), paymentIds: ['pay-6']),
      Payout(id: 'po-4', providerUserId: 'prov-5', amount: 225, status: PayoutStatus.pending, createdAt: ago(h: 1), paymentIds: ['pay-3']),
    ]);

    // ---------------- Reviews ----------------
    db.reviews.addAll([
      Review(
        id: 'rv-1', bookingId: 'bk-1', authorUserId: 'cust-1', targetUserId: 'prov-1',
        quality: 5, punctuality: 5, communication: 5, professionalism: 5, value: 4.5,
        comment: 'Carlos showed up exactly on time, cleared the drain in 40 minutes and showed me the camera footage after. Left the kitchen spotless. Will absolutely book again.',
        createdAt: ago(d: 20), providerReply: 'Thanks Maria! Happy to help anytime.',
      ),
      Review(
        id: 'rv-2', bookingId: 'bk-5', authorUserId: 'cust-3', targetUserId: 'prov-3',
        quality: 5, punctuality: 4.5, communication: 5, professionalism: 5, value: 5,
        comment: 'Omar diagnosed the capacitor issue in minutes and explained everything clearly. Honest pricing — he could have upsold me and didn’t.',
        createdAt: ago(d: 39),
      ),
      Review(
        id: 'rv-3', bookingId: 'bk-8', authorUserId: 'cust-1', targetUserId: 'prov-2',
        quality: 5, punctuality: 4, communication: 4.5, professionalism: 5, value: 4,
        comment: 'Lights look fantastic and the dimmer works perfectly. Arrived a bit late but communicated ahead of time.',
        createdAt: ago(d: 58),
      ),
      Review(
        id: 'rv-4', bookingId: 'bk-1', authorUserId: 'prov-1', targetUserId: 'cust-1',
        quality: 5, punctuality: 5, communication: 5, professionalism: 5, value: 5,
        comment: 'Great customer — clear description, easy access, prompt payment.',
        createdAt: ago(d: 20),
      ),
      Review(
        id: 'rv-5', bookingId: 'bk-9', authorUserId: 'cust-4', targetUserId: 'comp-2',
        quality: 2, punctuality: 3, communication: 2, professionalism: 3, value: 2,
        comment: 'Crew rushed the job and this is a SCAM company, total garbage people!!',
        createdAt: ago(d: 4), flagged: true,
        aiModerationNote: 'Flagged: abusive language ("garbage people") and unverified scam accusation. Recommend human review before publishing.',
      ),
    ]);

    // ---------------- Favorites & saved searches ----------------
    db.favorites.addAll([
      Favorite(id: 'fav-1', customerUserId: 'cust-1', providerUserId: 'prov-1', createdAt: ago(d: 20)),
      Favorite(id: 'fav-2', customerUserId: 'cust-1', providerUserId: 'prov-4', createdAt: ago(d: 15)),
      Favorite(id: 'fav-3', customerUserId: 'cust-2', providerUserId: 'prov-5', createdAt: ago(d: 2)),
      Favorite(id: 'fav-4', customerUserId: 'cust-3', providerUserId: 'prov-3', createdAt: ago(d: 38)),
    ]);
    db.savedSearches.addAll([
      SavedSearch(id: 'ss-1', customerUserId: 'cust-1', query: 'water heater replacement', categoryId: 'cat-plumbing', createdAt: ago(d: 12)),
      SavedSearch(id: 'ss-2', customerUserId: 'cust-3', query: 'ev charger', categoryId: 'cat-electrical', createdAt: ago(d: 2)),
    ]);

    // ---------------- Chats ----------------
    db.chatThreads.addAll([
      ChatThread(id: 'ct-1', customerUserId: 'cust-1', providerUserId: 'prov-4', bookingId: 'bk-2', lastMessageAt: ago(h: 4), lastMessagePreview: 'Perfect, see you Thursday at 10!'),
      ChatThread(id: 'ct-2', customerUserId: 'cust-3', providerUserId: 'prov-2', bookingId: 'bk-4', lastMessageAt: ago(h: 20), lastMessagePreview: 'Quote sent — let me know if you have questions.'),
      ChatThread(id: 'ct-3', customerUserId: 'cust-2', providerUserId: 'prov-5', bookingId: 'bk-3', lastMessageAt: ago(h: 1), lastMessagePreview: 'Upstairs nodes are live, testing speeds now.'),
      ChatThread(id: 'ct-4', customerUserId: 'cust-4', providerUserId: 'prov-7', bookingId: 'bk-6', lastMessageAt: ago(h: 3), lastMessagePreview: 'Could you send a photo of the fireplace wall?'),
    ]);

    db.chatMessages.addAll([
      ChatMessage(id: 'cm-1', threadId: 'ct-1', senderUserId: 'cust-1', text: 'Hi Sofía! For Thursday, could you focus extra on the oven? It needs love.', at: ago(h: 5), read: true),
      ChatMessage(id: 'cm-2', threadId: 'ct-1', senderUserId: 'prov-4', text: 'Absolutely! I’ll bring the degreaser kit. Anything else to prioritize?', at: ago(h: 4, ), read: true),
      ChatMessage(id: 'cm-3', threadId: 'ct-1', senderUserId: 'cust-1', text: 'Perfect, see you Thursday at 10!', at: ago(h: 4), read: true),
      ChatMessage(id: 'cm-4', threadId: 'ct-2', senderUserId: 'prov-2', text: 'Thanks for the photos — panel has plenty of capacity. Quote sent — let me know if you have questions.', at: ago(h: 20), read: false),
      ChatMessage(id: 'cm-5', threadId: 'ct-3', senderUserId: 'prov-5', text: 'Upstairs nodes are live, testing speeds now.', at: ago(h: 1), read: false),
      ChatMessage(id: 'cm-6', threadId: 'ct-4', senderUserId: 'prov-7', text: 'Could you send a photo of the fireplace wall?', at: ago(h: 3), read: false),
    ]);

    // ---------------- Notifications ----------------
    db.notifications.addAll([
      AppNotification(id: 'nt-1', userId: 'cust-1', kind: NotificationKind.reminder, title: 'Upcoming booking', body: 'Deep Cleaning with Sofía Delgado in 2 days at your Home address.', at: ago(h: 2), routeTarget: '/bookings/bk-2'),
      AppNotification(id: 'nt-2', userId: 'cust-1', kind: NotificationKind.ai, title: 'AI summary of your week', body: '1 upcoming cleaning, 1 saved search has 2 new matching providers (water heater replacement).', at: ago(h: 6)),
      AppNotification(id: 'nt-3', userId: 'cust-3', kind: NotificationKind.booking, title: 'Quote received', body: 'Dana Whitfield sent a \$690 quote for your EV charger install.', at: ago(d: 1), routeTarget: '/bookings/bk-4'),
      AppNotification(id: 'nt-4', userId: 'cust-2', kind: NotificationKind.message, title: 'New message from Ken', body: 'Upstairs nodes are live, testing speeds now.', at: ago(h: 1), routeTarget: '/chat/ct-3'),
      AppNotification(id: 'nt-5', userId: 'prov-1', kind: NotificationKind.payment, title: 'Payout sent', body: '\$134.10 payout is on the way to your bank.', at: ago(d: 18)),
      AppNotification(id: 'nt-6', userId: 'prov-7', kind: NotificationKind.booking, title: 'New quote request', body: 'Lucas Mendoza requested a quote: custom built-in bookshelves.', at: ago(h: 5), routeTarget: '/bookings/bk-6'),
      AppNotification(id: 'nt-7', userId: 'prov-4', kind: NotificationKind.reminder, title: 'Job in 2 days', body: 'Deep Cleaning for Maria González — Thursday 10:00 AM.', at: ago(h: 3)),
      AppNotification(id: 'nt-8', userId: 'comp-2', kind: NotificationKind.system, title: 'Dispute opened', body: 'A customer opened a dispute on booking bk-9. Respond within 48h.', at: ago(d: 4), routeTarget: '/support'),
      AppNotification(id: 'nt-9', userId: 'admin-1', kind: NotificationKind.system, title: 'Review flagged by AI', body: 'A review on SparklePro Cleaning was auto-flagged for abusive content.', at: ago(d: 4)),
      AppNotification(id: 'nt-10', userId: 'admin-1', kind: NotificationKind.system, title: 'Verification pending', body: 'Lena Petrova submitted verification documents 3 days ago.', at: ago(d: 3)),
    ]);

    // ---------------- Disputes, tickets, verification ----------------
    db.disputes.add(Dispute(
      id: 'dp-1', bookingId: 'bk-9', openedByUserId: 'cust-4',
      status: DisputeStatus.underReview,
      reason: 'Crew left after 45 minutes; checklist items (windows, baseboards) not done. Requesting 50% refund.',
      createdAt: ago(d: 4),
    ));

    db.supportTickets.addAll([
      SupportTicket(id: 'tk-1', userId: 'cust-2', subject: 'Refund timeline', body: 'My dryer repair booking was cancelled and refunded — when will the money reach my card?', status: TicketStatus.resolved, createdAt: ago(d: 9), agentReply: 'Refunds take 3–5 business days. Yours was issued on the cancellation date.'),
      SupportTicket(id: 'tk-2', userId: 'prov-8', subject: 'Verification documents', body: 'What documents do I need to get the verified badge?', status: TicketStatus.open, createdAt: ago(d: 1)),
    ]);

    db.verificationRequests.addAll([
      VerificationRequest(id: 'vr-1', providerUserId: 'prov-6', submittedAt: ago(d: 3), documentsNote: 'Driver license + insurance certificate uploaded'),
      VerificationRequest(id: 'vr-2', providerUserId: 'prov-8', submittedAt: ago(h: 6), documentsNote: 'EPA 608 certificate uploaded, license pending'),
    ]);

    // ---------------- Featured & promos ----------------
    db.featuredListings.addAll([
      FeaturedListing(id: 'fl-1', providerUserId: 'prov-1', startsAt: ago(d: 10), endsAt: ahead(d: 20), placement: 'home_hero'),
      FeaturedListing(id: 'fl-2', providerUserId: 'prov-2', startsAt: ago(d: 5), endsAt: ahead(d: 25), placement: 'search_boost'),
      FeaturedListing(id: 'fl-3', providerUserId: 'comp-1', startsAt: ago(d: 2), endsAt: ahead(d: 28), placement: 'category_top'),
    ]);

    db.promoCodes.addAll([
      PromoCode(id: 'pc-1', code: 'WELCOME10', percentOff: 10, expiresAt: ahead(d: 90)),
      PromoCode(id: 'pc-2', code: 'SPRING15', percentOff: 15, expiresAt: ahead(d: 30)),
      PromoCode(id: 'pc-3', code: 'EXPIRED5', percentOff: 5, expiresAt: ago(d: 10), active: false),
    ]);

    // ---------------- AI seeds ----------------
    db.aiSuggestions.addAll([
      AiSuggestion(id: 'ais-1', userId: 'prov-6', kind: AiSuggestionKind.profileImprovement, title: 'Add certifications to boost trust', body: 'Profiles with at least one certification get 2.3x more bookings. Add your painting trade credentials or insurance details.', at: ago(d: 2), confidence: 0.86),
      AiSuggestion(id: 'ais-2', userId: 'prov-8', kind: AiSuggestionKind.pricing, title: 'Your callout fee may be losing leads', body: 'Similar appliance techs in Austin average a \$29 callout fee (yours is \$39). Lowering it could lift conversion ~12%.', at: ago(d: 1), confidence: 0.74),
      AiSuggestion(id: 'ais-3', userId: 'cust-1', kind: AiSuggestionKind.providerMatch, title: 'Matches for "water heater replacement"', body: 'Carlos Rivera (4.9★, tankless specialist) and VoltEdge Electrical both serve your area and have availability this week.', at: ago(h: 6), confidence: 0.91),
      AiSuggestion(id: 'ais-4', userId: 'prov-7', kind: AiSuggestionKind.quoteDraft, title: 'Draft quote ready for built-ins request', body: 'Based on 12 ft wall, 9 ft ceilings, paint-grade: est. \$2,600–\$3,400 materials+labor, 3–4 days. Tap to review and edit.', at: ago(h: 4), confidence: 0.78, targetId: 'bk-6'),
      AiSuggestion(id: 'ais-5', userId: 'admin-1', kind: AiSuggestionKind.riskSignal, title: 'Elevated cancellation risk', body: 'Provider Mike O’Brien has a rising reschedule rate (3 in 14 days). Consider a soft check-in.', at: ago(d: 1), confidence: 0.65),
    ]);

    db.aiActivityLogs.addAll([
      AiActivityLog(id: 'ail-1', feature: 'semantic_search', userId: 'cust-2', input: 'my internet keeps dropping upstairs', output: 'Matched category IT & Networks → WiFi & Networking; top provider Ken Nakamura', at: ago(d: 3)),
      AiActivityLog(id: 'ail-2', feature: 'review_moderation', input: 'review rv-5', output: 'Flagged abusive content, confidence 0.93', at: ago(d: 4)),
      AiActivityLog(id: 'ail-3', feature: 'quote_draft', userId: 'prov-2', input: 'EV charger, 10ft run, garage panel', output: 'Drafted scope + \$690 estimate', at: ago(d: 1)),
      AiActivityLog(id: 'ail-4', feature: 'booking_summary', input: 'bk-6 description', output: 'Generated job summary for provider', at: ago(h: 5)),
    ]);

    final session = AiAssistantSession(id: 'aas-1', userId: 'cust-1', startedAt: ago(d: 12));
    session.turns.addAll([
      AiAssistantTurn(fromUser: true, text: 'There’s a water stain growing on my ceiling under the upstairs bathroom', at: ago(d: 12)),
      AiAssistantTurn(
        fromUser: false,
        text: 'A spreading ceiling stain under a bathroom usually means a plumbing leak — often a failed wax ring, supply line, or shower pan. This can worsen quickly, so I’d treat it as urgent. I recommend a plumber with leak-detection experience. Carlos Rivera (4.9★, leak specialist, ~12 min response time) serves your area and offers same-day visits.',
        at: ago(d: 12),
        suggestedProviderIds: ['prov-1'],
        suggestedCategoryId: 'cat-plumbing',
      ),
    ]);
    db.aiAssistantSessions.add(session);

    // ---------------- Admin actions ----------------
    db.adminActions.addAll([
      AdminAction(id: 'aa-1', adminUserId: 'admin-1', action: 'approved_verification', targetType: 'provider', targetId: 'prov-5', at: ago(d: 30)),
      AdminAction(id: 'aa-2', adminUserId: 'admin-1', action: 'featured_listing_created', targetType: 'provider', targetId: 'prov-1', at: ago(d: 10)),
      AdminAction(id: 'aa-3', adminUserId: 'admin-1', action: 'review_hidden_pending_review', targetType: 'review', targetId: 'rv-5', at: ago(d: 4)),
    ]);
  }
}
