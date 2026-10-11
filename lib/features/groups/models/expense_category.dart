import 'package:flutter/material.dart';

class ExpenseItem {
  final String name;
  final String svgPath;

  const ExpenseItem({
    required this.name,
    required this.svgPath,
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
        ExpenseItem(name: 'Furniture', svgPath: 'assets/icons/home_furniture.svg'),
        ExpenseItem(name: 'Household supplies', svgPath: 'assets/icons/home_household_supplies.svg'),
        ExpenseItem(name: 'Maintenance', svgPath: 'assets/icons/home_maintenance.svg'),
        ExpenseItem(name: 'Mortgage', svgPath: 'assets/icons/home_mortgage.svg'),
        ExpenseItem(name: 'Pets', svgPath: 'assets/icons/home_pets.svg'),
        ExpenseItem(name: 'Rent', svgPath: 'assets/icons/home_rent.svg'),
        ExpenseItem(name: 'Services', svgPath: 'assets/icons/home_services.svg'),
        ExpenseItem(name: 'Other', svgPath: 'assets/icons/home_other.svg'),
      ],
    ),
    ExpenseCategory(
      name: 'Life',
      color: Color(0xFFEF4444), // Red
      items: [
        ExpenseItem(name: 'Childcare', svgPath: 'assets/icons/life_childcare.svg'),
        ExpenseItem(name: 'Clothing', svgPath: 'assets/icons/life_clothing.svg'),
        ExpenseItem(name: 'Education', svgPath: 'assets/icons/life_education.svg'),
        ExpenseItem(name: 'Gifts', svgPath: 'assets/icons/life_gifts.svg'),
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
        ExpenseItem(name: 'Bus', svgPath: 'assets/icons/transportation_bus_train.svg'),
        ExpenseItem(name: 'Train', svgPath: 'assets/icons/transportation_bus_train.svg'),
        ExpenseItem(name: 'Bus/train', svgPath: 'assets/icons/transportation_bus_train.svg'),
        ExpenseItem(name: 'Car', svgPath: 'assets/icons/transportation_car.svg'),
        ExpenseItem(name: 'Gas/fuel', svgPath: 'assets/icons/transportation_gas_fuel.svg'),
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
        ExpenseItem(name: 'Heat/gas', svgPath: 'assets/icons/utilities_heat_gas.svg'),
        ExpenseItem(name: 'Trash', svgPath: 'assets/icons/utilities_trash.svg'),
        ExpenseItem(name: 'TV/Phone/Internet', svgPath: 'assets/icons/utilities_tv_phone_internet.svg'),
        ExpenseItem(name: 'Water', svgPath: 'assets/icons/utilities_water.svg'),
        ExpenseItem(name: 'Other', svgPath: 'assets/icons/utilities_other.svg'),
      ],
    ),
  ];

  static ExpenseItem? findItemByName(String name) {
    if (name.isEmpty) return null;
    
    final lowerName = name.toLowerCase();
    for (final category in categories) {
      for (final item in category.items) {
        if (item.name.toLowerCase() == lowerName) {
          return item;
        }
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
