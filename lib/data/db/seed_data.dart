import 'package:flutter/material.dart';

class SeedData {
  SeedData._();

  static const List<Map<String, Object?>> defaultCurrencies = [
    {
      'code': 'VND',
      'name': 'Việt Nam Đồng',
      'symbol': '₫',
      'rate_to_base': '1',
      'is_default': 1,
    },
    {
      'code': 'USD',
      'name': 'Đô la Mỹ',
      'symbol': '\$',
      'rate_to_base': '25400',
      'is_default': 0,
    },
    {
      'code': 'EUR',
      'name': 'Euro',
      'symbol': '€',
      'rate_to_base': '27200',
      'is_default': 0,
    },
    {
      'code': 'JPY',
      'name': 'Yên Nhật',
      'symbol': '¥',
      'rate_to_base': '168',
      'is_default': 0,
    },
  ];

  static final List<Map<String, Object?>> defaultCategories = [
    // Chi tiêu
    {
      'name': 'Ăn uống',
      'type': 'expense',
      'icon_code': Icons.restaurant.codePoint,
      'color_value': 0xFFE65100,
      'is_system': 1,
    },
    {
      'name': 'Di chuyển',
      'type': 'expense',
      'icon_code': Icons.directions_bike.codePoint,
      'color_value': 0xFF0277BD,
      'is_system': 1,
    },
    {
      'name': 'Nhà cửa & Điện nước',
      'type': 'expense',
      'icon_code': Icons.home.codePoint,
      'color_value': 0xFF6A1B9A,
      'is_system': 1,
    },
    {
      'name': 'Mua sắm',
      'type': 'expense',
      'icon_code': Icons.shopping_bag.codePoint,
      'color_value': 0xFFC2185B,
      'is_system': 1,
    },
    {
      'name': 'Sức khỏe',
      'type': 'expense',
      'icon_code': Icons.medical_services.codePoint,
      'color_value': 0xFFD32F2F,
      'is_system': 1,
    },
    {
      'name': 'Giải trí',
      'type': 'expense',
      'icon_code': Icons.sports_esports.codePoint,
      'color_value': 0xFF00838F,
      'is_system': 1,
    },
    {
      'name': 'Chi khác',
      'type': 'expense',
      'icon_code': Icons.more_horiz.codePoint,
      'color_value': 0xFF546E7A,
      'is_system': 1,
    },
    // Thu nhập
    {
      'name': 'Lương',
      'type': 'income',
      'icon_code': Icons.payments.codePoint,
      'color_value': 0xFF2E7D32,
      'is_system': 1,
    },
    {
      'name': 'Thưởng & Phụ cấp',
      'type': 'income',
      'icon_code': Icons.card_giftcard.codePoint,
      'color_value': 0xFF00695C,
      'is_system': 1,
    },
    {
      'name': 'Freelance / Làm thêm',
      'type': 'income',
      'icon_code': Icons.laptop_mac.codePoint,
      'color_value': 0xFF1565C0,
      'is_system': 1,
    },
    {
      'name': 'Đầu tư / Lãi',
      'type': 'income',
      'icon_code': Icons.trending_up.codePoint,
      'color_value': 0xFF558B2F,
      'is_system': 1,
    },
    {
      'name': 'Thu khác',
      'type': 'income',
      'icon_code': Icons.account_balance_wallet.codePoint,
      'color_value': 0xFF455A64,
      'is_system': 1,
    },
  ];
}
