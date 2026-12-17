import 'package:flutter/material.dart';

class ExpenseItem {
  final String name;
  final String svgPath;
  final IconData? iconData;

  const ExpenseItem({
    required this.name,
    required this.svgPath,
    this.iconData,
  });
}

class ExpenseCategory {
  final String name;
  final Color color;
  final List<ExpenseItem> items;

  const ExpenseCategory({
    required this.name,
    required this.color,
    required this.items,
  });

  static const List<ExpenseCategory> categories = [
    ExpenseCategory(
      name: 'Entertainment',
      color: Color(0xFF8B5CF6), // Purple
      items: [
        ExpenseItem(
          name: 'Events & shows',
          svgPath: 'assets/icons/entertainment_other.svg',
          iconData: Icons.confirmation_number_rounded,
        ),
        ExpenseItem(name: 'Games', svgPath: 'assets/icons/entertainment_games.svg'),
        ExpenseItem(name: 'Movies', svgPath: 'assets/icons/entertainment_movies.svg'),
        ExpenseItem(name: 'Music', svgPath: 'assets/icons/entertainment_music.svg'),
        ExpenseItem(
          name: 'Sports',
          svgPath: 'assets/icons/entertainment_sports.svg',
          iconData: Icons.sports_soccer_rounded,
        ),
        ExpenseItem(
          name: 'Subscriptions',
          svgPath: 'assets/icons/entertainment_other.svg',
          iconData: Icons.subscriptions_rounded,
        ),
        ExpenseItem(name: 'Other', svgPath: 'assets/icons/entertainment_other.svg'),
      ],
    ),
    ExpenseCategory(
      name: 'Food and drink',
      color: Color(0xFF10B981), // Green
      items: [
        ExpenseItem(name: 'Dining out', svgPath: 'assets/icons/food_dining_out.svg'),
        ExpenseItem(name: 'Drinks', svgPath: 'assets/icons/food_liquor.svg'),
        ExpenseItem(
          name: 'Food delivery',
          svgPath: 'assets/icons/food_dining_out.svg',
          iconData: Icons.delivery_dining_rounded,
        ),
        ExpenseItem(name: 'Groceries', svgPath: 'assets/icons/food_groceries.svg'),
        ExpenseItem(
          name: 'Snacks & sweets',
          svgPath: 'assets/icons/food_snacks_sweets.svg',
        ),
        ExpenseItem(
          name: 'Tea / Coffee',
          svgPath: 'assets/icons/food_dining_out.svg',
          iconData: Icons.local_cafe_rounded,
        ),
        ExpenseItem(
          name: 'Other',
          svgPath: 'assets/icons/food_dining_out.svg',
          iconData: Icons.more_horiz_rounded,
        ),
      ],
    ),
    ExpenseCategory(
      name: 'Home',
      color: Color(0xFFF59E0B), // Orange
      items: [
        ExpenseItem(name: 'Electronics', svgPath: 'assets/icons/home_electronics.svg'),
        ExpenseItem(
          name: 'Furniture',
          svgPath: 'assets/icons/home_furniture.svg',
          iconData: Icons.weekend_rounded,
        ),
        ExpenseItem(
          name: 'Household supplies',
          svgPath: 'assets/icons/home_household_supplies.svg',
          iconData: Icons.cleaning_services_rounded,
        ),
        ExpenseItem(name: 'Maintenance', svgPath: 'assets/icons/home_maintenance.svg'),
        ExpenseItem(name: 'Mortgage', svgPath: 'assets/icons/home_mortgage.svg'),
        ExpenseItem(
          name: 'Pets',
          svgPath: 'assets/icons/home_pets.svg',
          iconData: Icons.pets_rounded,
        ),
        ExpenseItem(name: 'Rent', svgPath: 'assets/icons/home_rent.svg'),
        ExpenseItem(name: 'Services', svgPath: 'assets/icons/home_services.svg'),
        ExpenseItem(
          name: 'Other',
          svgPath: 'assets/icons/home_other.svg',
          iconData: Icons.more_horiz_rounded,
        ),
      ],
    ),
    ExpenseCategory(
      name: 'Life',
      color: Color(0xFFEF4444), // Red
      items: [
        ExpenseItem(
          name: 'Childcare',
          svgPath: 'assets/icons/life_childcare.svg',
          iconData: Icons.child_care_rounded,
        ),
        ExpenseItem(
          name: 'Clothing',
          svgPath: 'assets/icons/life_clothing.svg',
          iconData: Icons.checkroom_rounded,
        ),
        ExpenseItem(
          name: 'Donations',
          svgPath: 'assets/icons/life_gifts.svg',
          iconData: Icons.volunteer_activism_rounded,
        ),
        ExpenseItem(
          name: 'Education',
          svgPath: 'assets/icons/life_education.svg',
          iconData: Icons.school_rounded,
        ),
        ExpenseItem(
          name: 'Gifts',
          svgPath: 'assets/icons/life_gifts.svg',
          iconData: Icons.card_giftcard_rounded,
        ),
        ExpenseItem(name: 'Insurance', svgPath: 'assets/icons/life_insurance.svg'),
        ExpenseItem(name: 'Medical expenses', svgPath: 'assets/icons/life_medical_expenses.svg'),
        ExpenseItem(
          name: 'Personal care',
          svgPath: 'assets/icons/life_clothing.svg',
          iconData: Icons.spa_rounded,
        ),
        ExpenseItem(
          name: 'Shopping',
          svgPath: 'assets/icons/life_clothing.svg',
          iconData: Icons.shopping_bag_rounded,
        ),
        ExpenseItem(
          name: 'Stationery',
          svgPath: 'assets/icons/life_education.svg',
          iconData: Icons.edit_note_rounded,
        ),
        ExpenseItem(name: 'Taxes', svgPath: 'assets/icons/life_taxes.svg'),
        ExpenseItem(
          name: 'Other',
          svgPath: 'assets/icons/life_clothing.svg',
          iconData: Icons.more_horiz_rounded,
        ),
      ],
    ),
    ExpenseCategory(
      name: 'Transportation',
      color: Color(0xFF3B82F6), // Blue
      items: [
        ExpenseItem(name: 'Bicycle', svgPath: 'assets/icons/transportation_bicycle.svg'),
        ExpenseItem(
          name: 'Bus',
          svgPath: 'assets/icons/transportation_bus_train.svg',
          iconData: Icons.directions_bus_rounded,
        ),
        ExpenseItem(
          name: 'Train',
          svgPath: 'assets/icons/transportation_bus_train.svg',
          iconData: Icons.train_rounded,
        ),
        ExpenseItem(name: 'Car', svgPath: 'assets/icons/transportation_car.svg'),
        ExpenseItem(
          name: 'Gas/fuel',
          svgPath: 'assets/icons/transportation_gas_fuel.svg',
          iconData: Icons.local_gas_station_rounded,
        ),
        ExpenseItem(name: 'Hotel', svgPath: 'assets/icons/transportation_hotel.svg'),
        ExpenseItem(name: 'Parking', svgPath: 'assets/icons/transportation_parking.svg'),
        ExpenseItem(name: 'Plane', svgPath: 'assets/icons/transportation_plane.svg'),
        ExpenseItem(
          name: 'Scooter / Bike',
          svgPath: 'assets/icons/transportation_bicycle.svg',
          iconData: Icons.two_wheeler_rounded,
        ),
        ExpenseItem(name: 'Taxi', svgPath: 'assets/icons/transportation_taxi.svg'),
        ExpenseItem(
          name: 'Tolls & tickets',
          svgPath: 'assets/icons/transportation_parking.svg',
          iconData: Icons.toll_rounded,
        ),
        ExpenseItem(
          name: 'Other',
          svgPath: 'assets/icons/transportation_car.svg',
          iconData: Icons.more_horiz_rounded,
        ),
      ],
    ),
    ExpenseCategory(
      name: 'Uncategorized',
      color: Color(0xFF9CA3AF), // Grey
      items: [
        ExpenseItem(name: 'General', svgPath: 'assets/icons/uncategorized_general.svg'),
      ],
    ),
    ExpenseCategory(
      name: 'Utilities',
      color: Color(0xFF06B6D4), // Cyan/Teal
      items: [
        ExpenseItem(name: 'Cleaning', svgPath: 'assets/icons/utilities_cleaning.svg'),
        ExpenseItem(name: 'Electricity', svgPath: 'assets/icons/utilities_electricity.svg'),
        ExpenseItem(
          name: 'Heat/gas',
          svgPath: 'assets/icons/utilities_heat_gas.svg',
          iconData: Icons.local_fire_department_rounded,
        ),
        ExpenseItem(name: 'Trash', svgPath: 'assets/icons/utilities_trash.svg'),
        ExpenseItem(name: 'TV/Phone/Internet', svgPath: 'assets/icons/utilities_tv_phone_internet.svg'),
        ExpenseItem(
          name: 'Water',
          svgPath: 'assets/icons/utilities_water.svg',
          iconData: Icons.water_drop_rounded,
        ),
        ExpenseItem(name: 'Other', svgPath: 'assets/icons/utilities_other.svg'),
      ],
    ),
  ];

  static const Set<String> _broadUmbrellaItems = {
    'Shopping',
    'Dining out',
    'Tolls & tickets',
    'General',
    'Other',
  };

  static const Map<String, String> _keywordAliases = {
    // Entertainment
    'event': 'Events & shows',
    'events': 'Events & shows',
    'show': 'Events & shows',
    'shows': 'Events & shows',
    'concert': 'Events & shows',
    'concerts': 'Events & shows',
    'standup': 'Events & shows',
    'comedy': 'Events & shows',
    'festival': 'Events & shows',
    'fair': 'Events & shows',
    'museum': 'Events & shows',
    'zoo': 'Events & shows',
    'game': 'Games',
    'games': 'Games',
    'gaming': 'Games',
    'playstation': 'Games',
    'xbox': 'Games',
    'steam': 'Games',
    'movie': 'Movies',
    'movies': 'Movies',
    'cinema': 'Movies',
    'theatre': 'Movies',
    'theater': 'Movies',
    'pvr': 'Movies',
    'inox': 'Movies',
    'film': 'Movies',
    'music': 'Music',
    'song': 'Music',
    'sport': 'Sports',
    'sports': 'Sports',
    'gym': 'Sports',
    'cricket': 'Sports',
    'football': 'Sports',
    'badminton': 'Sports',
    'turf': 'Sports',
    'subscription': 'Subscriptions',
    'subscriptions': 'Subscriptions',
    'netflix': 'Subscriptions',
    'prime': 'Subscriptions',
    'hotstar': 'Subscriptions',
    'spotify': 'Subscriptions',
    'youtube': 'Subscriptions',
    'ott': 'Subscriptions',
    'icloud': 'Subscriptions',
    'chatgpt': 'Subscriptions',

    // Food and drink
    'dining': 'Dining out',
    'dinner': 'Dining out',
    'lunch': 'Dining out',
    'breakfast': 'Dining out',
    'brunch': 'Dining out',
    'restaurant': 'Dining out',
    'dhaba': 'Dining out',
    'hotel dinner': 'Dining out',
    'food': 'Dining out',
    'meal': 'Dining out',
    'meals': 'Dining out',
    'thali': 'Dining out',
    'delivery': 'Food delivery',
    'food delivery': 'Food delivery',
    'zomato': 'Food delivery',
    'swiggy': 'Food delivery',
    'takeout': 'Food delivery',
    'takeaway': 'Food delivery',
    'pizza': 'Food delivery',
    'dominos': 'Food delivery',
    'burger': 'Food delivery',
    'kfc': 'Food delivery',
    'mcdonalds': 'Food delivery',
    'biryani': 'Food delivery',
    'grocery': 'Groceries',
    'groceries': 'Groceries',
    'vegetable': 'Groceries',
    'vegetables': 'Groceries',
    'veggies': 'Groceries',
    'milk': 'Groceries',
    'bread': 'Groceries',
    'eggs': 'Groceries',
    'fruit': 'Groceries',
    'fruits': 'Groceries',
    'supermarket': 'Groceries',
    'blinkit': 'Groceries',
    'zepto': 'Groceries',
    'instamart': 'Groceries',
    'liquor': 'Drinks',
    'drink': 'Drinks',
    'drinks': 'Drinks',
    'alcohol': 'Drinks',
    'beer': 'Drinks',
    'wine': 'Drinks',
    'whisky': 'Drinks',
    'whiskey': 'Drinks',
    'vodka': 'Drinks',
    'pub': 'Drinks',
    'bar': 'Drinks',
    'juice': 'Drinks',
    'juices': 'Drinks',
    'shake': 'Drinks',
    'milkshake': 'Drinks',
    'lassi': 'Drinks',
    'soda': 'Drinks',
    'cola': 'Drinks',
    'coke': 'Drinks',
    'pepsi': 'Drinks',
    'cold drink': 'Drinks',
    'mocktail': 'Drinks',
    'cocktail': 'Drinks',
    'lemonade': 'Drinks',
    'mojito': 'Drinks',
    'smoothie': 'Drinks',
    'sweet': 'Snacks & sweets',
    'sweets': 'Snacks & sweets',
    'mithai': 'Snacks & sweets',
    'dessert': 'Snacks & sweets',
    'desserts': 'Snacks & sweets',
    'ice cream': 'Snacks & sweets',
    'icecream': 'Snacks & sweets',
    'gelato': 'Snacks & sweets',
    'cake': 'Snacks & sweets',
    'cupcake': 'Snacks & sweets',
    'cupcakes': 'Snacks & sweets',
    'muffin': 'Snacks & sweets',
    'donut': 'Snacks & sweets',
    'pastry': 'Snacks & sweets',
    'bakery': 'Snacks & sweets',
    'snack': 'Snacks & sweets',
    'snacks': 'Snacks & sweets',
    'chaat': 'Snacks & sweets',
    'samosa': 'Snacks & sweets',
    'kachori': 'Snacks & sweets',
    'jalebi': 'Snacks & sweets',
    'ladoo': 'Snacks & sweets',
    'laddu': 'Snacks & sweets',
    'barfi': 'Snacks & sweets',
    'rasgulla': 'Snacks & sweets',
    'gulab': 'Snacks & sweets',
    'chocolate': 'Snacks & sweets',
    'chocolates': 'Snacks & sweets',
    'cookie': 'Snacks & sweets',
    'cookies': 'Snacks & sweets',
    'biscuit': 'Snacks & sweets',
    'biscuits': 'Snacks & sweets',
    'chips': 'Snacks & sweets',
    'momo': 'Snacks & sweets',
    'momos': 'Snacks & sweets',
    'pani puri': 'Snacks & sweets',
    'panipuri': 'Snacks & sweets',
    'golgappa': 'Snacks & sweets',
    'dahi': 'Snacks & sweets',
    'balle': 'Snacks & sweets',
    'bhalla': 'Snacks & sweets',
    'tea': 'Tea / Coffee',
    'chai': 'Tea / Coffee',
    'coffee': 'Tea / Coffee',
    'cafe': 'Tea / Coffee',
    'latte': 'Tea / Coffee',
    'espresso': 'Tea / Coffee',
    'cappuccino': 'Tea / Coffee',
    'starbucks': 'Tea / Coffee',
    'boba': 'Tea / Coffee',

    // Home
    'electronic': 'Electronics',
    'electronics': 'Electronics',
    'laptop': 'Electronics',
    'charger': 'Electronics',
    'headphones': 'Electronics',
    'earphones': 'Electronics',
    'cable': 'Electronics',
    'gadget': 'Electronics',
    'gadgets': 'Electronics',
    'sofa': 'Furniture',
    'chair': 'Furniture',
    'table': 'Furniture',
    'bed': 'Furniture',
    'desk': 'Furniture',
    'cupboard': 'Furniture',
    'wardrobe': 'Furniture',
    'household': 'Household supplies',
    'supplies': 'Household supplies',
    'detergent': 'Household supplies',
    'utensils': 'Household supplies',
    'maintenance': 'Maintenance',
    'repair': 'Maintenance',
    'plumber': 'Maintenance',
    'electrician': 'Maintenance',
    'pet': 'Pets',
    'pets': 'Pets',
    'pet food': 'Pets',
    'dog food': 'Pets',
    'cat food': 'Pets',
    'dog': 'Pets',
    'cat': 'Pets',
    'vet': 'Pets',
    'service': 'Services',
    'services': 'Services',

    // Life
    'child': 'Childcare',
    'childcare': 'Childcare',
    'daycare': 'Childcare',
    'baby': 'Childcare',
    'diaper': 'Childcare',
    'diapers': 'Childcare',
    'cloth': 'Clothing',
    'cloths': 'Clothing',
    'clothes': 'Clothing',
    'clothing': 'Clothing',
    'shirt': 'Clothing',
    'shirts': 'Clothing',
    'tshirt': 'Clothing',
    't shirt': 'Clothing',
    'jeans': 'Clothing',
    'pants': 'Clothing',
    'trousers': 'Clothing',
    'shoes': 'Clothing',
    'sneakers': 'Clothing',
    'sandals': 'Clothing',
    'dress': 'Clothing',
    'kurta': 'Clothing',
    'saree': 'Clothing',
    'jacket': 'Clothing',
    'hoodie': 'Clothing',
    'myntra': 'Clothing',
    'ajio': 'Clothing',
    'zara': 'Clothing',
    'donation': 'Donations',
    'donations': 'Donations',
    'donate': 'Donations',
    'charity': 'Donations',
    'temple': 'Donations',
    'prasad': 'Donations',
    'school': 'Education',
    'college': 'Education',
    'tuition': 'Education',
    'course': 'Education',
    'fees': 'Education',
    'exam': 'Education',
    'textbook': 'Education',
    'books': 'Education',
    'gift': 'Gifts',
    'gifts': 'Gifts',
    'present': 'Gifts',
    'birthday': 'Gifts',
    'medical': 'Medical expenses',
    'medicine': 'Medical expenses',
    'medicines': 'Medical expenses',
    'doctor': 'Medical expenses',
    'clinic': 'Medical expenses',
    'pharmacy': 'Medical expenses',
    'hospital': 'Medical expenses',
    'tablet': 'Medical expenses',
    'salon': 'Personal care',
    'haircut': 'Personal care',
    'barber': 'Personal care',
    'spa': 'Personal care',
    'grooming': 'Personal care',
    'skincare': 'Personal care',
    'sunscreen': 'Personal care',
    'shampoo': 'Personal care',
    'soap': 'Personal care',
    'toothpaste': 'Personal care',
    'cosmetics': 'Personal care',
    'perfume': 'Personal care',
    'shop': 'Shopping',
    'shopping': 'Shopping',
    'mall': 'Shopping',
    'market': 'Shopping',
    'amazon': 'Shopping',
    'flipkart': 'Shopping',
    'meesho': 'Shopping',
    'nykaa': 'Shopping',
    'bag': 'Shopping',
    'bags': 'Shopping',
    'backpack': 'Shopping',
    'watch': 'Shopping',
    'sunglasses': 'Shopping',
    'accessories': 'Shopping',
    'stationary': 'Stationery',
    'stationery': 'Stationery',
    'stationaries': 'Stationery',
    'pen': 'Stationery',
    'pens': 'Stationery',
    'pencil': 'Stationery',
    'pencils': 'Stationery',
    'notebook': 'Stationery',
    'notebooks': 'Stationery',
    'diary': 'Stationery',
    'paper': 'Stationery',
    'stapler': 'Stationery',
    'marker': 'Stationery',
    'highlighter': 'Stationery',
    'folder': 'Stationery',
    'print': 'Stationery',
    'printout': 'Stationery',
    'xerox': 'Stationery',
    'photocopy': 'Stationery',
    'tax': 'Taxes',
    'taxes': 'Taxes',

    // Transportation
    'bike': 'Bicycle',
    'cycle': 'Bicycle',
    'bicycle': 'Bicycle',
    'bus/train': 'Bus',
    'metro': 'Train',
    'rail': 'Train',
    'railway': 'Train',
    'subway': 'Train',
    'irctc': 'Train',
    'petrol': 'Gas/fuel',
    'diesel': 'Gas/fuel',
    'fuel': 'Gas/fuel',
    'cng': 'Gas/fuel',
    'gasoline': 'Gas/fuel',
    'stay': 'Hotel',
    'hotel': 'Hotel',
    'oyo': 'Hotel',
    'airbnb': 'Hotel',
    'hostel': 'Hotel',
    'resort': 'Hotel',
    'flight': 'Plane',
    'flights': 'Plane',
    'airline': 'Plane',
    'airport': 'Plane',
    'indigo': 'Plane',
    'scooter': 'Scooter / Bike',
    'scooty': 'Scooter / Bike',
    'activa': 'Scooter / Bike',
    'motorbike': 'Scooter / Bike',
    'rapido': 'Scooter / Bike',
    'cab': 'Taxi',
    'uber': 'Taxi',
    'ola': 'Taxi',
    'auto': 'Taxi',
    'rickshaw': 'Taxi',
    'toll': 'Tolls & tickets',
    'tolls': 'Tolls & tickets',
    'fastag': 'Tolls & tickets',
    'ticket': 'Tolls & tickets',
    'tickets': 'Tolls & tickets',

    // Utilities
    'clean': 'Cleaning',
    'cleaning': 'Cleaning',
    'laundry': 'Cleaning',
    'maid': 'Cleaning',
    'electric': 'Electricity',
    'electricity': 'Electricity',
    'power': 'Electricity',
    'heat': 'Heat/gas',
    'heater': 'Heat/gas',
    'heating': 'Heat/gas',
    'cooking gas': 'Heat/gas',
    'lpg': 'Heat/gas',
    'cylinder': 'Heat/gas',
    'garbage': 'Trash',
    'trash': 'Trash',
    'tv': 'TV/Phone/Internet',
    'television': 'TV/Phone/Internet',
    'phone': 'TV/Phone/Internet',
    'mobile': 'TV/Phone/Internet',
    'internet': 'TV/Phone/Internet',
    'wifi': 'TV/Phone/Internet',
    'broadband': 'TV/Phone/Internet',
    'fiber': 'TV/Phone/Internet',
    'recharge': 'TV/Phone/Internet',
    'jio': 'TV/Phone/Internet',
    'airtel': 'TV/Phone/Internet',
  };

  static ExpenseItem? _findExactByName(String exactName) {
    final target = exactName.toLowerCase();
    for (final category in categories) {
      for (final item in category.items) {
        if (item.name.toLowerCase() == target) {
          return item;
        }
      }
    }
    return null;
  }

  static ExpenseItem? findItemByName(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return null;

    final lowerName = trimmed.toLowerCase();

    // 1. Exact item name match (preserves saved/deserialized names).
    final exact = _findExactByName(lowerName);
    if (exact != null) return exact;

    // 2. Match slash-separated parts of compound category names (e.g. TV / Phone / Internet).
    for (final category in categories) {
      for (final item in category.items) {
        if (!item.name.contains('/')) continue;
        final parts = item.name.toLowerCase().split('/').map((p) => p.trim());
        if (parts.contains(lowerName)) {
          return item;
        }
      }
    }

    // 3. Direct alias match for the full input.
    final directAlias = _keywordAliases[lowerName];
    if (directAlias != null) {
      return _findExactByName(directAlias);
    }

    // 4. Token & 2-word phrase matching across the description.
    //    Specific nouns (e.g. "stationary", "clothes", "sweets") beat umbrella
    //    terms (e.g. "shopping", "food") in phrases like "stationary shopping"
    //    or "shopping for cloths".
    final tokens = RegExp(r'[a-z0-9]+')
        .allMatches(lowerName)
        .map((m) => m.group(0)!)
        .toList();

    for (var i = 0; i + 1 < tokens.length; i++) {
      final pairAlias = _keywordAliases['${tokens[i]} ${tokens[i + 1]}'];
      if (pairAlias != null) {
        return _findExactByName(pairAlias);
      }
    }

    ExpenseItem? fallbackMatch;

    ExpenseItem? matchSingleToken(String token) {
      final tokenExact = _findExactByName(token);
      if (tokenExact != null) return tokenExact;

      for (final category in categories) {
        for (final item in category.items) {
          if (!item.name.contains('/')) continue;
          final parts = item.name.toLowerCase().split('/').map((p) => p.trim());
          if (parts.contains(token)) {
            return item;
          }
        }
      }

      final alias = _keywordAliases[token];
      if (alias != null) {
        return _findExactByName(alias);
      }
      return null;
    }

    for (final token in tokens) {
      var candidate = matchSingleToken(token);
      if (candidate == null && token.length > 3 && token.endsWith('s')) {
        candidate = matchSingleToken(token.substring(0, token.length - 1));
      }
      if (candidate == null) continue;

      if (!_broadUmbrellaItems.contains(candidate.name)) {
        return candidate;
      }
      fallbackMatch ??= candidate;
    }

    return fallbackMatch;
  }

  static ExpenseCategory? getCategoryForItem(ExpenseItem item) {
    for (final category in categories) {
      if (category.items.contains(item)) {
        return category;
      }
    }
    return null;
  }
}
