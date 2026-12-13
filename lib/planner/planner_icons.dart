import 'package:flutter/material.dart';

const routineIcons = <String, (IconData, String)>{
  'exercise': (Icons.fitness_center_rounded, 'تمرین'),
  'gym': (Icons.sports_gymnastics_rounded, 'باشگاه'),
  'book': (Icons.menu_book_rounded, 'مطالعه'),
  'walk': (Icons.directions_walk_rounded, 'پیاده‌روی'),
  'meditation': (Icons.self_improvement_rounded, 'آرامش'),
  'work': (Icons.laptop_rounded, 'کار'),
  'clean': (Icons.cleaning_services_rounded, 'خانه'),
  'water': (Icons.water_drop_rounded, 'آب'),
};

IconData plannerIcon(String name) => name == 'medication'
    ? Icons.medication_rounded
    : routineIcons[name]?.$1 ?? Icons.repeat_rounded;
