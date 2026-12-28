import 'package:flutter/animation.dart';

/// Strong ease-out curve for entrances, exits, and press feedback.
const Curve kEaseOut = Cubic(0.23, 1.0, 0.32, 1.0);

/// Symmetric ease-in-out curve for on-screen movement and sliding indicators.
const Curve kEaseInOut = Cubic(0.77, 0.0, 0.175, 1.0);

/// Curve tuned for edge-anchored modal sheets and drawers.
const Curve kEaseSheet = Cubic(0.32, 0.72, 0.0, 1.0);

/// Micro-interaction duration for immediate press feedback.
const Duration kDurationPress = Duration(milliseconds: 110);

/// Fast duration for toggles, chips, segmented pills, and small state swaps.
const Duration kDurationFast = Duration(milliseconds: 180);

/// Standard duration for inline panels, popovers, and subtle reveals.
const Duration kDurationNormal = Duration(milliseconds: 240);

/// Duration for modal sheets, drawers, and overlays when not spring-driven.
const Duration kDurationSheet = Duration(milliseconds: 280);

/// Critically damped snappy spring for immediate release settles and dismisses.
final SpringDescription kSpringSnappy =
    SpringDescription.withDampingRatio(mass: 1.0, stiffness: 420.0, ratio: 1.0);

/// Slightly soft spring for edge-anchored sheets and drawers.
final SpringDescription kSpringSheet =
    SpringDescription.withDampingRatio(mass: 1.0, stiffness: 320.0, ratio: 0.88);

/// Expressive spring reserved for rare celebratory or playful moments.
final SpringDescription kSpringPlayful =
    SpringDescription.withDampingRatio(mass: 1.0, stiffness: 300.0, ratio: 0.75);

/// Exponential deceleration projection predicting where a flick will settle.
double projectVelocity(
  double velocityPxPerSec, {
  double decelerationRate = 0.998,
}) {
  return ((velocityPxPerSec / 1000.0) * decelerationRate) /
      (1.0 - decelerationRate);
}

/// Rubber-band damping for drags beyond a hard boundary.
///
/// Always pass the accumulated raw finger overshoot — never the already-damped
/// visual offset — to avoid compounding resistance across frames.
double rubberBand(
  double rawOvershootPx,
  double dimensionPx, {
  double constant = 0.55,
}) {
  if (dimensionPx <= 0) return 0;
  return (rawOvershootPx * dimensionPx * constant) /
      (dimensionPx + constant * rawOvershootPx.abs());
}
