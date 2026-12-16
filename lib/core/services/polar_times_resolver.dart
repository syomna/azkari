import 'package:adhan_dart/adhan_dart.dart';
import 'package:timezone/timezone.dart' as tz;

/// Repairs [times] when the sun does not behave on the requested day —
/// polar day/night beyond roughly 67° latitude, where adhan_dart's acos
/// guard returns finite garbage instead of `NaN`, so its built-in polar
/// strategy never activates and the affected prayers land days to weeks
/// away from the requested day (sunrise 30 May for 21 June in Tromsø).
///
/// The repair first finds the nearest day on which all six displayed
/// prayers are on their calendar day *and* strictly ordered — the "aqrab
/// yaum" strategy; plain on-day is not enough because garbage offsets
/// shrink near the polar boundary and can land on-day while still being
/// nonsense (Fajr after Dhuhr, for example). It then walks the prayer
/// chain left to right: an original prayer is kept when it is on-day and
/// still fits between its neighbours, otherwise the borrowed day's wall
/// clock is stamped onto [date]'s day. Dhuhr is always kept — the solar
/// transit never depends on the horizon — and if kept originals still
/// fight the borrowed values, the whole set is borrowed. The undisplayed
/// extras (sunset, previous Isha, next Fajr) stay untouched.
///
/// [displayLoc] is the timezone [times] are displayed in; [date] the
/// calendar day they were computed for. Gives up, leaving the raw values,
/// when no usable day exists within ±183 days (e.g. the exact pole).
void resolvePolarTimes(
    PrayerTimes times, tz.Location displayLoc, DateTime date) {
  if (_isSane(times, displayLoc, date)) return;

  // Walk outward from the requested day until the sun behaves.
  PrayerTimes? sane;
  for (var step = 1; step <= 183 && sane == null; step++) {
    for (final sign in const [1, -1]) {
      final day = date.add(Duration(days: sign * step));
      final candidate = PrayerTimes(
        date: day,
        coordinates: times.coordinates,
        calculationParameters: times.calculationParameters,
        precision: false,
      );
      if (_isSane(candidate, displayLoc, day)) {
        sane = candidate;
        break;
      }
    }
  }
  if (sane == null) return;

  final requested = tz.TZDateTime.from(date.toUtc(), displayLoc);
  DateTime onRequestedDay(DateTime borrowed) {
    final wall = tz.TZDateTime.from(borrowed.toUtc(), displayLoc);
    return tz.TZDateTime(
            displayLoc, requested.year, requested.month, requested.day,
            wall.hour, wall.minute, wall.second)
        .toUtc();
  }

  bool fits(DateTime v, {DateTime? after, DateTime? before}) =>
      !_isOffDay(v, displayLoc, date) &&
      (after == null || v.isAfter(after)) &&
      (before == null || v.isBefore(before));

  final dhuhr = times.dhuhr;
  final fajr =
      fits(times.fajr, before: dhuhr) ? times.fajr : onRequestedDay(sane.fajr);
  final sunrise = fits(times.sunrise, after: fajr, before: dhuhr)
      ? times.sunrise
      : onRequestedDay(sane.sunrise);
  final asr =
      fits(times.asr, after: dhuhr) ? times.asr : onRequestedDay(sane.asr);
  final maghrib = fits(times.maghrib, after: asr)
      ? times.maghrib
      : onRequestedDay(sane.maghrib);
  final isha = fits(times.isha, after: maghrib)
      ? times.isha
      : onRequestedDay(sane.isha);

  final chain = [fajr, sunrise, dhuhr, asr, maghrib, isha];
  for (var i = 1; i < chain.length; i++) {
    if (chain[i].isAfter(chain[i - 1])) continue;
    // A kept original fights the borrowed set: take the borrowed day
    // wholesale (Dhuhr stays exact) so the displayed order always holds.
    times.fajr = onRequestedDay(sane.fajr);
    times.sunrise = onRequestedDay(sane.sunrise);
    times.asr = onRequestedDay(sane.asr);
    times.maghrib = onRequestedDay(sane.maghrib);
    times.isha = onRequestedDay(sane.isha);
    return;
  }
  times.fajr = fajr;
  times.sunrise = sunrise;
  times.asr = asr;
  times.maghrib = maghrib;
  times.isha = isha;
}

/// Whether [instant] falls on a different calendar day than [day] when both
/// are read in [displayLoc]. A prayer belonging to [day] always is on that
/// day's calendar; the polar garbage lands days to weeks away, and a
/// past-midnight value must count as off-day so it cannot be stamped before
/// the same evening's Maghrib.
bool _isOffDay(DateTime instant, tz.Location loc, DateTime day) {
  final a = tz.TZDateTime.from(instant.toUtc(), loc);
  final b = tz.TZDateTime.from(day.toUtc(), loc);
  return a.year != b.year || a.month != b.month || a.day != b.day;
}

/// A day is usable only when every displayed prayer is on its own calendar
/// day and the six are strictly ordered. The order check is what rejects
/// "on-day garbage" (e.g. Fajr 15:54 after a polar Dhuhr) — real
/// computations are always ordered, while the acos-guard fudges are not.
bool _isSane(PrayerTimes times, tz.Location loc, DateTime day) {
  final chain = [
    times.fajr,
    times.sunrise,
    times.dhuhr,
    times.asr,
    times.maghrib,
    times.isha,
  ];
  for (final v in chain) {
    if (_isOffDay(v, loc, day)) return false;
  }
  for (var i = 1; i < chain.length; i++) {
    if (!chain[i].isAfter(chain[i - 1])) return false;
  }
  return true;
}
