enum WaitTone { fresh, aging, late }

/// Green under 5 minutes, yellow from 5 up to 15, red after that.
WaitTone waitToneFor(Duration age) {
  if (age < const Duration(minutes: 5)) return WaitTone.fresh;
  if (age < const Duration(minutes: 15)) return WaitTone.aging;
  return WaitTone.late;
}
