"""Regenerate the Flutter/Python readiness parity fixtures.

The Flutter app scores readiness offline with ``calculateLocalReadiness`` and
the API scores it with ``ReadinessEngine``. Any change to either formula must
be accompanied by a regenerated fixture, otherwise the parity test in
``neurofit_app/test/readiness_calculator_test.dart`` silently stops covering
the backend.

Usage (from ``backend/fastapi``)::

    python -m tools.generate_readiness_cases

The grid is the full Cartesian product of the boundary values below plus a
missing (``None``) value for every signal, which yields 4,860 cases.
"""

from __future__ import annotations

import json
from itertools import product
from pathlib import Path

from app.services.readiness_engine import ReadinessEngine

HRV_VALUES = [0, 29.9, 30, 49.9, 50, 69.9, 70, 100]
SLEEP_VALUES = [0, 4.9, 5, 5.9, 6, 7, 8, 24]
STRESS_VALUES = [0, 1, 30, 31, 50, 51, 70, 71, 100]
RESTING_HR_VALUES = [55, 65, 66, 75, 76]

DEFAULT_OUTPUT = (
    Path(__file__).resolve().parents[3]
    / "neurofit_app"
    / "test"
    / "readiness_cases.json"
)


def build_cases() -> list[dict]:
    engine = ReadinessEngine()
    cases: list[dict] = []
    for hrv, sleep, stress, resting_hr in product(
        [None, *HRV_VALUES],
        [None, *SLEEP_VALUES],
        [None, *STRESS_VALUES],
        [None, *RESTING_HR_VALUES],
    ):
        result = engine.calculate(
            hrv_ms=hrv,
            sleep_hours=sleep,
            stress_level=stress,
            resting_hr=resting_hr,
        )
        cases.append(
            {
                "hrv": hrv,
                "sleep": sleep,
                "stress": stress,
                "restingHr": resting_hr,
                "score": result["score"],
                "quality": result["recovery_quality"],
                "recommendation": result["recommendation"],
                "category": result["category"],
                "signalsUsed": result["signals_used"],
                "signalsMissing": result["signals_missing"],
            }
        )
    return cases


def main(output: Path = DEFAULT_OUTPUT) -> None:
    cases = build_cases()
    output.parent.mkdir(parents=True, exist_ok=True)
    output.write_text(json.dumps(cases, indent=1) + "\n", encoding="utf-8")
    print(f"Wrote {len(cases)} cases to {output}")


if __name__ == "__main__":
    main()
