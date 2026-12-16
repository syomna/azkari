import 'package:adhan_dart/adhan_dart.dart';
import 'package:azkar_app/core/services/calculation_method_resolver.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Gulf coordinates resolve to Gulf methods, not Tehran', () {
    // Regression: the old box order swallowed every Gulf state into the
    // Tehran method, whose 4.5° maghrib angle put Maghrib ~18 min late.
    expect(methodForCoordinates(25.2048, 55.2708), CalculationMethod.dubai);
    expect(methodForCoordinates(26.2235, 50.5876), CalculationMethod.dubai);
    expect(methodForCoordinates(29.3759, 47.9774), CalculationMethod.kuwait);
    expect(methodForCoordinates(25.2854, 51.5310), CalculationMethod.qatar);
    expect(methodForCoordinates(26.4207, 50.0888), CalculationMethod.ummAlQura);
    expect(methodForCoordinates(21.4858, 39.1925), CalculationMethod.ummAlQura);
    expect(methodForCoordinates(23.5880, 58.4059), CalculationMethod.ummAlQura);
    expect(methodForCoordinates(15.3694, 44.1910), CalculationMethod.ummAlQura);
  });

  test('Iranian coordinates resolve to Tehran, including the Gulf coast', () {
    expect(methodForCoordinates(35.6892, 51.3890), CalculationMethod.tehran);
    expect(methodForCoordinates(29.5918, 48.4347), CalculationMethod.tehran);
    expect(methodForCoordinates(28.9234, 50.8203), CalculationMethod.tehran);
    expect(methodForCoordinates(27.1832, 56.2666), CalculationMethod.tehran);
    expect(methodForCoordinates(31.0000, 61.5000), CalculationMethod.tehran);
  });

  test('North Africa resolves to its official methods', () {
    expect(methodForCoordinates(33.5731, -7.5898), CalculationMethod.morocco);
    expect(methodForCoordinates(34.0209, -6.8416), CalculationMethod.morocco);
    expect(methodForCoordinates(36.8065, 3.0526), CalculationMethod.algerian);
    expect(methodForCoordinates(36.8065, 10.1815), CalculationMethod.tunisia);
  });

  test('the Americas split North (ISNA) from South (MWL)', () {
    // The old `lng < -25` sent all of South America the US/Canada method.
    expect(methodForCoordinates(40.7128, -74.0060), CalculationMethod.northAmerica);
    expect(methodForCoordinates(19.4326, -99.1332), CalculationMethod.northAmerica);
    expect(methodForCoordinates(-23.5505, -46.6333), CalculationMethod.muslimWorldLeague);
    expect(methodForCoordinates(-34.6037, -58.3816), CalculationMethod.muslimWorldLeague);
    // Azores stay out of ISNA too.
    expect(methodForCoordinates(37.7412, -25.6756), CalculationMethod.muslimWorldLeague);
  });

  test('the remaining broad regions are unchanged', () {
    expect(methodForCoordinates(30.0444, 31.2357), CalculationMethod.egyptian);
    expect(methodForCoordinates(39.9334, 32.8597), CalculationMethod.turkiye);
    expect(methodForCoordinates(24.8607, 67.0011), CalculationMethod.karachi);
    expect(methodForCoordinates(-6.2088, 106.8456), CalculationMethod.singapore);
    expect(methodForCoordinates(35.6762, 139.6503), CalculationMethod.muslimWorldLeague);
    expect(methodForCoordinates(51.5074, -0.1278), CalculationMethod.muslimWorldLeague);
    expect(methodForCoordinates(55.7558, 37.6173), CalculationMethod.muslimWorldLeague);
  });
}
