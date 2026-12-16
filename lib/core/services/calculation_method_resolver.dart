import 'package:adhan_dart/adhan_dart.dart';

/// Picks a sensible [CalculationMethod] for a GPS/automatic location from
/// broad lat/lng boxes. Explicit cities carry their own method, so this is
/// only used when the user relies on automatic location.
///
/// Boxes are checked top-to-bottom and must be read as an ordered decision
/// list, not as independent ranges:
/// - The Arabian-peninsula box runs **before** the wider Iran box. The old
///   order swallowed every Gulf state into Tehran (maghrib angle 4.5° =>
///   Maghrib ~18 min late) — the exact "times are wrong" complaint.
/// - Iran's Persian-Gulf coast (Abadan, Bushehr, Bandar Abbas) sits inside
///   the peninsula's bounding box, so it is carved out explicitly before
///   the fallbacks.
/// - Morocco/Tunisia are checked before Algeria, whose wider box would eat
///   their eastern cities.
/// - ISNA (northAmerica) applies to North/Central America only; the old
///   `lng < -25` sent all of South America the US/Canada method.
CalculationMethod methodForCoordinates(double lat, double lng) {
  // Egypt & immediate surroundings
  if (lat >= 22 && lat <= 31.5 && lng >= 25 && lng <= 36) {
    return CalculationMethod.egyptian;
  }
  // Turkey
  if (lat >= 35.5 && lat <= 42.5 && lng >= 26 && lng <= 45) {
    return CalculationMethod.turkiye;
  }
  // Arabian peninsula & Gulf
  if (lat >= 12 && lat <= 32 && lng >= 34 && lng <= 60) {
    // Iranian coast west of 51.8E (Abadan, Khorramshahr, Bandar-e
    // Mahshahr, Bushehr) — inside the peninsula's bounding box.
    if (lat >= 29.5 && lng >= 48.4) return CalculationMethod.tehran;
    if (lat >= 28.5 && lng >= 50.5) return CalculationMethod.tehran;
    if (lat >= 28.4 && lng >= 47 && lng <= 48.4) {
      return CalculationMethod.kuwait;
    }
    if (lat >= 24.4 && lat <= 26.6 && lng >= 50.7 && lng <= 51.8) {
      return CalculationMethod.qatar;
    }
    // UAE + Bahrain: the GCC method, matching the app's Dubai/Manama
    // city entries.
    if (lat >= 22.4 && lat <= 26.3 && lng >= 50.4 && lng <= 56.5) {
      return CalculationMethod.dubai;
    }
    // Iranian south coast: Bandar Abbas, Qeshm, Bandar-e Lengeh.
    if (lat >= 26.3 && lng >= 51.8) return CalculationMethod.tehran;
    // Saudi Arabia, Yemen, Oman, Jordan, southern Iraq.
    return CalculationMethod.ummAlQura;
  }
  // Iran proper: north of the box above, plus the south-east corner
  // toward Pakistan (Zabol, Zahedan).
  if (lat >= 25 && lat <= 40 && lng >= 44 && lng <= 63) {
    return CalculationMethod.tehran;
  }
  // Pakistan / India / Bangladesh / Afghanistan
  if (lat >= 5 && lat <= 38 && lng >= 61 && lng <= 96) {
    return CalculationMethod.karachi;
  }
  // South-East Asia
  if (lat >= -12 && lat <= 8 && lng >= 95 && lng <= 145) {
    return CalculationMethod.singapore;
  }
  // Morocco (official 19°/17°) — before Algeria, whose wider box would
  // otherwise eat Morocco's eastern cities (Oujda, Nador).
  if (lat >= 27.7 && lat <= 36 && lng >= -13.2 && lng <= -1) {
    return CalculationMethod.morocco;
  }
  // Tunisia (18°/18°) before the wider Algerian box.
  if (lat >= 30.2 && lat <= 37.4 && lng >= 7.5 && lng <= 11.6) {
    return CalculationMethod.tunisia;
  }
  // Algeria (18°/17°)
  if (lat >= 19 && lat <= 37.1 && lng >= -8.7 && lng <= 11.9) {
    return CalculationMethod.algerian;
  }
  // Americas: ISNA for North & Central America only (lng <= -32 keeps the
  // Azores out). South America falls through to the MWL default below.
  if (lng < -32 && lat >= 12) return CalculationMethod.northAmerica;
  return CalculationMethod.muslimWorldLeague;
}

/// Maps a [CalculationMethod] onto its pre-populated parameters. adhan_dart
/// exposes one static factory per method (there is no `.getParameters()`).
CalculationParameters paramsForMethod(CalculationMethod method) {
  switch (method) {
    case CalculationMethod.algerian:
      return CalculationMethodParameters.algerian();
    case CalculationMethod.dubai:
      return CalculationMethodParameters.dubai();
    case CalculationMethod.egyptian:
      return CalculationMethodParameters.egyptian();
    case CalculationMethod.france:
      return CalculationMethodParameters.france();
    case CalculationMethod.gulfRegion:
      return CalculationMethodParameters.gulfRegion();
    case CalculationMethod.indonesian:
      return CalculationMethodParameters.indonesian();
    case CalculationMethod.jafari:
      return CalculationMethodParameters.jafari();
    case CalculationMethod.jordan:
      return CalculationMethodParameters.jordan();
    case CalculationMethod.karachi:
      return CalculationMethodParameters.karachi();
    case CalculationMethod.kuwait:
      return CalculationMethodParameters.kuwait();
    case CalculationMethod.moonsightingCommittee:
      return CalculationMethodParameters.moonsightingCommittee();
    case CalculationMethod.morocco:
      return CalculationMethodParameters.morocco();
    case CalculationMethod.muslimWorldLeague:
      return CalculationMethodParameters.muslimWorldLeague();
    case CalculationMethod.northAmerica:
      return CalculationMethodParameters.northAmerica();
    case CalculationMethod.other:
      return CalculationMethodParameters.other();
    case CalculationMethod.portugal:
      return CalculationMethodParameters.portugal();
    case CalculationMethod.qatar:
      return CalculationMethodParameters.qatar();
    case CalculationMethod.russia:
      return CalculationMethodParameters.russia();
    case CalculationMethod.singapore:
      return CalculationMethodParameters.singapore();
    case CalculationMethod.tehran:
      return CalculationMethodParameters.tehran();
    case CalculationMethod.tunisia:
      return CalculationMethodParameters.tunisia();
    case CalculationMethod.turkiye:
      return CalculationMethodParameters.turkiye();
    case CalculationMethod.ummAlQura:
      return CalculationMethodParameters.ummAlQura();
  }
}
