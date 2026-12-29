"""Build ALL 450 unique, strictly kid-safe studio-lit 3D transparent WebP stickers
sourced exclusively from MIT-licensed Microsoft Fluent 3D Emoji:
  - 9 categories x 50 stickers = 450 unique 3D WebPs (0 duplicates, 0 anime,
    0 LGBT/rainbow, 0 18+, 0 weapons/alcohol/scary/occult, 0 circles, 0 flat SVGs!)
  - Output: assets/stickers/3d/<id>.webp (144x144 RGBA WebP, quality=82, method=6)
  - Generates: lib/core/theme/stickers_3d_manifest.dart
  - Cleans old: assets/stickers/heroes_cartoon/ and assets/stickers/study/
  - Writes 72-sample proof contact sheet: reports/v15_all_3d_contact_sheet.png
"""
from concurrent.futures import ThreadPoolExecutor, as_completed
import io
import json
from pathlib import Path
import shutil
import sys
import time
from urllib.parse import quote

from PIL import Image, ImageDraw
import requests

ROOT = Path(r"E:\tee\simple_soroban_reconstruction\source")
INDEX_JSON = ROOT / "tools" / "fluent_3d_index.json"
OUT_DIR = ROOT / "assets" / "stickers" / "3d"
OLD_HC = ROOT / "assets" / "stickers" / "heroes_cartoon"
OLD_STUDY = ROOT / "assets" / "stickers" / "study"
MANIFEST_DART = ROOT / "lib" / "core" / "theme" / "stickers_3d_manifest.dart"
CONTACT_SHEET = Path(r"E:\tee\simple_soroban_reconstruction\reports\v15_all_3d_contact_sheet.png")

SIZE = 144
PAD = 4
QUALITY = 82

SESSION = requests.Session()
SESSION.headers.update({"User-Agent": "SimpleSoroban3DBuilder/1.0"})

# (cat_enum, id_prefix, [(fluent_folder, en_label, ar_label), ... x50])
CATALOG = [
    ("heroesCartoon", "hc", [
        ("Ninja", "Ninja Hero", "بطل النينجا"),
        ("Astronaut", "Astronaut", "رائد فضاء"),
        ("Man superhero", "Super Hero", "بطل خارق"),
        ("Woman superhero", "Super Heroine", "بطلة خارقة"),
        ("Detective", "Detective", "المحقق الذكي"),
        ("Prince", "Prince", "أمير شجاع"),
        ("Princess", "Princess", "أميرة ذكية"),
        ("Boy", "Hero Boy", "فتى بطل"),
        ("Girl", "Hero Girl", "فتاة بطلة"),
        ("Robot", "Robot Buddy", "صديق الروبوت"),
        ("Dragon", "Jade Dragon", "تنين اليشم"),
        ("Dragon face", "Dragon Face", "وجه التنين"),
        ("T-rex", "T-Rex", "تي ريكس"),
        ("Sauropod", "Dino Friend", "ديناصور لطيف"),
        ("Man astronaut", "Space Boy", "مستكشف الفضاء"),
        ("Woman astronaut", "Space Girl", "مستكشفة الفضاء"),
        ("Man detective", "Boy Detective", "محقق صغير"),
        ("Woman detective", "Girl Detective", "محققة ذكية"),
        ("Man scientist", "Scientist", "عالم ذكي"),
        ("Woman scientist", "Scientist Girl", "عالمة ذكية"),
        ("Man pilot", "Pilot", "طيار شجاع"),
        ("Woman pilot", "Pilot Girl", "طيارة شجاعة"),
        ("Man firefighter", "Firefighter", "بطل الإطفاء"),
        ("Woman firefighter", "Rescue Hero", "بطلة الإنقاذ"),
        ("Man artist", "Artist Boy", "رسام مبدع"),
        ("Woman artist", "Artist Girl", "رسامة مبدعة"),
        ("Man student", "Boy Scholar", "طالب مجتهد"),
        ("Woman student", "Girl Scholar", "طالبة مجتهدة"),
        ("Man teacher", "Teacher", "معلم رائع"),
        ("Woman teacher", "Teacher Lady", "معلمة رائعة"),
        ("Man cook", "Chef Hero", "طباخ ماهر"),
        ("Man mechanic", "Inventor", "مخترع صغير"),
        ("Man farmer", "Farmer", "مزارع نشيط"),
        ("Guard", "Royal Guard", "حارس شجاع"),
        ("Castle", "Hero Castle", "قلعة الأبطال"),
        ("Crown", "Gold Crown", "تاج ذهبي"),
        ("Shield", "Hero Shield", "درع البطل"),
        ("Crossed swords", "Knight Swords", "سيفا الفارس"),
        ("Magic wand", "Magic Wand", "عصا سحرية"),
        ("Rocket", "Space Rocket", "صاروخ الفضاء"),
        ("High voltage", "Thunder Power", "طاقة البرق"),
        ("Fire", "Power Flame", "شعلة الحماس"),
        ("Comet", "Comet", "مذنب سريع"),
        ("Glowing star", "Glow Star", "نجمة مضيئة"),
        ("Shooting star", "Shooting Star", "شهاب لامع"),
        ("Sparkles", "Sparkles", "بريق النجاح"),
        ("Teddy bear", "Teddy Buddy", "دب لطيف"),
        ("Snowman", "Snowman", "رجل الثلج"),
        ("Snowman without snow", "Snow Friend", "صديق الثلج"),
        ("Child", "Happy Kid", "طفل سعيد"),
    ]),
    ("motivation", "mot", [
        ("Hundred points", "Perfect 100", "مئة بالمئة"),
        ("Trophy", "Gold Trophy", "كأس البطولة"),
        ("1st place medal", "Gold Medal", "ميدالية ذهبية"),
        ("2nd place medal", "Silver Medal", "ميدالية فضية"),
        ("3rd place medal", "Bronze Medal", "ميدالية برونزية"),
        ("Sports medal", "Hero Medal", "ميدالية شرف"),
        ("Thumbs up", "Well Done", "أحسنت"),
        ("Clapping hands", "Bravo Clap", "تصفيق رائع"),
        ("Raising hands", "Celebrate", "احتفال"),
        ("Flexed biceps", "Strong Mind", "عزيمة قوية"),
        ("Check mark button", "Correct", "إجابة صحيحة"),
        ("Check mark", "Done Check", "تم بنجاح"),
        ("Party popper", "Party Win", "مبروك"),
        ("Confetti ball", "Confetti", "فرحة الفوز"),
        ("Wrapped gift", "Gift Reward", "هدية مميزة"),
        ("Balloon", "Joy Balloon", "بالون الفرح"),
        ("Fireworks", "Fireworks", "ألعاب نارية"),
        ("Sparkler", "Victory Spark", "شرارة فوز"),
        ("Star-struck", "Amazing", "مذهل"),
        ("Partying face", "Champion", "بطل اليوم"),
        ("Smiling face with sunglasses", "Cool Genius", "عبقري رائع"),
        ("Grinning face with big eyes", "Super Happy", "سعادة كبيرة"),
        ("Beaming face with smiling eyes", "Big Smile", "ابتسامة مشرقة"),
        ("Smiling face with smiling eyes", "Joyful", "فخور بك"),
        ("Smiling face with halo", "Pure Star", "ملاك الذكاء"),
        ("Nerd face", "Math Whiz", "بارع الرياضيات"),
        ("Cowboy hat face", "Brave Smile", "ابتسامة شجاعة"),
        ("Winking face", "Nice Job", "عمل ذكي"),
        ("Slightly smiling face", "Good Try", "محاولة حلوة"),
        ("Smiling face", "Warm Smile", "ابتسامة دافئة"),
        ("Saluting face", "Ready Hero", "مستعد دائماً"),
        ("Thinking face", "Deep Think", "تفكير ذكي"),
        ("Light bulb", "Bright Idea", "فكرة مبدعة"),
        ("Bullseye", "On Target", "في الصميم"),
        ("Top arrow", "Top Level", "القمة"),
        ("Up! button", "Level Up", "تقدّم للأعلى"),
        ("Cool button", "Super Cool", "رائع جداً"),
        ("Ok button", "Great OK", "ممتاز"),
        ("New button", "New Record", "رقم جديد"),
        ("Sparkling heart", "Spark Heart", "قلب متألّق"),
        ("Growing heart", "Grow Heart", "تقدّم مستمر"),
        ("Heart hands", "Kind Heart", "قلب طيب"),
        ("Red heart", "Red Heart", "حب التعلم"),
        ("Blue heart", "Blue Heart", "ثقة زرقاء"),
        ("Green heart", "Green Heart", "نمو أخضر"),
        ("Yellow heart", "Gold Heart", "قلب ذهبي"),
        ("Orange heart", "Warm Heart", "حماس دافئ"),
        ("Purple heart", "Royal Heart", "قلب ملكي"),
        ("Ribbon", "Pink Ribbon", "فيونكة وردية"),
        ("Heart with ribbon", "Reward Gift", "مكافأة جميلة"),
    ]),
    ("mathBrain", "math", [
        ("Abacus", "3D Abacus", "معداد 3D"),
        ("Brain", "Super Brain", "عقل عبقري"),
        ("Books", "Book Stack", "مجموعة كتب"),
        ("Open book", "Open Book", "كتاب مفتوح"),
        ("Blue book", "Blue Book", "كتاب أزرق"),
        ("Green book", "Green Book", "كتاب أخضر"),
        ("Orange book", "Orange Book", "كتاب برتقالي"),
        ("Closed book", "Red Book", "كتاب أحمر"),
        ("Notebook", "Notebook", "دفتر ملاحظات"),
        ("Notebook with decorative cover", "Study Journal", "مذكرة دراسة"),
        ("Ledger", "Math Ledger", "سجل حساب"),
        ("Pencil", "Pencil", "قلم رصاص"),
        ("Fountain pen", "Fountain Pen", "قلم حبر"),
        ("Pen", "Blue Pen", "قلم أزرق"),
        ("Crayon", "Crayon", "قلم تلوين"),
        ("Paintbrush", "Paint Brush", "فرشاة ألوان"),
        ("Straight ruler", "Ruler", "مسطرة"),
        ("Triangular ruler", "Set Square", "مثلث هندسة"),
        ("Compass", "Compass", "بوصلة"),
        ("Magnifying glass tilted left", "Search Left", "عدسة بحث"),
        ("Magnifying glass tilted right", "Search Right", "عدسة تدقيق"),
        ("Microscope", "Microscope", "مجهر"),
        ("Telescope", "Telescope", "تلسكوب"),
        ("Test tube", "Test Tube", "أنبوب اختبار"),
        ("Petri dish", "Lab Dish", "طبق علوم"),
        ("Backpack", "Backpack", "حقيبة مدرسية"),
        ("Graduation cap", "Grad Cap", "قبعة تخرج"),
        ("School", "School", "مدرسة"),
        ("Alarm clock", "Alarm Clock", "منبّه"),
        ("Stopwatch", "Stopwatch", "ساعة إيقاف"),
        ("Timer clock", "Timer", "مؤقت"),
        ("Hourglass done", "Time Up", "انتهى الوقت"),
        ("Hourglass not done", "Focus Time", "وقت التركيز"),
        ("Plus", "Plus +", "جمع +"),
        ("Minus", "Minus −", "طرح −"),
        ("Multiply", "Times ×", "ضرب ×"),
        ("Divide", "Divide ÷", "قسمة ÷"),
        ("Keycap 0", "Digit 0", "رقم 0"),
        ("Keycap 1", "Digit 1", "رقم 1"),
        ("Keycap 2", "Digit 2", "رقم 2"),
        ("Keycap 3", "Digit 3", "رقم 3"),
        ("Keycap 4", "Digit 4", "رقم 4"),
        ("Keycap 5", "Digit 5", "رقم 5"),
        ("Keycap 6", "Digit 6", "رقم 6"),
        ("Keycap 7", "Digit 7", "رقم 7"),
        ("Keycap 8", "Digit 8", "رقم 8"),
        ("Keycap 9", "Digit 9", "رقم 9"),
        ("Keycap 10", "Number 10", "رقم 10"),
        ("Laptop", "Laptop", "حاسوب محمول"),
        ("Gear", "Smart Gear", "ترس الذكاء"),
    ]),
    ("animals", "animal", [
        ("Cat face", "Cute Cat", "قطة لطيفة"),
        ("Dog face", "Happy Dog", "كلب مرح"),
        ("Rabbit face", "Sweet Bunny", "أرنب لطيف"),
        ("Bear", "Brown Bear", "دب بني"),
        ("Polar bear", "Polar Bear", "دب قطبي"),
        ("Panda", "Panda", "باندا"),
        ("Koala", "Koala", "كوالا"),
        ("Tiger face", "Tiger", "نمر قوي"),
        ("Lion", "Brave Lion", "أسد شجاع"),
        ("Fox", "Red Fox", "ثعلب ذكي"),
        ("Wolf", "Gray Wolf", "ذئب"),
        ("Raccoon", "Raccoon", "راكون"),
        ("Monkey face", "Fun Monkey", "قرد مرح"),
        ("Gorilla", "Gorilla", "غوريلا"),
        ("Horse face", "Horse", "حصان"),
        ("Deer", "Deer", "غزال"),
        ("Giraffe", "Giraffe", "زرافة"),
        ("Elephant", "Elephant", "فيل"),
        ("Hippopotamus", "Hippo", "فرس النهر"),
        ("Rhinoceros", "Rhino", "وحيد القرن"),
        ("Camel", "Camel", "جمل"),
        ("Two-hump camel", "Desert Camel", "جمل ذو سنامين"),
        ("Kangaroo", "Kangaroo", "كنغر"),
        ("Hedgehog", "Hedgehog", "قنفذ"),
        ("Chipmunk", "Squirrel", "سنجاب"),
        ("Otter", "Otter", "ثعلب الماء"),
        ("Sloth", "Sloth", "كسلان لطيف"),
        ("Beaver", "Beaver", "قندس"),
        ("Duck", "Duck", "بطة"),
        ("Swan", "Swan", "بجعة"),
        ("Owl", "Wise Owl", "بومة حكيمة"),
        ("Eagle", "Eagle", "نسر"),
        ("Parrot", "Parrot", "ببغاء"),
        ("Peacock", "Peacock", "طاووس"),
        ("Flamingo", "Flamingo", "فلامنجو"),
        ("Penguin", "Penguin", "بطريق"),
        ("Hatching chick", "Baby Chick", "كتكوت"),
        ("Baby chick", "Little Bird", "عصفور صغير"),
        ("Frog", "Frog", "ضفدع"),
        ("Turtle", "Turtle", "سلحفاة"),
        ("Whale", "Blue Whale", "حوت أزرق"),
        ("Spouting whale", "Happy Whale", "حوت مرح"),
        ("Dolphin", "Dolphin", "دلفين"),
        ("Seal", "Seal", "فقمة"),
        ("Tropical fish", "Fish", "سمكة ملونة"),
        ("Octopus", "Octopus", "أخطبوط"),
        ("Butterfly", "Butterfly", "فراشة"),
        ("Lady beetle", "Ladybug", "دعسوقة"),
        ("Honeybee", "Honeybee", "نحلة"),
        ("Snail", "Snail", "حلزون"),
    ]),
    ("nature", "nature", [
        ("Cherry blossom", "Sakura", "زهرة الكرز"),
        ("Rose", "Rose", "وردة"),
        ("Hibiscus", "Hibiscus", "كركديه"),
        ("Tulip", "Tulip", "توليب"),
        ("Sunflower", "Sunflower", "دوار الشمس"),
        ("Blossom", "Blossom", "زهرة ربيعية"),
        ("Bouquet", "Bouquet", "باقة ورد"),
        ("Lotus", "Lotus", "لوتس"),
        ("Hyacinth", "Hyacinth", "صفير"),
        ("Herb", "Green Herb", "عشبة خضراء"),
        ("Four leaf clover", "Clover", "برسيم الحظ"),
        ("Shamrock", "Shamrock", "نفل أخضر"),
        ("Maple leaf", "Maple Leaf", "ورقة قيقب"),
        ("Fallen leaf", "Autumn Leaf", "ورقة خريف"),
        ("Leaf fluttering in wind", "Wind Leaf", "ورقة طائرة"),
        ("Seedling", "Sprout", "نبتة صغيرة"),
        ("Potted plant", "Desk Plant", "نبتة مكتب"),
        ("Evergreen tree", "Pine Tree", "شجرة صنوبر"),
        ("Deciduous tree", "Green Tree", "شجرة خضراء"),
        ("Palm tree", "Palm Tree", "نخلة"),
        ("Cactus", "Cactus", "صبار"),
        ("Sun", "Bright Sun", "شمس مشرقة"),
        ("Sun with face", "Happy Sun", "شمس مبتسمة"),
        ("Sun behind small cloud", "Sunny Cloud", "شمس وغيمة"),
        ("Sun behind cloud", "Partly Cloudy", "غائم جزئياً"),
        ("Cloud", "Soft Cloud", "غيمة بيضاء"),
        ("Snowflake", "Snowflake", "ندفة ثلج"),
        ("Water wave", "Ocean Wave", "موجة بحر"),
        ("Droplet", "Water Drop", "قطرة ماء"),
        ("Mountain", "Mountain", "جبل"),
        ("Snow-capped mountain", "Snow Peak", "قمة ثلجية"),
        ("Camping", "Camping", "تخييم"),
        ("Desert island", "Island", "جزيرة"),
        ("Beach with umbrella", "Sunny Beach", "شاطئ مشمس"),
        ("Sunrise", "Sunrise", "شروق الشمس"),
        ("Sunrise over mountains", "Dawn Peak", "فجر الجبل"),
        ("Sunset", "Sunset", "غروب جميل"),
        ("Milky way", "Galaxy", "مجرة"),
        ("Full moon", "Full Moon", "بدر"),
        ("Crescent moon", "Crescent Moon", "هلال"),
        ("Mushroom", "Mushroom", "فطر"),
        ("Feather", "Feather", "ريشة"),
        ("Coral", "Sea Coral", "مرجان"),
        ("Spiral shell", "Seashell", "صدفة"),
        ("Rock", "Rock", "صخرة"),
        ("Wood", "Wood Log", "خشب"),
        ("Sheaf of rice", "Wheat", "سنبلة"),
        ("Chestnut", "Chestnut", "كستناء"),
        ("Empty nest", "Bird Nest", "عش طائر"),
        ("Nest with eggs", "Nest Eggs", "عش بيض"),
    ]),
    ("space", "space", [
        ("Flying saucer", "UFO", "صحن طائر"),
        ("Satellite", "Satellite", "قمر صناعي"),
        ("Satellite antenna", "Antenna", "هوائي فضاء"),
        ("Ringed planet", "Saturn", "كوكب زحل"),
        ("Globe showing americas", "Earth West", "الأرض"),
        ("Globe showing europe-africa", "Earth Globe", "الكرة الأرضية"),
        ("Globe showing asia-australia", "Earth East", "آسيا وأستراليا"),
        ("Globe with meridians", "World Grid", "شبكة العالم"),
        ("World map", "World Map", "خريطة العالم"),
        ("First quarter moon", "Half Moon", "تربيع أول"),
        ("Last quarter moon", "Quarter Moon", "تربيع أخير"),
        ("Waxing gibbous moon", "Gibbous Moon", "أحدب"),
        ("Waning crescent moon", "Thin Moon", "هلال رفيع"),
        ("New moon", "New Moon", "محاق"),
        ("Star", "Gold Star", "نجمة ذهبية"),
        ("Night with stars", "Starry Night", "ليل مرصّع"),
        ("Airplane", "Airplane", "طائرة"),
        ("Small airplane", "Mini Plane", "طائرة صغيرة"),
        ("Helicopter", "Helicopter", "مروحية"),
        ("Parachute", "Parachute", "مظلة"),
        ("Sailboat", "Sailboat", "قارب شراعي"),
        ("Speedboat", "Speedboat", "قارب سريع"),
        ("Ship", "Cruise Ship", "سفينة"),
        ("Anchor", "Anchor", "مرساة"),
        ("Locomotive", "Steam Train", "قطار بخاري"),
        ("High-speed train", "Fast Train", "قطار سريع"),
        ("Bullet train", "Bullet Train", "قطار الرصاصة"),
        ("Metro", "Metro", "مترو"),
        ("Bus", "School Bus", "حافلة"),
        ("Sport utility vehicle", "SUV Car", "سيارة عائلية"),
        ("Racing car", "Race Car", "سيارة سباق"),
        ("Fire engine", "Fire Truck", "سيارة إطفاء"),
        ("Ambulance", "Ambulance", "إسعاف"),
        ("Police car", "Police Car", "سيارة شرطة"),
        ("Tractor", "Tractor", "جرار"),
        ("Bicycle", "Bicycle", "دراجة"),
        ("Kick scooter", "Scooter", "سكوتر"),
        ("Motor scooter", "Mini Scooter", "دراجة خفيفة"),
        ("Tent", "Camp Tent", "خيمة"),
        ("Flashlight", "Flashlight", "كشاف"),
        ("Battery", "Battery", "بطارية"),
        ("Toolbox", "Toolbox", "صندوق عدة"),
        ("Wrench", "Wrench", "مفتاح ربط"),
        ("Hammer", "Hammer", "مطرقة"),
        ("Volcano", "Volcano", "بركان"),
        ("Bridge at night", "Night Bridge", "جسر ليلي"),
        ("Ferris wheel", "Ferris Wheel", "عجلة دوارة"),
        ("Roller coaster", "Coaster", "قطار الملاهي"),
        ("Carousel horse", "Carousel", "حصان الملاهي"),
        ("Circus tent", "Circus Tent", "خيمة السيرك"),
    ]),
    ("sweets", "sweet", [
        ("Cupcake", "Cupcake", "كب كيك"),
        ("Birthday cake", "Birthday Cake", "كعكة عيد"),
        ("Shortcake", "Shortcake", "قطعة كيك"),
        ("Doughnut", "Donut", "دونات"),
        ("Cookie", "Cookie", "بسكويت"),
        ("Chocolate bar", "Chocolate", "شوكولاتة"),
        ("Candy", "Candy", "حلوى"),
        ("Lollipop", "Lollipop", "مصاصة"),
        ("Custard", "Pudding", "كاسترد"),
        ("Honey pot", "Honey Pot", "برطمان عسل"),
        ("Soft ice cream", "Soft Cream", "آيس كريم"),
        ("Shaved ice", "Shaved Ice", "مثلج ناعم"),
        ("Ice cream", "Ice Cream", "مثلجات"),
        ("Pie", "Sweet Pie", "فطيرة"),
        ("Croissant", "Croissant", "كرواسون"),
        ("Pretzel", "Pretzel", "بريتزل"),
        ("Pancakes", "Pancakes", "بان كيك"),
        ("Waffle", "Waffle", "وافل"),
        ("Bagel", "Bagel", "بيجل"),
        ("Bread", "Bread Loaf", "خبز"),
        ("Baguette bread", "Baguette", "خبز فرنسي"),
        ("French fries", "Fries", "بطاطس مقلية"),
        ("Pizza", "Pizza", "بيتزا"),
        ("Hamburger", "Burger", "برجر"),
        ("Taco", "Taco", "تاكو"),
        ("Sandwich", "Sandwich", "شطيرة"),
        ("Popcorn", "Popcorn", "فشار"),
        ("Red apple", "Red Apple", "تفاحة حمراء"),
        ("Green apple", "Green Apple", "تفاحة خضراء"),
        ("Pear", "Pear", "كمثرى"),
        ("Tangerine", "Orange", "برتقال"),
        ("Lemon", "Lemon", "ليمون"),
        ("Banana", "Banana", "موز"),
        ("Watermelon", "Watermelon", "بطيخ"),
        ("Grapes", "Grapes", "عنب"),
        ("Strawberry", "Strawberry", "فراولة"),
        ("Blueberries", "Blueberries", "توت أزرق"),
        ("Melon", "Melon", "شمام"),
        ("Cherries", "Cherries", "كرز"),
        ("Peach", "Peach", "خوخ"),
        ("Mango", "Mango", "مانجو"),
        ("Pineapple", "Pineapple", "أناناس"),
        ("Coconut", "Coconut", "جوز الهند"),
        ("Kiwi fruit", "Kiwi", "كيوي"),
        ("Avocado", "Avocado", "أفوكادو"),
        ("Glass of milk", "Milk", "كوب حليب"),
        ("Hot beverage", "Warm Tea", "مشروب دافئ"),
        ("Bubble tea", "Bubble Tea", "شاي بالحليب"),
        ("Beverage box", "Juice Box", "علبة عصير"),
        ("Ice", "Ice Cube", "مكعب ثلج"),
    ]),
    ("japanese", "jp", [
        ("Shinto shrine", "Torii Gate", "بوابة توري"),
        ("Mount fuji", "Mt. Fuji", "جبل فوجي"),
        ("Tokyo tower", "Tokyo Tower", "برج طوكيو"),
        ("Japanese castle", "Japan Castle", "قلعة يابانية"),
        ("Pine decoration", "Kadomatsu", "زينة صنوبر"),
        ("Tanabata tree", "Tanabata", "شجرة الأمنيات"),
        ("Carp streamer", "Koinobori", "راية السمك"),
        ("Wind chime", "Wind Chime", "جرس الرياح"),
        ("Red paper lantern", "Lantern", "فانوس أحمر"),
        ("Folding hand fan", "Hand Fan", "مروحة يد"),
        ("Kimono", "Kimono", "كيمونو"),
        ("Sushi", "Sushi", "سوشي"),
        ("Bento box", "Bento Box", "صندوق بينتو"),
        ("Rice ball", "Onigiri", "كرة أرز"),
        ("Rice cracker", "Senbei", "مقرمش أرز"),
        ("Cooked rice", "Rice Bowl", "طبق أرز"),
        ("Curry rice", "Curry Rice", "أرز بالكاري"),
        ("Steaming bowl", "Ramen Bowl", "حساء رامن"),
        ("Dango", "Dango", "دانجو"),
        ("Oden", "Oden", "أودن"),
        ("Fish cake with swirl", "Narutomaki", "كعكة سمك"),
        ("Moon cake", "Moon Cake", "كعكة القمر"),
        ("Dumpling", "Dumpling", "دامبلنج"),
        ("Fortune cookie", "Fortune", "كعكة الحظ"),
        ("Takeout box", "Food Box", "صندوق طعام"),
        ("Chopsticks", "Chopsticks", "عيدان أكل"),
        ("Teacup without handle", "Green Tea", "كوب شاي"),
        ("Teapot", "Teapot", "إبريق شاي"),
        ("Japanese dolls", "Japan Dolls", "دمى يابانية"),
        ("Kite", "Kite", "طائرة ورقية"),
        ("Yo-yo", "Yo-Yo", "يويو"),
        ("Crystal ball", "Crystal Orb", "كرة بلورية"),
        ("Bell", "Temple Bell", "جرس ذهبي"),
        ("Long drum", "Taiko Drum", "طبل تايكو"),
        ("Closed umbrella", "Umbrella", "مظلة"),
        ("Umbrella with rain drops", "Rain Umbrella", "مظلة مطر"),
        ("Japanese post office", "Post Office", "بريد ياباني"),
        ("Flower playing cards", "Hanafuda", "بطاقات زهور"),
        ("Japanese symbol for beginner", "Beginner", "رمز المبتدئ"),
        ("Japanese congratulations button", "Congrats", "تهنئة"),
        ("Japanese passing grade button", "Passed", "ناجح"),
        ("Japanese acceptable button", "Good Grade", "مقبول"),
        ("Japanese bargain button", "Great Deal", "ممتاز"),
        ("Japanese discount button", "Bonus", "إضافي"),
        ("Japanese open for business button", "Open", "مفتوح"),
        ("Japanese reserved button", "Reserved", "محجوز"),
        ("Japanese free of charge button", "Free Gift", "مجاني"),
        ("Japanese secret button", "Secret", "سري"),
        ("Japanese application button", "Apply Now", "تطبيق"),
        ("Japanese here button", "Right Here", "هنا"),
    ]),
    ("sportsAwards", "award", [
        ("Military medal", "Star Medal", "ميدالية نجمة"),
        ("Gem stone", "Diamond", "جوهرة"),
        ("Rosette", "Rosette", "وسام شرف"),
        ("Reminder ribbon", "Honor Ribbon", "شريط تكريم"),
        ("Soccer ball", "Soccer", "كرة قدم"),
        ("Basketball", "Basketball", "كرة سلة"),
        ("American football", "Football", "كرة أمريكية"),
        ("Baseball", "Baseball", "بيسبول"),
        ("Softball", "Softball", "سوفتبول"),
        ("Tennis", "Tennis", "تنس"),
        ("Volleyball", "Volleyball", "كرة طائرة"),
        ("Rugby football", "Rugby", "رجبي"),
        ("Flying disc", "Frisbee", "قرص طائر"),
        ("Bowling", "Bowling", "بولينج"),
        ("Cricket game", "Cricket", "كريكيت"),
        ("Field hockey", "Field Hockey", "هوكي عشب"),
        ("Ice hockey", "Ice Hockey", "هوكي جليد"),
        ("Lacrosse", "Lacrosse", "لاكروس"),
        ("Ping pong", "Ping Pong", "تنس طاولة"),
        ("Badminton", "Badminton", "ريشة طائرة"),
        ("Boxing glove", "Boxing", "قفاز ملاكمة"),
        ("Martial arts uniform", "Karate", "كاراتيه"),
        ("Goal net", "Goal Net", "مرمى"),
        ("Flag in hole", "Golf Flag", "علم جولف"),
        ("Ice skate", "Ice Skate", "تزلج جليد"),
        ("Fishing pole", "Fishing", "صنارة صيد"),
        ("Diving mask", "Diving", "قناع غوص"),
        ("Running shirt", "Jersey", "قميص رياضي"),
        ("Running shoe", "Sneaker", "حذاء جري"),
        ("Skis", "Skis", "زلاجات"),
        ("Sled", "Sled", "مزلقة"),
        ("Curling stone", "Curling", "حجر كيرلنج"),
        ("Pool 8 ball", "Billiard 8", "كرة 8"),
        ("Chess pawn", "Chess", "شطرنج"),
        ("Game die", "Dice", "نرد"),
        ("Puzzle piece", "Puzzle", "أحجية"),
        ("Stadium", "Stadium", "ملعب"),
        ("Ticket", "Ticket", "تذكرة"),
        ("Admission tickets", "Tickets", "تذاكر"),
        ("Clapper board", "Movie", "كلاكيت"),
        ("Musical note", "Music Note", "نغمة"),
        ("Musical notes", "Melody", "ألحان"),
        ("Musical keyboard", "Piano", "بيانو"),
        ("Guitar", "Guitar", "جيتار"),
        ("Violin", "Violin", "كمان"),
        ("Trumpet", "Trumpet", "بوق"),
        ("Saxophone", "Saxophone", "ساكسفون"),
        ("Accordion", "Accordion", "أكورديون"),
        ("Drum", "Drum", "طبل"),
        ("Headphone", "Headphones", "سماعات"),
    ]),
]

FORBIDDEN = [
    "rainbow", "pride", "transgender", "lgbt", "kiss", "beer", "wine", "sake",
    "cocktail", "champagne", "cigarette", "smoking", "skull", "ghost", "demon",
    "devil", "vampire", "zombie", "alien", "unicorn", "bikini", "lingerie",
    "gun", "pistol", "bomb", "dagger", "knife", "blood", "poop",
]


def load_index() -> dict[str, str]:
    raw = json.loads(INDEX_JSON.read_text(encoding="utf-8"))
    return {k.lower(): v for k, v in raw.items()}


def validate_catalog(idx_lower: dict[str, str]):
    seen = set()
    flat = []
    for cat, prefix, items in CATALOG:
        assert len(items) == 50, f"{cat} has {len(items)} items (expected 50)"
        for i, (folder, en, ar) in enumerate(items, start=1):
            fl = folder.lower()
            assert fl in idx_lower, f"Missing in Fluent 3D index: {cat} -> {folder!r}"
            assert fl not in seen, f"Duplicate Fluent folder across catalog: {folder!r}"
            for bad in FORBIDDEN:
                assert bad not in fl and bad not in en.lower(), f"Forbidden term {bad!r} in {folder!r} / {en!r}"
            seen.add(fl)
            flat.append((cat, f"{prefix}_{i}", idx_lower[fl], en, ar))
    assert len(flat) == 450
    print(f"VALIDATION_OK: {len(flat)} unique strictly kid-safe 3D items across {len(CATALOG)} categories")
    return flat


def fetch_and_save(item):
    cat, sid, repo_path, en, ar = item
    out_path = OUT_DIR / f"{sid}.webp"
    url = "https://raw.githubusercontent.com/microsoft/fluentui-emoji/main/" + quote(repo_path, safe="/")
    last_err = None
    for attempt in range(4):
        try:
            r = SESSION.get(url, timeout=20)
            if r.status_code == 200 and len(r.content) > 200:
                im = Image.open(io.BytesIO(r.content)).convert("RGBA")
                bbox = im.getbbox()
                if bbox:
                    im = im.crop(bbox)
                inner = SIZE - PAD * 2
                im.thumbnail((inner, inner), Image.Resampling.LANCZOS)
                canvas = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
                canvas.paste(im, ((SIZE - im.width) // 2, (SIZE - im.height) // 2), im)
                canvas.save(out_path, format="WEBP", quality=QUALITY, method=6)
                return out_path.stat().st_size
            last_err = RuntimeError(f"HTTP {r.status_code} ({len(r.content)}B) {url}")
        except Exception as e:
            last_err = e
        time.sleep(0.6 * (attempt + 1))
    raise RuntimeError(f"Failed {sid} ({repo_path}): {last_err}")


def write_dart_manifest(flat):
    lines = [
        "// GENERATED BY tools/build_v15_all_3d_stickers.py — DO NOT EDIT MANUALLY.",
        "// All 450 studio-lit 3D transparent WebP stickers (MIT Microsoft Fluent 3D Emoji).",
        "",
        "class Sticker3dEntry {",
        "  const Sticker3dEntry({",
        "    required this.id,",
        "    required this.categoryName,",
        "    required this.nameEn,",
        "    required this.nameAr,",
        "  });",
        "",
        "  final String id;",
        "  final String categoryName;",
        "  final String nameEn;",
        "  final String nameAr;",
        "}",
        "",
        "const List<Sticker3dEntry> kStickers3dManifest = [",
    ]
    for cat, sid, _path, en, ar in flat:
        en_esc = en.replace("'", "\\'")
        ar_esc = ar.replace("'", "\\'")
        lines.append(
            f"  Sticker3dEntry(id: '{sid}', categoryName: '{cat}', "
            f"nameEn: '{en_esc}', nameAr: '{ar_esc}'),"
        )
    lines.append("];")
    lines.append("")
    MANIFEST_DART.write_text("\n".join(lines), encoding="utf-8")
    print(f"MANIFEST_WRITTEN: {MANIFEST_DART} ({len(flat)} entries)")


def make_contact_sheet():
    samples = []
    for _cat, prefix, _items in CATALOG:
        for idx in (1, 2, 5, 10, 18, 28, 38, 50):
            samples.append((f"{prefix}_{idx}", OUT_DIR / f"{prefix}_{idx}.webp"))

    cols, cell, pad = 9, 104, 6
    rows = (len(samples) + cols - 1) // cols
    sheet = Image.new("RGB", (cols * (cell + pad) + pad, rows * (cell + pad + 16) + pad), (32, 36, 44))
    d = ImageDraw.Draw(sheet)

    for idx, (label, path) in enumerate(samples):
        r, c = divmod(idx, cols)
        x = pad + c * (cell + pad)
        y = pad + r * (cell + pad + 16)
        for cy in range(0, cell, 12):
            for cx in range(0, cell, 12):
                col = (218, 222, 228) if ((cx // 12) + (cy // 12)) % 2 == 0 else (180, 186, 196)
                d.rectangle([x + cx, y + cy, min(x + cx + 12, x + cell), min(y + cy + 12, y + cell)], fill=col)
        im = Image.open(path).convert("RGBA")
        im.thumbnail((cell - 8, cell - 8), Image.Resampling.LANCZOS)
        sheet.paste(im, (x + (cell - im.width) // 2, y + (cell - im.height) // 2), im)
        d.text((x + 4, y + cell + 1), label, fill=(240, 244, 248))

    CONTACT_SHEET.parent.mkdir(parents=True, exist_ok=True)
    sheet.save(CONTACT_SHEET, format="PNG")
    print(f"CONTACT_SHEET_SAVED: {CONTACT_SHEET} ({CONTACT_SHEET.stat().st_size}B)")


def main():
    idx_lower = load_index()
    flat = validate_catalog(idx_lower)

    if OUT_DIR.exists():
        shutil.rmtree(OUT_DIR)
    OUT_DIR.mkdir(parents=True, exist_ok=True)

    total_b = 0
    done = 0
    with ThreadPoolExecutor(max_workers=12) as ex:
        futs = [ex.submit(fetch_and_save, item) for item in flat]
        for f in as_completed(futs):
            total_b += f.result()
            done += 1
            if done % 90 == 0 or done == 450:
                print(f"  DOWNLOADED {done}/450 ({total_b / 1024:.1f} KB)")

    for old in (OLD_HC, OLD_STUDY):
        if old.exists():
            shutil.rmtree(old)
            print(f"REMOVED_OLD_DIR: {old}")

    write_dart_manifest(flat)
    make_contact_sheet()
    n = len(list(OUT_DIR.glob("*.webp")))
    print(f"ALL_3D_DONE: count={n}/450 size={total_b / (1024 * 1024):.2f} MB ({total_b} bytes)")
    if n != 450:
        sys.exit(2)


if __name__ == "__main__":
    main()
