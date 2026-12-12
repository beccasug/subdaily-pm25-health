"""
Day definition shared by the exposure metrics scripts.

The hourly ZIP code files (code/01_exposure_processing) carry the model time
stamps, which are UTC, with one file per year. Days are local calendar days in
California (America/Los_Angeles), matching the dates of the health records, so
the last hours of December 31 come from the next year's file. Days on the
daylight-saving changes have 23 or 25 hours.
"""

import os

import pandas as pd

LOCAL_TZ = "America/Los_Angeles"


def load_hourly_year(hourly_dir, year, usecols=("zipcode", "PM", "datetime")):
    """Hourly rows that fall in local calendar `year`.

    Returns the file's columns with `datetime` as local clock time (time-zone
    naive), plus `datetime_utc` (for ordering, since one local hour repeats
    when daylight saving time ends) and `date` (local calendar date).
    """
    def read(y):
        f = os.path.join(hourly_dir, f"zipcode_pm_averages_{y}.csv")
        return pd.read_csv(f, usecols=list(usecols)) if os.path.exists(f) else None

    frames = [read(year)]
    if frames[0] is None:
        raise FileNotFoundError(f"No hourly file for {year} in {hourly_dir}")
    nxt = read(year + 1)
    if nxt is None:
        print(f"Note: no {year + 1} hourly file, so {year}-12-31 is missing its last hours")
    else:
        frames.append(nxt)

    h = pd.concat(frames, ignore_index=True)
    utc = pd.to_datetime(h["datetime"])
    h["datetime_utc"] = utc
    h["datetime"] = utc.dt.tz_localize("UTC").dt.tz_convert(LOCAL_TZ).dt.tz_localize(None)
    h = h[h["datetime"].dt.year == year].copy()
    h["date"] = h["datetime"].dt.date
    return h
