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
        ExpenseItem(name: 'Games', svgPath: 'assets/icons/entertainment_games.svg'),
        ExpenseItem(name: 'Movies', svgPath: 'assets/icons/entertainment_movies.svg'),
        ExpenseItem(name: 'Music', svgPath: 'assets/icons/entertainment_music.svg'),
        ExpenseItem(name: 'Sports', svgPath: 'assets/icons/entertainment_sports.svg'),
        ExpenseItem(name: 'Other', svgPath: 'assets/icons/entertainment_other.svg'),
      ],
    ),
    ExpenseCategory(
      name: 'Food and drink',
      color: Color(0xFF10B981), // Green
      items: [
        ExpenseItem(name: 'Dining out', svgPath: 'assets/icons/food_dining_out.svg'),
        ExpenseItem(name: 'Groceries', svgPath: 'assets/icons/food_groceries.svg'),
        ExpenseItem(name: 'Liquor', svgPath: 'assets/icons/food_liquor.svg'),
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
        ExpenseItem(name: 'Household supplies', svgPath: 'assets/icons/home_household_supplies.svg'),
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
        ExpenseItem(name: 'Taxes', svgPath: 'assets/icons/life_taxes.svg'),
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
        ExpenseItem(name: 'Taxi', svgPath: 'assets/icons/transportation_taxi.svg'),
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

  static const Map<String, String> _keywordAliases = {
    'game': 'Games',
    'gaming': 'Games',
    'movie': 'Movies',
    'cinema': 'Movies',
    'film': 'Movies',
    'netflix': 'Movies',
    'music': 'Music',
    'spotify': 'Music',
    'concert': 'Music',
    'sport': 'Sports',
    'gym': 'Sports',
    'cricket': 'Sports',
    'football': 'Sports',
    'dining': 'Dining out',
    'dinner': 'Dining out',
    'lunch': 'Dining out',
    'breakfast': 'Dining out',
    'restaurant': 'Dining out',
    'cafe': 'Dining out',
    'coffee': 'Dining out',
    'food': 'Dining out',
    'grocery': 'Groceries',
    'vegetable': 'Groceries',
    'vegetables': 'Groceries',
    'milk': 'Groceries',
    'fruit': 'Groceries',
    'fruits': 'Groceries',
    'drink': 'Liquor',
    'drinks': 'Liquor',
    'alcohol': 'Liquor',
    'beer': 'Liquor',
    'wine': 'Liquor',
    'electronic': 'Electronics',
    'laptop': 'Electronics',
    'charger': 'Electronics',
    'gadget': 'Electronics',
    'sofa': 'Furniture',
    'chair': 'Furniture',
    'table': 'Furniture',
    'bed': 'Furniture',
    'household': 'Household supplies',
    'supplies': 'Household supplies',
    'repair': 'Maintenance',
    'pet': 'Pets',
    'pet food': 'Pets',
    'dog food': 'Pets',
    'cat food': 'Pets',
    'dog': 'Pets',
    'cat': 'Pets',
    'vet': 'Pets',
    'service': 'Services',
    'child': 'Childcare',
    'daycare': 'Childcare',
    'baby': 'Childcare',
    'clothes': 'Clothing',
    'shirt': 'Clothing',
    'shoes': 'Clothing',
    'dress': 'Clothing',
    'school': 'Education',
    'college': 'Education',
    'tuition': 'Education',
    'books': 'Education',
    'gift': 'Gifts',
    'present': 'Gifts',
    'medical': 'Medical expenses',
    'medicine': 'Medical expenses',
    'doctor': 'Medical expenses',
    'pharmacy': 'Medical expenses',
    'hospital': 'Medical expenses',
    'tax': 'Taxes',
    'bike': 'Bicycle',
    'cycle': 'Bicycle',
    'bus/train': 'Bus',
    'metro': 'Train',
    'rail': 'Train',
    'railway': 'Train',
    'subway': 'Train',
    'petrol': 'Gas/fuel',
    'diesel': 'Gas/fuel',
    'fuel': 'Gas/fuel',
    'gasoline': 'Gas/fuel',
    'stay': 'Hotel',
    'flight': 'Plane',
    'airline': 'Plane',
    'airport': 'Plane',
    'cab': 'Taxi',
    'uber': 'Taxi',
    'ola': 'Taxi',
    'auto': 'Taxi',
    'rickshaw': 'Taxi',
    'clean': 'Cleaning',
    'laundry': 'Cleaning',
    'maid': 'Cleaning',
    'electric': 'Electricity',
    'power': 'Electricity',
    'heat': 'Heat/gas',
    'heater': 'Heat/gas',
    'heating': 'Heat/gas',
    'cooking gas': 'Heat/gas',
    'lpg': 'Heat/gas',
    'cylinder': 'Heat/gas',
    'garbage': 'Trash',
    'tv': 'TV/Phone/Internet',
    'television': 'TV/Phone/Internet',
    'phone': 'TV/Phone/Internet',
    'mobile': 'TV/Phone/Internet',
    'internet': 'TV/Phone/Internet',
    'wifi': 'TV/Phone/Internet',
    'broadband': 'TV/Phone/Internet',
    'recharge': 'TV/Phone/Internet',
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

    // 1. Exact item name match (also preserves saved/deserialized names).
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

    // 4. Token-level word matching across the description (forward scan so primary
    //    nouns like "pet food" resolve to Pets cleanly).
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

    for (final token in tokens) {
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
    }

    return null;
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
