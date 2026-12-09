from __future__ import annotations

from ..common import ExecutionUnitSpec, validate_execution_units


def _asset_paths(*model_names: str) -> tuple[tuple[str, ...], ...]:
    return tuple(
        ("transformation", "marts", "rapnet", model_name)
        for model_name in model_names
    )


RAPNET_MARTS_EXECUTION_UNITS = validate_execution_units(
    (
        ExecutionUnitSpec(
            layer="transformation",
            tool="dbt",
            system="rapnet",
            unit="marts",
            # .upstream() pulls in stg_rapnet__diamonds and the price-history snapshot.
            asset_paths=_asset_paths(
                "dim_rapnet_diamonds",
                "fct_rapnet_diamond_price_history",
            ),
            description="Refresh RapNet marts and record the daily price-history snapshot",
            cadence="hourly",
            # Hourly so extra/ad-hoc fn crawls land in the price history within an hour.
            cron_schedule="15 * * * *",
            schedule_token="hourly",
            schedule_description="Run RapNet marts and price snapshot hourly at :15",
            max_runtime_seconds=2700,
        ),
    )
)


__all__ = ["RAPNET_MARTS_EXECUTION_UNITS"]
