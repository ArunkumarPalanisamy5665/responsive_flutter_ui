import 'package:flutter/material.dart';

/// Invented catalogue for the shopping demo. No real brands, no real
/// prices, and no bundled photography: product imagery is drawn at runtime
/// from a colour and a glyph, so there is nothing to license.
@immutable
class Product {
  const Product({
    required this.id,
    required this.name,
    required this.brand,
    required this.category,
    required this.cents,
    required this.rating,
    required this.reviews,
    required this.colour,
    required this.icon,
    required this.blurb,
    this.oldCents,
  });

  final String id;
  final String name;
  final String brand;
  final String category;
  final int cents;
  final int? oldCents;
  final double rating;
  final int reviews;
  final Color colour;
  final IconData icon;
  final String blurb;

  bool get onSale => oldCents != null && oldCents! > cents;

  int get discountPercent =>
      onSale ? (100 - (cents * 100 / oldCents!)).round() : 0;

  String get price => _money(cents);
  String? get oldPrice => oldCents == null ? null : _money(oldCents!);

  static String _money(int c) {
    final whole = (c ~/ 100).toString().replaceAllMapped(
          RegExp(r'(\d)(?=(\d{3})+$)'),
          (m) => '${m[1]},',
        );
    return '\$$whole.${(c % 100).toString().padLeft(2, '0')}';
  }
}

const List<String> shopCategories = <String>[
  'All',
  'Audio',
  'Desk',
  'Light',
  'Bags',
  'Kitchen',
];

const List<Product> shopProducts = <Product>[
  Product(
    id: 'p1',
    name: 'Harbour Over-Ear Headphones',
    brand: 'Northwind Audio',
    category: 'Audio',
    cents: 18900,
    oldCents: 24900,
    rating: 4.6,
    reviews: 318,
    colour: Color(0xFF465D91),
    icon: Icons.headphones,
    blurb: 'Closed-back, 40 hour battery, folds flat for a bag.',
  ),
  Product(
    id: 'p2',
    name: 'Field Notes Desk Mat',
    brand: 'Atlas Supply',
    category: 'Desk',
    cents: 5400,
    rating: 4.3,
    reviews: 96,
    colour: Color(0xFF1B7F6B),
    icon: Icons.rectangle_outlined,
    blurb: 'Wool felt, 90 by 40 centimetres, four colours.',
  ),
  Product(
    id: 'p3',
    name: 'Pivot Task Lamp',
    brand: 'Lumen',
    category: 'Light',
    cents: 12900,
    oldCents: 15900,
    rating: 4.8,
    reviews: 204,
    colour: Color(0xFFB4683A),
    icon: Icons.light_mode_outlined,
    blurb: 'Weighted base, stepless dimming, warm to cool.',
  ),
  Product(
    id: 'p4',
    name: 'Carryall Weekender',
    brand: 'Greenfield',
    category: 'Bags',
    cents: 22400,
    rating: 4.5,
    reviews: 142,
    colour: Color(0xFF8A4FBE),
    icon: Icons.work_outline,
    blurb: 'Waxed canvas, leather base, fits a cabin locker.',
  ),
  Product(
    id: 'p5',
    name: 'Pour-Over Kettle',
    brand: 'Northwind Kitchen',
    category: 'Kitchen',
    cents: 7900,
    rating: 4.2,
    reviews: 77,
    colour: Color(0xFF2F6FB5),
    icon: Icons.local_cafe_outlined,
    blurb: 'Gooseneck spout, one litre, dishwasher safe.',
  ),
  Product(
    id: 'p6',
    name: 'Compact Bookshelf Speaker',
    brand: 'Northwind Audio',
    category: 'Audio',
    cents: 31900,
    rating: 4.7,
    reviews: 263,
    colour: Color(0xFF9A3B5C),
    icon: Icons.speaker_outlined,
    blurb: 'Two-way, ported, pairs as a stereo set.',
  ),
  Product(
    id: 'p7',
    name: 'Monitor Riser',
    brand: 'Atlas Supply',
    category: 'Desk',
    cents: 8900,
    oldCents: 10900,
    rating: 4.1,
    reviews: 58,
    colour: Color(0xFF4F6D3A),
    icon: Icons.desktop_mac_outlined,
    blurb: 'Solid oak, two heights, cable channel underneath.',
  ),
  Product(
    id: 'p8',
    name: 'Everyday Tote',
    brand: 'Greenfield',
    category: 'Bags',
    cents: 6400,
    rating: 4.0,
    reviews: 189,
    colour: Color(0xFF7A5C2E),
    icon: Icons.shopping_bag_outlined,
    blurb: 'Heavy cotton, inner pocket, washes well.',
  ),
  Product(
    id: 'p9',
    name: 'Chef Knife 20cm',
    brand: 'Northwind Kitchen',
    category: 'Kitchen',
    cents: 14500,
    rating: 4.9,
    reviews: 411,
    colour: Color(0xFF3F6A6A),
    icon: Icons.restaurant_outlined,
    blurb: 'Forged steel, full tang, balanced at the bolster.',
  ),
];

/// A product image stood in for by a glyph on a tinted field.
class ProductImage extends StatelessWidget {
  const ProductImage({
    super.key,
    required this.product,
    this.height,
    this.radius = 14,
  });

  final Product product;
  final double? height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: product.colour.withValues(alpha: dark ? 0.26 : 0.14),
        borderRadius: BorderRadius.circular(radius),
      ),
      alignment: Alignment.center,
      child: Icon(
        product.icon,
        size: (height ?? 120) * 0.38,
        color: product.colour,
      ),
    );
  }
}
