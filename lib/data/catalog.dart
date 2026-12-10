import '../models/car.dart';

/// Brand → model → variants, for the Sell form and filters.
///
/// Popular Indian-market models only; anything missing can still be typed
/// in by hand ("Other"). An empty variant list means the model has no named
/// variants (storage and the like are picked separately).
const catalog = <ListingType, Map<String, Map<String, List<String>>>>{
  ListingType.car: {
    'Maruti Suzuki': {
      'Alto K10': ['STD', 'LXI', 'VXI', 'VXI+'],
      'Wagon R': ['LXI', 'VXI', 'ZXI', 'ZXI+'],
      'Swift': ['LXI', 'VXI', 'ZXI', 'ZXI+'],
      'Dzire': ['LXI', 'VXI', 'ZXI', 'ZXI+'],
      'Baleno': ['Sigma', 'Delta', 'Zeta', 'Alpha'],
      'Fronx': ['Sigma', 'Delta', 'Zeta', 'Alpha'],
      'Brezza': ['LXI', 'VXI', 'ZXI', 'ZXI+'],
      'Ertiga': ['LXI', 'VXI', 'ZXI', 'ZXI+', 'ZXI CNG'],
      'Grand Vitara': ['Sigma', 'Delta', 'Zeta', 'Alpha'],
    },
    'Hyundai': {
      'Grand i10 Nios': ['Era', 'Magna', 'Sportz', 'Asta'],
      'i20': ['Era', 'Magna', 'Sportz', 'Asta', 'Asta (O)'],
      'Exter': ['EX', 'S', 'SX', 'SX (O)'],
      'Venue': ['E', 'S', 'SX', 'SX (O)'],
      'Verna': ['EX', 'S', 'SX', 'SX (O)'],
      'Creta': ['E', 'EX', 'S', 'SX', 'SX (O)', 'SX 1.5 Diesel'],
      'Alcazar': ['Prestige', 'Platinum', 'Signature'],
    },
    'Tata': {
      'Tiago': ['XE', 'XM', 'XT', 'XZ+'],
      'Altroz': ['XE', 'XM', 'XT', 'XZ', 'XZ+'],
      'Punch': ['Pure', 'Adventure', 'Accomplished', 'Creative'],
      'Nexon': ['Smart', 'Pure', 'Creative', 'Fearless', 'XZ+'],
      'Nexon EV': ['Prime', 'Max', 'Creative', 'Fearless', 'Empowered'],
      'Harrier': ['Smart', 'Pure', 'Adventure', 'Fearless'],
      'Safari': ['Smart', 'Pure', 'Adventure', 'Accomplished'],
    },
    'Mahindra': {
      'Bolero': ['B4', 'B6', 'B6 (O)'],
      'Thar': ['AX', 'LX'],
      'XUV 3XO': ['MX1', 'MX2', 'AX5', 'AX7'],
      'Scorpio-N': ['Z2', 'Z4', 'Z6', 'Z8', 'Z8 L'],
      'XUV700': ['MX', 'AX3', 'AX5', 'AX7', 'AX7 L'],
    },
    'Honda': {
      'Amaze': ['E', 'S', 'S Diesel', 'VX'],
      'City': ['SV', 'V', 'V CVT', 'VX', 'ZX'],
      'City Hybrid': ['V', 'ZX'],
      'Elevate': ['SV', 'V', 'VX', 'ZX'],
    },
    'Toyota': {
      'Glanza': ['E', 'S', 'G', 'V'],
      'Urban Cruiser Hyryder': ['E', 'S', 'G', 'V'],
      'Innova Crysta': ['2.4 GX', '2.4 VX', '2.4 ZX'],
      'Innova Hycross': ['G', 'GX', 'VX', 'ZX'],
      'Fortuner': ['4x2 MT', '4x2 AT', '4x4 AT', 'Legender'],
    },
    'Kia': {
      'Sonet': ['HTE', 'HTK', 'HTX', 'GTX+'],
      'Seltos': ['HTE', 'HTK', 'HTX', 'GTX+'],
      'Carens': ['Premium', 'Prestige', 'Luxury'],
      'Carnival': ['Limousine'],
    },
    'MG': {
      'Comet EV': ['Executive', 'Excite', 'Exclusive'],
      'Astor': ['Style', 'Shine', 'Select', 'Sharp'],
      'Hector': ['Style', 'Shine', 'Smart', 'Sharp', 'Sharp Hybrid'],
      'ZS EV': ['Executive', 'Excite', 'Exclusive'],
    },
    'Renault': {
      'Kwid': ['RXE', 'RXL', 'RXT', 'Climber'],
      'Triber': ['RXE', 'RXL', 'RXT', 'RXZ'],
      'Kiger': ['RXE', 'RXL', 'RXT', 'RXZ'],
    },
    'Volkswagen': {
      'Polo': ['Trendline', 'Comfortline', 'Highline', 'GT'],
      'Virtus': ['Comfortline', 'Highline', 'Topline', 'GT'],
      'Taigun': ['Comfortline', 'Highline', 'Topline', 'GT'],
    },
    'Skoda': {
      'Kylaq': ['Classic', 'Signature', 'Prestige'],
      'Slavia': ['Active', 'Ambition', 'Style'],
      'Kushaq': ['Active', 'Ambition', 'Style', 'Monte Carlo'],
      'Octavia': ['Style', 'L&K'],
    },
    'Ford': {
      'Figo': ['Ambiente', 'Trend', 'Titanium'],
      'EcoSport': ['Ambiente', 'Trend', 'Titanium', 'Titanium+'],
      'Endeavour': ['Titanium', 'Titanium+'],
    },
    'Nissan': {
      'Magnite': ['XE', 'XL', 'XV', 'XV Premium'],
      'Sunny': ['XE', 'XL', 'XV'],
      'Kicks': ['XL', 'XV', 'XV Premium'],
    },
    'BMW': {
      '3 Series': ['320d Luxury Line', '330Li M Sport'],
      '5 Series': ['520d M Sport', '530Li M Sport'],
      'X1': ['sDrive18i', 'sDrive18d'],
      'X5': ['xDrive30d', 'xDrive40i'],
    },
    'Mercedes-Benz': {
      'C-Class': ['C200', 'C220d', 'C300d'],
      'E-Class': ['E200', 'E220d', 'E350d'],
      'GLA': ['200', '220d 4MATIC'],
      'GLC': ['220d 4MATIC', '300 4MATIC'],
    },
    'Audi': {
      'A4': ['Premium', 'Premium Plus', 'Technology'],
      'A6': ['Premium Plus', 'Technology'],
      'Q3': ['Premium', 'Premium Plus', 'Technology'],
      'Q5': ['Premium Plus', 'Technology'],
    },
  },
  ListingType.bike: {
    'Royal Enfield': {
      'Hunter 350': ['Retro', 'Metro', 'Rebel'],
      'Bullet 350': ['Military', 'Standard', 'Black Gold'],
      'Classic 350': [
        'Single Channel ABS',
        'Dual Channel ABS',
        'Redditch',
        'Halcyon',
        'Signals',
        'Dark',
        'Chrome',
      ],
      'Meteor 350': ['Fireball', 'Stellar', 'Supernova'],
      'Himalayan': ['BS6', 'Himalayan 450 Base', 'Himalayan 450 Summit'],
      'Interceptor 650': ['Standard', 'Custom', 'Chrome'],
    },
    'Bajaj': {
      'Platina 110': ['Drum', 'Disc'],
      'Pulsar 150': ['Single Disc', 'Twin Disc'],
      'Pulsar N160': ['Single Disc', 'Dual Disc'],
      'Pulsar NS200': ['Standard', 'ABS'],
      'Dominar 400': ['Standard', 'ABS'],
      'Chetak': ['Urbane', 'Premium'],
    },
    'TVS': {
      'Jupiter': ['Base', 'ZX', 'SmartXonnect'],
      'Ntorq 125': ['Disc', 'Race Edition', 'XT'],
      'Raider 125': ['Drum', 'Disc', 'SmartXonnect'],
      'Apache RTR 160 4V': ['Drum', 'Disc', 'Special Edition'],
      'Apache RTR 200 4V': ['Single Channel ABS', 'Dual Channel ABS'],
      'iQube': ['2.2 kWh', '3.4 kWh', 'ST'],
    },
    'Hero': {
      'HF Deluxe': ['Kick Start', 'Self Start'],
      'Splendor Plus': ['Drum', 'i3S', 'XTEC'],
      'Passion Pro': ['Drum', 'Disc'],
      'Glamour': ['Drum', 'Disc', 'XTEC'],
      'Xpulse 200 4V': ['Standard', 'Pro'],
    },
    'Honda': {
      'Activa 6G': ['Standard', 'DLX', 'Smart'],
      'Shine 125': ['Drum', 'Disc'],
      'SP 125': ['Drum', 'Disc'],
      'Unicorn': ['Standard'],
      'Hornet 2.0': ['Standard'],
      'CB350': ['DLX', 'DLX Pro'],
    },
    'Yamaha': {
      'Fascino 125': ['Drum', 'Disc'],
      'RayZR 125': ['Drum', 'Disc', 'Street Rally'],
      'FZ-S': ['V3 FI', 'V4 FI', 'Dark Knight'],
      'MT-15 V2': ['Standard', 'DLX'],
      'YZF R15 V3': ['Standard', 'ABS'],
      'YZF R15 V4': ['Standard', 'M', 'Racing'],
    },
    'KTM': {
      '200 Duke': ['Standard'],
      '390 Duke': ['Standard'],
      'RC 200': ['Standard'],
      'RC 390': ['Standard'],
      '390 Adventure': ['Standard', 'X'],
    },
    'Suzuki': {
      'Access 125': ['Drum', 'Disc', 'Special Edition'],
      'Burgman Street': ['Standard', 'EX'],
      'Gixxer': ['Standard', 'SF'],
      'V-Strom SX': ['Standard'],
    },
    'Ola Electric': {
      'S1 X': ['2 kWh', '3 kWh', '4 kWh'],
      'S1 Air': ['Standard'],
      'S1 Pro': ['Gen 1', 'Gen 2', 'Gen 3'],
    },
    'Ather': {
      'Rizta': ['S', 'Z'],
      '450S': ['Standard'],
      '450X': ['2.9 kWh', '3.7 kWh'],
    },
    'Kawasaki': {
      'Ninja 300': ['Standard'],
      'Ninja 650': ['Standard'],
      'Z900': ['Standard'],
      'Versys 650': ['Standard'],
    },
    'Jawa': {
      '42': ['Standard', 'Bobber'],
      'Jawa 350': ['Standard'],
      'Perak': ['Standard'],
    },
  },
  ListingType.phone: {
    'Apple': {
      'iPhone 12': [],
      'iPhone 13': ['Standard', 'mini'],
      'iPhone 13 Pro': ['Standard', 'Max'],
      'iPhone 14': ['Standard', 'Plus'],
      'iPhone 14 Pro': ['Standard', 'Max'],
      'iPhone 15': ['Standard', 'Plus'],
      'iPhone 15 Pro': ['Standard', 'Max'],
      'iPhone 16': ['Standard', 'Plus'],
      'iPad (9th gen)': ['Wi-Fi', 'Wi-Fi + Cellular'],
      'iPad Air': ['Wi-Fi', 'Wi-Fi + Cellular'],
    },
    'Samsung': {
      'Galaxy M34': ['5G'],
      'Galaxy A54': ['5G'],
      'Galaxy S21 FE': ['5G', '4G'],
      'Galaxy S22 Ultra': ['5G'],
      'Galaxy S23': ['Standard', 'Plus', 'Ultra'],
      'Galaxy S24': ['Standard', 'Plus', 'Ultra'],
      'Galaxy Z Flip5': [],
    },
    'OnePlus': {
      'Nord CE 3 Lite': ['5G'],
      'Nord 2': ['5G'],
      '9 Pro': ['5G'],
      '11R': ['5G'],
      '12': ['5G'],
    },
    'Xiaomi': {
      'Redmi 12': ['4G', '5G'],
      'Redmi Note 10 Pro': ['Standard', 'Max'],
      'Redmi Note 12 Pro': ['5G', 'Pro+ 5G'],
      'Redmi Note 13 Pro+': ['5G'],
      'Xiaomi 14': [],
    },
    'Google': {
      'Pixel 6a': [],
      'Pixel 7': ['Standard', 'Pro'],
      'Pixel 8': ['Standard', 'Pro'],
      'Pixel 8a': [],
    },
    'Nothing': {
      'Phone (1)': [],
      'Phone (2)': [],
      'Phone (2a)': ['Standard', 'Plus'],
    },
    'Vivo': {
      'Y56': ['5G'],
      'V27': ['Standard', 'Pro'],
      'V29': ['Standard', 'Pro'],
      'X100': ['Standard', 'Pro'],
    },
    'Oppo': {
      'A78': ['5G'],
      'F25 Pro': ['5G'],
      'Reno 10': ['Standard', 'Pro', 'Pro+'],
    },
    'Realme': {
      'Narzo 60': ['Standard', 'Pro'],
      '11 Pro': ['Standard', 'Pro+'],
      'GT 6': [],
    },
    'Motorola': {
      'G84': ['5G'],
      'Edge 40': ['Standard', 'Neo'],
      'Razr 40': ['Standard', 'Ultra'],
    },
  },
  ListingType.electronics: {
    'Apple': {
      'MacBook Air': ['M1', 'M2', 'M3'],
      'MacBook Pro': ['14 inch', '16 inch'],
      'iPad (9th gen)': ['Wi-Fi', 'Wi-Fi + Cellular'],
      'iPad Air': ['Wi-Fi', 'Wi-Fi + Cellular'],
      'Watch Series 7': ['GPS 41 mm', 'GPS 45 mm', 'Cellular'],
      'AirPods Pro': ['1st gen', '2nd gen'],
    },
    'Sony': {
      'PlayStation 5': ['Disc edition', 'Digital edition', 'Slim'],
      'WH-1000XM3': [],
      'WH-1000XM4': [],
      'WH-1000XM5': [],
      'Bravia X80': ['43 inch', '55 inch', '65 inch'],
      'Alpha a7 III': ['Body only', '28-70 mm kit'],
    },
    'Samsung': {
      'Crystal 4K TV': ['43 inch', '55 inch'],
      'Neo QLED TV': ['55 inch', '65 inch'],
      'Galaxy Tab S9': ['Wi-Fi', '5G'],
      'Galaxy Watch 6': ['40 mm', '44 mm'],
      'Galaxy Buds2 Pro': [],
    },
    'LG': {
      'OLED TV': ['C1 55 inch', 'C2 55 inch', 'C3 65 inch'],
      'NanoCell TV': ['43 inch', '55 inch'],
      'Gram 14': ['i5', 'i7'],
    },
    'Dell': {
      'Inspiron 15': ['3520', '5530'],
      'Vostro 3420': [],
      'XPS 13': ['9310', '9350'],
      'Alienware m16': [],
    },
    'HP': {
      'Pavilion 15': ['i5', 'i7', 'Ryzen 5'],
      'Victus 15': ['i5', 'Ryzen 5'],
      'Envy x360': ['13 inch', '15 inch'],
      'Spectre x360': ['14 inch'],
    },
    'Lenovo': {
      'IdeaPad Slim 3': ['i3', 'i5', 'Ryzen 5'],
      'ThinkPad T14': ['Gen 2 AMD', 'Gen 3 Intel'],
      'Legion 5': ['Ryzen 7', 'i7'],
      'Yoga Slim 7': [],
    },
    'Asus': {
      'VivoBook 15': ['i3', 'i5'],
      'Zenbook 14': ['i5', 'i7'],
      'TUF Gaming F15': ['i5', 'i7'],
      'ROG Strix G15': ['Ryzen 7', 'Ryzen 9'],
    },
    'Canon': {
      'EOS 1500D': ['18-55 mm kit', 'Twin lens kit'],
      'EOS 200D': ['Body only', '18-55 mm kit'],
      'EOS R10': ['Body only', '18-45 mm kit'],
      'PowerShot G7 X Mark III': [],
    },
    'Nikon': {
      'D5600': ['Body only', '18-55 mm kit'],
      'D7500': ['Body only', '18-140 mm kit'],
      'Z50': ['16-50 mm kit', 'Twin lens kit'],
      'Z6 II': ['Body only', '24-70 mm kit'],
    },
    'JBL': {
      'Go 3': [],
      'Flip 4': [],
      'Flip 6': [],
      'Charge 5': [],
      'Tune 760NC': [],
    },
    'boAt': {
      'Airdopes 141': [],
      'Rockerz 450': [],
      'Stone 1200': [],
      'Wave Call': [],
    },
    'Nintendo': {
      'Switch': ['Standard', 'OLED', 'Lite'],
    },
    'Microsoft': {
      'Xbox Series S': [],
      'Xbox Series X': [],
      'Surface Pro 9': ['i5', 'i7'],
      'Surface Laptop 5': ['13.5 inch', '15 inch'],
    },
  },
};

/// Models of [brand] in this category (empty when we don't list any).
List<String> modelsFor(ListingType type, String? brand) =>
    brand == null ? const [] : [...?catalog[type]?[brand]?.keys];

/// Named variants of [model] (empty when none are listed).
List<String> variantsFor(ListingType type, String? brand, String model) =>
    brand == null ? const [] : [...?catalog[type]?[brand]?[model.trim()]];
