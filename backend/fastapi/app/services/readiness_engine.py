from typing import Any

class ReadinessEngine:
    HRV_OPTIMAL = 70.0
    HRV_MODERATE = 50.0
    SLEEP_OPTIMAL = 8.0
    SLEEP_MODERATE = 6.0
    STRESS_LOW = 30
    STRESS_MODERATE = 50

    SIGNAL_ORDER = ("hrv", "sleep", "stress", "resting_hr", "active_calories")

    def calculate(self, hrv_ms: float | None = None,
                  resting_hr: int | None = None,
                  sleep_hours: float | None = None,
                  stress_level: int | None = None,
                  active_calories: float | None = None) -> dict[str, Any]:
        values = {
            "hrv": hrv_ms,
            "sleep": sleep_hours,
            "stress": stress_level,
            "resting_hr": resting_hr,
            "active_calories": active_calories,
        }
        present_signals = [name for name in self.SIGNAL_ORDER if values[name] is not None]
        signals_missing = [name for name in self.SIGNAL_ORDER if values[name] is None]
        component_scores = []
        if hrv_ms is not None:
            component_scores.append(self._hrv_score(hrv_ms))
        if sleep_hours is not None:
            component_scores.append(self._sleep_score(sleep_hours))
        if stress_level is not None:
            component_scores.append(self._stress_score(stress_level))

        # Resting HR adjusts recovery when measured; it is not a substitute for
        # one of the three scored readiness signals.
        if not component_scores:
            return {
                "score": None,
                "hrv": hrv_ms,
                "resting_hr": resting_hr,
                "sleep_hours": sleep_hours,
                "stress_level": stress_level,
                "active_calories": active_calories,
                "recovery_quality": None,
                "recommendation": "Not enough biometric data to calculate readiness.",
                "category": "unavailable",
                "signals_used": [],
                "signals_missing": signals_missing,
            }

        recovery_score = self._recovery_score(
            component_scores, resting_hr, active_calories
        )
        final_score = int(round(recovery_score))
        recommendation = self._generate_recommendation(
            final_score, sleep_hours
        )
        return {
            "score": final_score,
            "hrv": round(hrv_ms, 1) if hrv_ms is not None else None,
            "resting_hr": resting_hr,
            "sleep_hours": round(sleep_hours, 1) if sleep_hours is not None else None,
            "stress_level": stress_level,
            "active_calories": active_calories,
            "recovery_quality": round(recovery_score, 1),
            "recommendation": recommendation,
            "category": self._categorize(final_score),
            "signals_used": present_signals,
            "signals_missing": signals_missing,
        }

    def _hrv_score(self, hrv_ms: float) -> float:
        if hrv_ms <= 0:
            return 50.0
        if hrv_ms >= self.HRV_OPTIMAL:
            return 90.0
        if hrv_ms >= self.HRV_MODERATE:
            return 70.0
        if hrv_ms >= 30:
            return 50.0
        return 30.0

    def _sleep_score(self, hours: float) -> float:
        if hours <= 0:
            return 40.0
        if hours >= self.SLEEP_OPTIMAL:
            return 90.0
        if hours >= self.SLEEP_MODERATE:
            return 70.0
        if hours >= 5:
            return 50.0
        return 30.0

    def _stress_score(self, level: int) -> float:
        if level <= self.STRESS_LOW:
            return 85.0
        if level <= self.STRESS_MODERATE:
            return 60.0
        if level <= 70:
            return 40.0
        return 20.0

    def _recovery_score(self, components: list[float], resting_hr: int | None,
                        active_calories: float | None = None) -> float:
        base = sum(components) / len(components)
        if resting_hr is not None and resting_hr > 75:
            base *= 0.8
        elif resting_hr is not None and resting_hr > 65:
            base *= 0.9
        # Active calories are a coarse training-load proxy, not a direct
        # measurement of fatigue. Only measured values apply this bounded
        # penalty; absence never becomes a fabricated zero.
        if active_calories is not None:
            if active_calories >= 1000:
                base *= 0.80
            elif active_calories >= 700:
                base *= 0.90
            elif active_calories >= 400:
                base *= 0.95
        return max(0.0, min(base, 100.0))

    def _categorize(self, score: int) -> str:
        """Readiness bands named as in the project proposal.

        Must stay identical to ReadinessScore.categorySlug in the Flutter app;
        the recorded-case fixture cross-validates the two engines on these.
        """
        if score >= 80:
            return "optimal"
        if score >= 60:
            return "moderate"
        if score >= 40:
            return "compromised"
        return "critical_recovery"

    def _generate_recommendation(self, score: int,
                                  sleep: float | None) -> str:
        if score >= 80 and sleep is not None and sleep >= 7:
            return "Excellent recovery! Ready for high-intensity training."
        if score >= 60:
            return "Good readiness. Moderate workout recommended today."
        if score >= 40:
            return "Low energy. Light activity or mobility work suggested."
        return "Focus on recovery. Rest or gentle stretching today."


engine = ReadinessEngine()
