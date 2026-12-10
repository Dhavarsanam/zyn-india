// Brand logos from Wikimedia Commons, shown in the brand circles.
// Each file is public domain or freely licensed; author and licence are
// listed in Help & Safety › Photo credits. Logos are trademarks of their
// owners and only identify the brand.
// Bundled in assets/logos/: 960 px Commons renders, trimmed to the mark and
// resized to 384 px so they stay sharp on every screen and work offline.

import '../models/car.dart';
import 'stock_photos.dart';

/// Logo for a brand in a category (Honda bikes use the wing).
StockPhoto? brandLogoFor(String name, ListingType type) =>
    brandLogos['$name|${type.name}'] ?? brandLogos[name];

/// Brand name (or "name|type" when a category uses a different mark) → logo.
const brandLogos = <String, StockPhoto>{
  "Maruti Suzuki": StockPhoto(
    "assets/logos/maruti-suzuki.png",
    "Suzuki Motor Corporation",
    "Public domain",
    "https://commons.wikimedia.org/wiki/File:Suzuki_logo_2025_(vertical).svg",
  ),
  "Hyundai": StockPhoto(
    "assets/logos/hyundai.png",
    "TucsonMager79",
    "CC BY-SA 4.0",
    "https://commons.wikimedia.org/wiki/File:Hyundai_symbol.svg",
  ),
  "Tata": StockPhoto(
    "assets/logos/tata.png",
    "Tata Group",
    "Public domain",
    "https://commons.wikimedia.org/wiki/File:Tata_logo.svg",
  ),
  "Mahindra": StockPhoto(
    "assets/logos/mahindra.png",
    "Mahindra &amp; Mahindra Limited",
    "Public domain",
    "https://commons.wikimedia.org/wiki/File:Mahindra_logo.svg",
  ),
  "Honda": StockPhoto(
    "assets/logos/honda.png",
    "Honda Motor Co., Ltd. and its subsidiaries and affiliates.",
    "Public domain",
    "https://commons.wikimedia.org/wiki/File:Honda_auto_logo.svg",
  ),
  "Honda|bike": StockPhoto(
    "assets/logos/honda_bike.png",
    "Honda Motor Co., Ltd.",
    "Public domain",
    "https://commons.wikimedia.org/wiki/File:Honda_Logo.svg",
  ),
  "Toyota": StockPhoto(
    "assets/logos/toyota.png",
    "©2021 Toyota Motor Sales, U.S.A., Inc.",
    "Public domain",
    "https://commons.wikimedia.org/wiki/File:Logo_Toyota.svg",
  ),
  "Kia": StockPhoto(
    "assets/logos/kia.png",
    "Kia Corporation",
    "Public domain",
    "https://commons.wikimedia.org/wiki/File:KIA_logo3.svg",
  ),
  "MG": StockPhoto(
    "assets/logos/mg.png",
    "SAIC Motor",
    "Public domain",
    "https://commons.wikimedia.org/wiki/File:MG_Motor_2021_logo.svg",
  ),
  "Renault": StockPhoto(
    "assets/logos/renault.png",
    "Renault",
    "Public domain",
    "https://commons.wikimedia.org/wiki/File:Renault_2021.svg",
  ),
  "Volkswagen": StockPhoto(
    "assets/logos/volkswagen.png",
    "Volkswagen",
    "Public domain",
    "https://commons.wikimedia.org/wiki/File:Volkswagen_logo_2019.svg",
  ),
  "Skoda": StockPhoto(
    "assets/logos/skoda.png",
    "Rpolarbear17",
    "CC BY 4.0",
    "https://commons.wikimedia.org/wiki/File:Skoda-Auto-Logo-2011-present.svg",
  ),
  "Ford": StockPhoto(
    "assets/logos/ford.png",
    "Ford Motor Company",
    "Public domain",
    "https://commons.wikimedia.org/wiki/File:Ford_logo_flat.svg",
  ),
  "Nissan": StockPhoto(
    "assets/logos/nissan.png",
    "Nissan Motor Corporation",
    "Public domain",
    "https://commons.wikimedia.org/wiki/File:Nissan_2020_logo.svg",
  ),
  "BMW": StockPhoto(
    "assets/logos/bmw.png",
    "BMW",
    "Public domain",
    "https://commons.wikimedia.org/wiki/File:BMW.svg",
  ),
  "Mercedes-Benz": StockPhoto(
    "assets/logos/mercedes-benz.png",
    "Mercedes-Benz Group",
    "Public domain",
    "https://commons.wikimedia.org/wiki/File:Mercedes-Benz_Star_2022.svg",
  ),
  "Audi": StockPhoto(
    "assets/logos/audi.png",
    "Unknown authorUnknown author",
    "Public domain",
    "https://commons.wikimedia.org/wiki/File:Audi_logo_detail.svg",
  ),
  "Royal Enfield": StockPhoto(
    "assets/logos/royal-enfield.png",
    "Unknown",
    "Public domain",
    "https://commons.wikimedia.org/wiki/File:Royal_Enfield_logo.svg",
  ),
  "Bajaj": StockPhoto(
    "assets/logos/bajaj.png",
    "Bajaj Group",
    "Public domain",
    "https://commons.wikimedia.org/wiki/File:Bajaj_auto_logo.svg",
  ),
  "TVS": StockPhoto(
    "assets/logos/tvs.png",
    "The original uploader was Trisreed at English Wikipedia.",
    "Public domain",
    "https://commons.wikimedia.org/wiki/File:TVS_Logo.svg",
  ),
  "Hero": StockPhoto(
    "assets/logos/hero.png",
    "Hero MotoCorp",
    "Public domain",
    "https://commons.wikimedia.org/wiki/File:Hero_MotoCorp_Logo.svg",
  ),
  "Yamaha": StockPhoto(
    "assets/logos/yamaha.png",
    "Monaneko",
    "Public domain",
    "https://commons.wikimedia.org/wiki/File:Yamaha_Motor_logo.svg",
  ),
  "KTM": StockPhoto(
    "assets/logos/ktm.png",
    "Unknown authorUnknown author",
    "Public domain",
    "https://commons.wikimedia.org/wiki/File:KTM-Logo.svg",
  ),
  "Suzuki": StockPhoto(
    "assets/logos/suzuki.png",
    "Suzuki Motor Corporation",
    "Public domain",
    "https://commons.wikimedia.org/wiki/File:Suzuki_logo_2025_(vertical).svg",
  ),
  "Ola Electric": StockPhoto(
    "assets/logos/ola-electric.png",
    "Ola Electric",
    "Public domain",
    "https://commons.wikimedia.org/wiki/File:OLA_Electric_logo.svg",
  ),
  "Ather": StockPhoto(
    "assets/logos/ather.png",
    "Dibyam Das",
    "CC BY 4.0",
    "https://commons.wikimedia.org/wiki/File:Ather-logo.svg",
  ),
  "Kawasaki": StockPhoto(
    "assets/logos/kawasaki.png",
    "Unknown authorUnknown author",
    "Public domain",
    "https://commons.wikimedia.org/wiki/File:Kawasaki_Logo_vert.svg",
  ),
  "Apple": StockPhoto(
    "assets/logos/apple.png",
    "Original: Rob Janoff",
    "Public domain",
    "https://commons.wikimedia.org/wiki/File:Apple_logo_black.svg",
  ),
  "Samsung": StockPhoto(
    "assets/logos/samsung.png",
    "Samsung Group",
    "Public domain",
    "https://commons.wikimedia.org/wiki/File:Samsung_logo_wordmark.svg",
  ),
  "OnePlus": StockPhoto(
    "assets/logos/oneplus.png",
    "CH Media TV AG",
    "Public domain",
    "https://commons.wikimedia.org/wiki/File:Oneplus_Logo_(2021).svg",
  ),
  "Xiaomi": StockPhoto(
    "assets/logos/xiaomi.png",
    "Xiaomi",
    "Public domain",
    "https://commons.wikimedia.org/wiki/File:Xiaomi_logo_(2021-).svg",
  ),
  "Google": StockPhoto(
    "assets/logos/google.png",
    "Original: Google Vector: Designism, Liquinoid, and YeBoy371",
    "Public domain",
    "https://commons.wikimedia.org/wiki/File:Google_Favicon_2025.svg",
  ),
  "Nothing": StockPhoto(
    "assets/logos/nothing.png",
    "Phollox",
    "Public domain",
    "https://commons.wikimedia.org/wiki/File:Nothing_logo.svg",
  ),
  "Vivo": StockPhoto(
    "assets/logos/vivo.png",
    "NightFighter",
    "Public domain",
    "https://commons.wikimedia.org/wiki/File:Vivo_Logo.svg",
  ),
  "Oppo": StockPhoto(
    "assets/logos/oppo.png",
    "Guandong Oppo Mobile Telecommunications Corp,. Ltd. Converted to SVG by User:Sus",
    "Public domain",
    "https://commons.wikimedia.org/wiki/File:OPPO_LOGO_2019.svg",
  ),
  "Realme": StockPhoto(
    "assets/logos/realme.png",
    "unbekannt",
    "Public domain",
    "https://commons.wikimedia.org/wiki/File:Realme_logo.svg",
  ),
  "Motorola": StockPhoto(
    "assets/logos/motorola.png",
    "Motorola Mobility LLC",
    "Public domain",
    "https://commons.wikimedia.org/wiki/File:Motorola_Logo_2014.svg",
  ),
  "Sony": StockPhoto(
    "assets/logos/sony.png",
    "Yasuo Kuroki, Sony",
    "Public domain",
    "https://commons.wikimedia.org/wiki/File:Sony_logo.svg",
  ),
  "LG": StockPhoto(
    "assets/logos/lg.png",
    "LG Corporation",
    "Public domain",
    "https://commons.wikimedia.org/wiki/File:LG_logo_(2014).svg",
  ),
  "Dell": StockPhoto(
    "assets/logos/dell.png",
    "Dell",
    "Public domain",
    "https://commons.wikimedia.org/wiki/File:Dell_Logo.svg",
  ),
  "HP": StockPhoto(
    "assets/logos/hp.png",
    "HP Inc.",
    "Public domain",
    "https://commons.wikimedia.org/wiki/File:HP_logo_2012.svg",
  ),
  "Lenovo": StockPhoto(
    "assets/logos/lenovo.png",
    "Lenovo Group",
    "Public domain",
    "https://commons.wikimedia.org/wiki/File:Lenovo_logo_2015.svg",
  ),
  "Asus": StockPhoto(
    "assets/logos/asus.png",
    "The original uploader was Keyser Söze at English Wikipedia.",
    "Public domain",
    "https://commons.wikimedia.org/wiki/File:ASUS_Logo.svg",
  ),
  "Canon": StockPhoto(
    "assets/logos/canon.png",
    "Canon Inc.",
    "Public domain",
    "https://commons.wikimedia.org/wiki/File:Canon_logo.svg",
  ),
  "Nikon": StockPhoto(
    "assets/logos/nikon.png",
    "Nikon Corporation",
    "Public domain",
    "https://commons.wikimedia.org/wiki/File:Nikon_Logo.svg",
  ),
  "JBL": StockPhoto(
    "assets/logos/jbl.png",
    "JBL",
    "Public domain",
    "https://commons.wikimedia.org/wiki/File:JBL_logo.svg",
  ),
  "Nintendo": StockPhoto(
    "assets/logos/nintendo.png",
    "Nintendo",
    "Public domain",
    "https://commons.wikimedia.org/wiki/File:Nintendo_red_logo.svg",
  ),
  "Microsoft": StockPhoto(
    "assets/logos/microsoft.png",
    "Microsoft",
    "Public domain",
    "https://commons.wikimedia.org/wiki/File:Microsoft_logo.svg",
  ),
};
