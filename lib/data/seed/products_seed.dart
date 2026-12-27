import '../../domain/models/product.dart';

/// 45 adet gerçekçi cilt bakım ürünü içeren seed kataloğu.
const List<Product> kSeedProducts = [
  // --- ZORUNLU DEMO / SUNUM ÜRÜNLERİ ---
  Product(
    barcode: '8680125456769',
    name: 'Hydra Boost Nemlendirici Jel',
    brand: 'PureSkin',
    category: 'Nemlendirici',
    rawIngredientsText:
        'Aqua, Glycerin, Sodium Hyaluronate, Niacinamide, Panthenol, '
        'Butylene Glycol, Allantoin, 1,2-Hexanediol',
    ingredientNames: [
      'Aqua',
      'Glycerin',
      'Sodium Hyaluronate',
      'Niacinamide',
      'Panthenol',
      'Butylene Glycol',
      'Allantoin',
      '1,2-Hexanediol',
    ],
  ),
  Product(
    barcode: '3337875597197',
    name: 'CeraVe Foaming Cleanser',
    brand: 'CeraVe',
    category: 'Temizleme Jeli',
    rawIngredientsText:
        'Aqua, Glycerin, Cocamidopropyl Betaine, Niacinamide, Ceramide NP, '
        'Ceramide AP, Ceramide EOP, Cholesterol, Phytosphingosine, '
        'Sodium Hyaluronate, Sodium Lauroyl Lactylate, Phenoxyethanol',
    ingredientNames: [
      'Aqua',
      'Glycerin',
      'Cocamidopropyl Betaine',
      'Niacinamide',
      'Ceramide NP',
      'Ceramide AP',
      'Ceramide EOP',
      'Cholesterol',
      'Phytosphingosine',
      'Sodium Hyaluronate',
      'Sodium Lauroyl Lactylate',
      'Phenoxyethanol',
    ],
  ),
  Product(
    barcode: '8680125001014',
    name: 'Brightening Serum',
    brand: 'PureSkin',
    category: 'Serum',
    rawIngredientsText:
        'Aqua, Niacinamide, Ascorbic Acid, Tranexamic Acid, '
        'Sodium Hyaluronate, Glycerin, Panthenol, Tocopherol, 1,2-Hexanediol',
    ingredientNames: [
      'Aqua',
      'Niacinamide',
      'Ascorbic Acid',
      'Tranexamic Acid',
      'Sodium Hyaluronate',
      'Glycerin',
      'Panthenol',
      'Tocopherol',
      '1,2-Hexanediol',
    ],
  ),
  Product(
    barcode: '8680125001021',
    name: 'Acne Cleanse Yüz Yıkama Jeli',
    brand: 'PureSkin',
    category: 'Temizleyici',
    rawIngredientsText:
        'Aqua, Glycerin, Cocamidopropyl Betaine, Salicylic Acid, Zinc PCA, '
        'Niacinamide, Allantoin, Panthenol, Melaleuca Alternifolia Leaf Oil',
    ingredientNames: [
      'Aqua',
      'Glycerin',
      'Cocamidopropyl Betaine',
      'Salicylic Acid',
      'Zinc PCA',
      'Niacinamide',
      'Allantoin',
      'Panthenol',
      'Melaleuca Alternifolia Leaf Oil',
    ],
  ),
  Product(
    barcode: '8680125001038',
    name: 'Daily Sun Cream SPF 50',
    brand: 'PureSkin',
    category: 'Güneş Kremi',
    rawIngredientsText:
        'Aqua, Zinc Oxide, Titanium Dioxide, Glycerin, Niacinamide, Squalane, '
        'Caprylic/Capric Triglyceride, Tocopherol, Panthenol, 1,2-Hexanediol',
    ingredientNames: [
      'Aqua',
      'Zinc Oxide',
      'Titanium Dioxide',
      'Glycerin',
      'Niacinamide',
      'Squalane',
      'Caprylic/Capric Triglyceride',
      'Tocopherol',
      'Panthenol',
      '1,2-Hexanediol',
    ],
  ),

  // --- TEMİZLEYİCİ & TEMİZLEME JELİ ---
  Product(
    barcode: '3337875597180',
    name: 'CeraVe Hydrating Cleanser',
    brand: 'CeraVe',
    category: 'Temizleyici',
    rawIngredientsText:
        'Aqua, Glycerin, Cetearyl Alcohol, Cetyl Alcohol, Ceramide NP, '
        'Ceramide AP, Ceramide EOP, Cholesterol, Phytosphingosine, '
        'Sodium Hyaluronate, Phenoxyethanol',
    ingredientNames: [
      'Aqua',
      'Glycerin',
      'Cetearyl Alcohol',
      'Cetyl Alcohol',
      'Ceramide NP',
      'Ceramide AP',
      'Ceramide EOP',
      'Cholesterol',
      'Phytosphingosine',
      'Sodium Hyaluronate',
      'Phenoxyethanol',
    ],
  ),
  Product(
    barcode: '3337872411991',
    name: 'Effaclar Purifying Foaming Gel',
    brand: 'La Roche-Posay',
    category: 'Temizleme Jeli',
    rawIngredientsText:
        'Aqua, Sodium Laureth Sulfate, Cocamidopropyl Betaine, Glycerin, '
        'Zinc PCA, Parfum, Phenoxyethanol',
    ingredientNames: [
      'Aqua',
      'Sodium Laureth Sulfate',
      'Cocamidopropyl Betaine',
      'Glycerin',
      'Zinc PCA',
      'Parfum',
      'Phenoxyethanol',
    ],
  ),
  Product(
    barcode: '3401395376706',
    name: 'Sensibio H2O Misel Su',
    brand: 'Bioderma',
    category: 'Temizleyici',
    rawIngredientsText:
        'Aqua, Glycerin, Propylene Glycol, Allantoin, Beta-Glucan, '
        '1,2-Hexanediol',
    ingredientNames: [
      'Aqua',
      'Glycerin',
      'Propylene Glycol',
      'Allantoin',
      'Beta-Glucan',
      '1,2-Hexanediol',
    ],
  ),
  Product(
    barcode: '3401345935571',
    name: 'Sébium Gel Moussant',
    brand: 'Bioderma',
    category: 'Temizleme Jeli',
    rawIngredientsText:
        'Aqua, Cocamidopropyl Betaine, Glycerin, Zinc PCA, Propylene Glycol, '
        'Lactic Acid, Parfum',
    ingredientNames: [
      'Aqua',
      'Cocamidopropyl Betaine',
      'Glycerin',
      'Zinc PCA',
      'Propylene Glycol',
      'Lactic Acid',
      'Parfum',
    ],
  ),
  Product(
    barcode: '3600541358577',
    name: 'Micellar Kusursuz Makyaj Temizleme Suyu',
    brand: 'Garnier',
    category: 'Temizleyici',
    rawIngredientsText:
        'Aqua, Glycerin, Butylene Glycol, Cocamidopropyl Betaine, '
        '1,2-Hexanediol',
    ingredientNames: [
      'Aqua',
      'Glycerin',
      'Butylene Glycol',
      'Cocamidopropyl Betaine',
      '1,2-Hexanediol',
    ],
  ),
  Product(
    barcode: '8712561453684',
    name: 'Kind to Skin Ferahlatıcı Yüz Yıkama Jeli',
    brand: 'Simple',
    category: 'Temizleme Jeli',
    rawIngredientsText:
        'Aqua, Cocamidopropyl Betaine, Glycerin, Panthenol, Tocopherol, '
        'Allantoin, Phenoxyethanol',
    ingredientNames: [
      'Aqua',
      'Cocamidopropyl Betaine',
      'Glycerin',
      'Panthenol',
      'Tocopherol',
      'Allantoin',
      'Phenoxyethanol',
    ],
  ),
  Product(
    barcode: '4103040892614',
    name: 'Clear Face Antibakteriyel Temizleme Köpüğü',
    brand: 'Sebamed',
    category: 'Temizleyici',
    rawIngredientsText:
        'Aqua, Cocamidopropyl Betaine, Panthenol, Allantoin, Glycerin, '
        'Lactic Acid, Parfum, Phenoxyethanol',
    ingredientNames: [
      'Aqua',
      'Cocamidopropyl Betaine',
      'Panthenol',
      'Allantoin',
      'Glycerin',
      'Lactic Acid',
      'Parfum',
      'Phenoxyethanol',
    ],
  ),
  Product(
    barcode: '8809598450592',
    name: 'Low pH Good Morning Gel Cleanser',
    brand: 'COSRX',
    category: 'Temizleme Jeli',
    rawIngredientsText:
        'Aqua, Cocamidopropyl Betaine, Butylene Glycol, Salicylic Acid, '
        'Allantoin, Melaleuca Alternifolia Leaf Oil, 1,2-Hexanediol',
    ingredientNames: [
      'Aqua',
      'Cocamidopropyl Betaine',
      'Butylene Glycol',
      'Salicylic Acid',
      'Allantoin',
      'Melaleuca Alternifolia Leaf Oil',
      '1,2-Hexanediol',
    ],
  ),
  Product(
    barcode: '4005808823017',
    name: 'Purifying Arındırıcı Yıkama Jeli',
    brand: 'Nivea',
    category: 'Temizleme Jeli',
    rawIngredientsText:
        'Aqua, Sodium Lauryl Sulfate, Glycerin, Alcohol Denat., Parfum, '
        'Limonene, Linalool, Methylparaben',
    ingredientNames: [
      'Aqua',
      'Sodium Lauryl Sulfate',
      'Glycerin',
      'Alcohol Denat.',
      'Parfum',
      'Limonene',
      'Linalool',
      'Methylparaben',
    ],
  ),

  // --- NEMLENDİRİCİ ---
  Product(
    barcode: '3337875597395',
    name: 'CeraVe Moisturizing Cream',
    brand: 'CeraVe',
    category: 'Nemlendirici',
    rawIngredientsText:
        'Aqua, Glycerin, Cetearyl Alcohol, Caprylic/Capric Triglyceride, '
        'Cetyl Alcohol, Ceramide NP, Ceramide AP, Ceramide EOP, Cholesterol, '
        'Phytosphingosine, Dimethicone, Sodium Hyaluronate, Phenoxyethanol',
    ingredientNames: [
      'Aqua',
      'Glycerin',
      'Cetearyl Alcohol',
      'Caprylic/Capric Triglyceride',
      'Cetyl Alcohol',
      'Ceramide NP',
      'Ceramide AP',
      'Ceramide EOP',
      'Cholesterol',
      'Phytosphingosine',
      'Dimethicone',
      'Sodium Hyaluronate',
      'Phenoxyethanol',
    ],
  ),
  Product(
    barcode: '3337875597357',
    name: 'CeraVe PM Facial Moisturizing Lotion',
    brand: 'CeraVe',
    category: 'Nemlendirici',
    rawIngredientsText:
        'Aqua, Glycerin, Caprylic/Capric Triglyceride, Niacinamide, '
        'Cetearyl Alcohol, Ceramide NP, Ceramide AP, Ceramide EOP, '
        'Sodium Hyaluronate, Dimethicone, Phenoxyethanol',
    ingredientNames: [
      'Aqua',
      'Glycerin',
      'Caprylic/Capric Triglyceride',
      'Niacinamide',
      'Cetearyl Alcohol',
      'Ceramide NP',
      'Ceramide AP',
      'Ceramide EOP',
      'Sodium Hyaluronate',
      'Dimethicone',
      'Phenoxyethanol',
    ],
  ),
  Product(
    barcode: '3337875743518',
    name: 'Cicaplast Baume B5+',
    brand: 'La Roche-Posay',
    category: 'Nemlendirici',
    rawIngredientsText:
        'Aqua, Glycerin, Panthenol, Butyrospermum Parkii Butter, '
        'Madecassoside, Centella Asiatica Extract, Dimethicone, Zinc Oxide',
    ingredientNames: [
      'Aqua',
      'Glycerin',
      'Panthenol',
      'Butyrospermum Parkii Butter',
      'Madecassoside',
      'Centella Asiatica Extract',
      'Dimethicone',
      'Zinc Oxide',
    ],
  ),
  Product(
    barcode: '3574661515557',
    name: 'Hydro Boost Water Gel',
    brand: 'Neutrogena',
    category: 'Nemlendirici',
    rawIngredientsText:
        'Aqua, Dimethicone, Glycerin, Sodium Hyaluronate, Butylene Glycol, '
        'Parfum, Phenoxyethanol',
    ingredientNames: [
      'Aqua',
      'Dimethicone',
      'Glycerin',
      'Sodium Hyaluronate',
      'Butylene Glycol',
      'Parfum',
      'Phenoxyethanol',
    ],
  ),
  Product(
    barcode: '3282770149258',
    name: 'Tolérance Control Yatıştırıcı Krem',
    brand: 'Avène',
    category: 'Nemlendirici',
    rawIngredientsText:
        'Aqua, Caprylic/Capric Triglyceride, Glycerin, Squalane, '
        'Butyrospermum Parkii Butter, Cetearyl Alcohol, Bisabolol',
    ingredientNames: [
      'Aqua',
      'Caprylic/Capric Triglyceride',
      'Glycerin',
      'Squalane',
      'Butyrospermum Parkii Butter',
      'Cetearyl Alcohol',
      'Bisabolol',
    ],
  ),
  Product(
    barcode: '8437011329346',
    name: 'Hydra-Sensitive Bariyer Kremi',
    brand: 'Babe',
    category: 'Nemlendirici',
    rawIngredientsText:
        'Aqua, Glycerin, Squalane, Panthenol, Centella Asiatica Extract, '
        'Allantoin, Ceramide NP, 1,2-Hexanediol',
    ingredientNames: [
      'Aqua',
      'Glycerin',
      'Squalane',
      'Panthenol',
      'Centella Asiatica Extract',
      'Allantoin',
      'Ceramide NP',
      '1,2-Hexanediol',
    ],
  ),
  Product(
    barcode: '8681290410124',
    name: 'Niacinamide Bariyer Onarıcı Krem',
    brand: 'Dermoskin',
    category: 'Nemlendirici',
    rawIngredientsText:
        'Aqua, Glycerin, Niacinamide, Panthenol, Ceramide NP, Shea Butter, '
        'Tocopherol, Allantoin, 1,2-Hexanediol',
    ingredientNames: [
      'Aqua',
      'Glycerin',
      'Niacinamide',
      'Panthenol',
      'Ceramide NP',
      'Shea Butter',
      'Tocopherol',
      'Allantoin',
      '1,2-Hexanediol',
    ],
  ),
  Product(
    barcode: '8809598450974',
    name: 'Advanced Snail 92 All in One Cream',
    brand: 'COSRX',
    category: 'Nemlendirici',
    rawIngredientsText:
        'Snail Secretion Filtrate, Aqua, Glycerin, Butylene Glycol, '
        'Sodium Hyaluronate, Panthenol, Allantoin, 1,2-Hexanediol',
    ingredientNames: [
      'Snail Secretion Filtrate',
      'Aqua',
      'Glycerin',
      'Butylene Glycol',
      'Sodium Hyaluronate',
      'Panthenol',
      'Allantoin',
      '1,2-Hexanediol',
    ],
  ),
  Product(
    barcode: '4005900123456',
    name: 'Classic Yoğun Besleyici Krem',
    brand: 'Nivea',
    category: 'Nemlendirici',
    rawIngredientsText:
        'Aqua, Glycerin, Isopropyl Myristate, Cocos Nucifera Oil, Parfum, '
        'Limonene, Linalool, Geraniol, Citronellol, BHT',
    ingredientNames: [
      'Aqua',
      'Glycerin',
      'Isopropyl Myristate',
      'Cocos Nucifera Oil',
      'Parfum',
      'Limonene',
      'Linalool',
      'Geraniol',
      'Citronellol',
      'BHT',
    ],
  ),
  Product(
    barcode: '8682035081111',
    name: 'Üreli Yoğun Nemlendirici Losyon',
    brand: 'The Purest Solutions',
    category: 'Nemlendirici',
    rawIngredientsText:
        'Aqua, Urea, Glycerin, Squalane, Panthenol, Ceramide NP, Ectoin, '
        'Allantoin, 1,2-Hexanediol',
    ingredientNames: [
      'Aqua',
      'Urea',
      'Glycerin',
      'Squalane',
      'Panthenol',
      'Ceramide NP',
      'Ectoin',
      'Allantoin',
      '1,2-Hexanediol',
    ],
  ),

  // --- SERUM ---
  Product(
    barcode: '0769915190311',
    name: 'Niacinamide 10% + Zinc 1%',
    brand: 'The Ordinary',
    category: 'Serum',
    rawIngredientsText:
        'Aqua, Niacinamide, Zinc PCA, Glycerin, Butylene Glycol, '
        '1,2-Hexanediol, Phenoxyethanol',
    ingredientNames: [
      'Aqua',
      'Niacinamide',
      'Zinc PCA',
      'Glycerin',
      'Butylene Glycol',
      '1,2-Hexanediol',
      'Phenoxyethanol',
    ],
  ),
  Product(
    barcode: '0769915190199',
    name: 'Hyaluronic Acid 2% + B5',
    brand: 'The Ordinary',
    category: 'Serum',
    rawIngredientsText:
        'Aqua, Sodium Hyaluronate, Panthenol, Glycerin, Propylene Glycol, '
        '1,2-Hexanediol, Phenoxyethanol',
    ingredientNames: [
      'Aqua',
      'Sodium Hyaluronate',
      'Panthenol',
      'Glycerin',
      'Propylene Glycol',
      '1,2-Hexanediol',
      'Phenoxyethanol',
    ],
  ),
  Product(
    barcode: '0769915190540',
    name: 'Azelaic Acid Suspension',
    brand: 'The Ordinary',
    category: 'Serum',
    rawIngredientsText:
        'Aqua, Azelaic Acid, Dimethicone, Glycerin, Tocopherol, '
        '1,2-Hexanediol',
    ingredientNames: [
      'Aqua',
      'Azelaic Acid',
      'Dimethicone',
      'Glycerin',
      'Tocopherol',
      '1,2-Hexanediol',
    ],
  ),
  Product(
    barcode: '3337875684125',
    name: 'Minéral 89 Günlük Güçlendirici Serum',
    brand: 'Vichy',
    category: 'Serum',
    rawIngredientsText:
        'Aqua, Glycerin, Butylene Glycol, Sodium Hyaluronate, '
        'Caprylic/Capric Triglyceride, 1,2-Hexanediol',
    ingredientNames: [
      'Aqua',
      'Glycerin',
      'Butylene Glycol',
      'Sodium Hyaluronate',
      'Caprylic/Capric Triglyceride',
      '1,2-Hexanediol',
    ],
  ),
  Product(
    barcode: '8682035081227',
    name: 'C Vitamini Aydınlatıcı Serum',
    brand: 'The Purest Solutions',
    category: 'Serum',
    rawIngredientsText:
        'Aqua, Ascorbic Acid, Glycerin, Sodium Hyaluronate, Tocopherol, '
        'Tranexamic Acid, Panthenol, 1,2-Hexanediol',
    ingredientNames: [
      'Aqua',
      'Ascorbic Acid',
      'Glycerin',
      'Sodium Hyaluronate',
      'Tocopherol',
      'Tranexamic Acid',
      'Panthenol',
      '1,2-Hexanediol',
    ],
  ),
  Product(
    barcode: '8683249011018',
    name: 'Centella & Beta-Glukan Yatıştırıcı Serum',
    brand: 'Maruderm',
    category: 'Serum',
    rawIngredientsText:
        'Aqua, Centella Asiatica Extract, Beta-Glucan, Madecassoside, '
        'Panthenol, Glycerin, Allantoin, 1,2-Hexanediol',
    ingredientNames: [
      'Aqua',
      'Centella Asiatica Extract',
      'Beta-Glucan',
      'Madecassoside',
      'Panthenol',
      'Glycerin',
      'Allantoin',
      '1,2-Hexanediol',
    ],
  ),
  Product(
    barcode: '8681925601014',
    name: 'Retinol 0.3% Gece Yenileme Serumu',
    brand: 'Sinoz',
    category: 'Serum',
    rawIngredientsText:
        'Aqua, Squalane, Glycerin, Retinol, Tocopherol, Ceramide NP, '
        'Caprylic/Capric Triglyceride, Phenoxyethanol',
    ingredientNames: [
      'Aqua',
      'Squalane',
      'Glycerin',
      'Retinol',
      'Tocopherol',
      'Ceramide NP',
      'Caprylic/Capric Triglyceride',
      'Phenoxyethanol',
    ],
  ),
  Product(
    barcode: '3600542442015',
    name: 'Vitamin C Parlaklık Serumu',
    brand: 'Garnier',
    category: 'Serum',
    rawIngredientsText:
        'Aqua, Glycerin, Alcohol Denat., Niacinamide, Salicylic Acid, '
        'Citrus Limon Peel Oil, Parfum, Limonene, Linalool',
    ingredientNames: [
      'Aqua',
      'Glycerin',
      'Alcohol Denat.',
      'Niacinamide',
      'Salicylic Acid',
      'Citrus Limon Peel Oil',
      'Parfum',
      'Limonene',
      'Linalool',
    ],
  ),

  // --- GÜNEŞ KREMİ ---
  Product(
    barcode: '3337875797597',
    name: 'Anthelios UVMune 400 Invisible Fluid SPF 50+',
    brand: 'La Roche-Posay',
    category: 'Güneş Kremi',
    rawIngredientsText:
        'Aqua, Alcohol Denat., Glycerin, Tocopherol, Ethylhexyl Methoxycinnamate, '
        'Caprylic/Capric Triglyceride, 1,2-Hexanediol',
    ingredientNames: [
      'Aqua',
      'Alcohol Denat.',
      'Glycerin',
      'Tocopherol',
      'Ethylhexyl Methoxycinnamate',
      'Caprylic/Capric Triglyceride',
      '1,2-Hexanediol',
    ],
  ),
  Product(
    barcode: '3401360208926',
    name: 'Photoderm Aquafluide SPF 50+',
    brand: 'Bioderma',
    category: 'Güneş Kremi',
    rawIngredientsText:
        'Aqua, Glycerin, Zinc Oxide, Ectoin, Tocopherol, Butylene Glycol, '
        '1,2-Hexanediol',
    ingredientNames: [
      'Aqua',
      'Glycerin',
      'Zinc Oxide',
      'Ectoin',
      'Tocopherol',
      'Butylene Glycol',
      '1,2-Hexanediol',
    ],
  ),
  Product(
    barcode: '8681290410551',
    name: 'Ultra Light Mineral Güneş Kremi SPF 50',
    brand: 'Dermoskin',
    category: 'Güneş Kremi',
    rawIngredientsText:
        'Aqua, Zinc Oxide, Titanium Dioxide, Glycerin, Panthenol, '
        'Aloe Barbadensis Leaf Juice, Tocopherol, Bisabolol',
    ingredientNames: [
      'Aqua',
      'Zinc Oxide',
      'Titanium Dioxide',
      'Glycerin',
      'Panthenol',
      'Aloe Barbadensis Leaf Juice',
      'Tocopherol',
      'Bisabolol',
    ],
  ),
  Product(
    barcode: '4103040012340',
    name: 'Multi Protect Sun Lotion SPF 50',
    brand: 'Sebamed',
    category: 'Güneş Kremi',
    rawIngredientsText:
        'Aqua, Glycerin, Oxybenzone, Ethylhexyl Methoxycinnamate, '
        'Parfum, Propylparaben, BHT',
    ingredientNames: [
      'Aqua',
      'Glycerin',
      'Oxybenzone',
      'Ethylhexyl Methoxycinnamate',
      'Parfum',
      'Propylparaben',
      'BHT',
    ],
  ),
  Product(
    barcode: '8437011329988',
    name: 'Super Fluid Mattifying SPF 50',
    brand: 'Babe',
    category: 'Güneş Kremi',
    rawIngredientsText:
        'Aqua, Glycerin, Niacinamide, Zinc Oxide, Squalane, '
        'Camellia Sinensis Leaf Extract, Tocopherol, 1,2-Hexanediol',
    ingredientNames: [
      'Aqua',
      'Glycerin',
      'Niacinamide',
      'Zinc Oxide',
      'Squalane',
      'Camellia Sinensis Leaf Extract',
      'Tocopherol',
      '1,2-Hexanediol',
    ],
  ),

  // --- TONİK ---
  Product(
    barcode: '0769915190700',
    name: 'Glycolic Acid 7% Toning Solution',
    brand: 'The Ordinary',
    category: 'Tonik',
    rawIngredientsText:
        'Aqua, Glycolic Acid, Aloe Barbadensis Leaf Juice, Glycerin, '
        'Propylene Glycol, 1,2-Hexanediol',
    ingredientNames: [
      'Aqua',
      'Glycolic Acid',
      'Aloe Barbadensis Leaf Juice',
      'Glycerin',
      'Propylene Glycol',
      '1,2-Hexanediol',
    ],
  ),
  Product(
    barcode: '8682035081333',
    name: 'Gözenek Sıkılaştırıcı BHA Tonik',
    brand: 'The Purest Solutions',
    category: 'Tonik',
    rawIngredientsText:
        'Aqua, Salicylic Acid, Niacinamide, Zinc PCA, Glycerin, Panthenol, '
        'Camellia Sinensis Leaf Extract, 1,2-Hexanediol',
    ingredientNames: [
      'Aqua',
      'Salicylic Acid',
      'Niacinamide',
      'Zinc PCA',
      'Glycerin',
      'Panthenol',
      'Camellia Sinensis Leaf Extract',
      '1,2-Hexanediol',
    ],
  ),
  Product(
    barcode: '3282770140118',
    name: 'Gentle Yatıştırıcı Tonik',
    brand: 'Avène',
    category: 'Tonik',
    rawIngredientsText:
        'Aqua, Glycerin, Aloe Barbadensis Leaf Juice, Allantoin, Bisabolol, '
        'Beta-Glucan, 1,2-Hexanediol',
    ingredientNames: [
      'Aqua',
      'Glycerin',
      'Aloe Barbadensis Leaf Juice',
      'Allantoin',
      'Bisabolol',
      'Beta-Glucan',
      '1,2-Hexanediol',
    ],
  ),

  // --- PEELING ---
  Product(
    barcode: '8683249011223',
    name: 'AHA 10% + BHA 2% Peeling Solüsyonu',
    brand: 'Maruderm',
    category: 'Peeling',
    rawIngredientsText:
        'Aqua, Glycolic Acid, Lactic Acid, Salicylic Acid, Glycerin, '
        'Centella Asiatica Extract, Panthenol, 1,2-Hexanediol',
    ingredientNames: [
      'Aqua',
      'Glycolic Acid',
      'Lactic Acid',
      'Salicylic Acid',
      'Glycerin',
      'Centella Asiatica Extract',
      'Panthenol',
      '1,2-Hexanediol',
    ],
  ),
  Product(
    barcode: '3574661515991',
    name: 'Clear & Defend Arındırıcı Peeling Jel',
    brand: 'Neutrogena',
    category: 'Peeling',
    rawIngredientsText:
        'Aqua, Sodium Laureth Sulfate, Salicylic Acid, Alcohol Denat., '
        'Menthol, Parfum, Limonene, DMDM Hydantoin',
    ingredientNames: [
      'Aqua',
      'Sodium Laureth Sulfate',
      'Salicylic Acid',
      'Alcohol Denat.',
      'Menthol',
      'Parfum',
      'Limonene',
      'DMDM Hydantoin',
    ],
  ),

  // --- GÖZ KREMİ ---
  Product(
    barcode: '0769915190816',
    name: 'Caffeine Solution 5% + EGCG',
    brand: 'The Ordinary',
    category: 'Göz Kremi',
    rawIngredientsText:
        'Aqua, Caffeine, Camellia Sinensis Leaf Extract, Glycerin, '
        'Butylene Glycol, Lactic Acid, 1,2-Hexanediol',
    ingredientNames: [
      'Aqua',
      'Caffeine',
      'Camellia Sinensis Leaf Extract',
      'Glycerin',
      'Butylene Glycol',
      'Lactic Acid',
      '1,2-Hexanediol',
    ],
  ),
  Product(
    barcode: '3337875743990',
    name: 'Eye Repair Cream',
    brand: 'CeraVe',
    category: 'Göz Kremi',
    rawIngredientsText:
        'Aqua, Niacinamide, Glycerin, Ceramide NP, Ceramide AP, Ceramide EOP, '
        'Sodium Hyaluronate, Squalane, Tocopherol, 1,2-Hexanediol',
    ingredientNames: [
      'Aqua',
      'Niacinamide',
      'Glycerin',
      'Ceramide NP',
      'Ceramide AP',
      'Ceramide EOP',
      'Sodium Hyaluronate',
      'Squalane',
      'Tocopherol',
      '1,2-Hexanediol',
    ],
  ),

  // --- MASKE ---
  Product(
    barcode: '8681925601557',
    name: 'Yatıştırıcı Cica & Aloe Gece Maskesi',
    brand: 'Sinoz',
    category: 'Maske',
    rawIngredientsText:
        'Aqua, Glycerin, Aloe Barbadensis Leaf Juice, Centella Asiatica Extract, '
        'Madecassoside, Panthenol, Allantoin, Sodium Hyaluronate, 1,2-Hexanediol',
    ingredientNames: [
      'Aqua',
      'Glycerin',
      'Aloe Barbadensis Leaf Juice',
      'Centella Asiatica Extract',
      'Madecassoside',
      'Panthenol',
      'Allantoin',
      'Sodium Hyaluronate',
      '1,2-Hexanediol',
    ],
  ),
];
