"""
Assemble the figure source-data CSVs into Supplementary Data 1-6 (one Excel
workbook each, one tab per source table, plus a README tab).

Usage (from the repository root):
    python tools/build_supplementary_data.py <folder with figure CSVs> <output folder>

Values are copied unchanged. The only edits are: the unnamed row-index column
written by R's write.csv() is dropped, ZIP codes and dates are stored as text
(so Excel does not strip leading zeros or reformat dates), and "NA" becomes an
empty cell.
"""

import csv
import sys
from pathlib import Path

from openpyxl import Workbook
from openpyxl.styles import Alignment, Font

ARTICLE = ("Sugrue et al. Sub-daily fine particulate matter exposure improves "
           "characterization of respiratory health risk.")

# Supplementary Data number -> (title, [(tab name, source CSV, description)])
SUPPLEMENTARY_DATA = {
    1: ("Source data for Figure 2 and Supplementary Figure S1: hourly and daily "
        "PM2.5 time series for three ZIP codes, November 2018", [
        ("Fig2_hourly", "Figure2_hourly.csv",
         "Figure 2: hourly PM2.5 (ug/m3), 8-15 Nov 2018 (Camp and Woolsey Fires)"),
        ("Fig2_daily", "Figure2_daily.csv",
         "Figure 2: daily PM2.5 metrics (ug/m3) for the same ZIP codes and period"),
        ("FigS1_hourly", "FigureS1_hourly.csv",
         "Supplementary Figure S1: hourly PM2.5 (ug/m3), 22-29 Nov 2018 (no wildfire smoke)"),
        ("FigS1_daily", "FigureS1_daily.csv",
         "Supplementary Figure S1: daily PM2.5 metrics (ug/m3) for the same ZIP codes and period"),
    ]),
    2: ("Source data for Figure 3 and Supplementary Figures S2-S4: ZIP code-level "
        "averages of daily and sub-daily PM2.5", [
        ("Fig3_FigS2_FigS4", "Figure3_FigureS2_FigureS4.csv",
         "Figure 3, Supplementary Figures S2 and S4: for each ZIP code, number of days, averages of the "
         "daily mean and the 1-, 2-, 4- and 8-hour maxima (ug/m3), and mean daily ratio of each maximum "
         "to the daily mean, 2018-2023"),
        ("FigS3_Sep2020", "FigureS3_Sep2020.csv",
         "Supplementary Figure S3 (top): the same ZIP code averages for September 2020"),
        ("FigS3_Mar2020", "FigureS3_March2020.csv",
         "Supplementary Figure S3 (bottom): the same ZIP code averages for March 2020"),
    ]),
    3: ("Source data for Figures 4 and 5: hourly PM2.5 within each daily AQI category", [
        ("Fig4", "Figure4_barplot.csv",
         "Figure 4: count and percentage of ZIP code-hours in each hourly AQI category, "
         "within each daily AQI category (2024 EPA breakpoints)"),
        ("Fig5", "Figure5_density.csv",
         "Figure 5: kernel density of hourly PM2.5 (ug/m3) by daily AQI category, "
         "estimated on log10(PM2.5); 512 points per category"),
    ]),
    4: ("Source data for Supplementary Figures S5 and S8: AQI categories and correlations "
        "by exposure metric", [
        ("FigS5", "FigureS5_barplot.csv",
         "Supplementary Figure S5: number of ZIP code-days in each AQI category by exposure metric, "
         "as a percentage of all potential ZIP code-days and of ZIP code-days with data"),
        ("FigS8", "FigureS8_spearman.csv",
         "Supplementary Figure S8: Spearman correlations between the daily metrics across ZIP code-days"),
    ]),
    5: ("Source data for Figure 6 and Supplementary Figures S6 and S9: incidence rate "
        "ratios by exposure metric", [
        ("Fig6", "Figure6_IRR.csv",
         "Figure 6: incidence rate ratios (IRR) with lower (LCI) and upper (UCI) 95% confidence "
         "limits, per 10 ug/m3 and per 98th-percentile increment"),
        ("FigS6", "FigureS6_IRRbasin.csv",
         "Supplementary Figure S6: IRRs with 95% confidence limits by California air basin"),
        ("FigS9", "FigureS9_adjusted.csv",
         "Supplementary Figure S9: IRRs with 95% confidence limits for the sub-daily maxima, "
         "adjusted for the daily mean"),
    ]),
    6: ("Source data for Figure 7 and Supplementary Figure S7: incidence rate "
        "ratios by cumulative hours in each AQI category", [
        ("Fig7", "Figure7_AQI.csv",
         "Figure 7: IRRs with 95% confidence limits by number of hours (Hr_Scale) in each AQI category "
         "(aqi_exp = Subdaily AQI), and for days in each daily AQI category (aqi_exp = Daily AQI)"),
        ("FigS7", "FigureS7_AQIbasin.csv",
         "Supplementary Figure S7: IRRs with 95% confidence limits by cumulative hours, by California air basin"),
    ]),
}

TEXT_COLUMNS = {"zipcode", "zip_code", "std_zip5", "date", "datetime"}


def read_table(path):
    with open(path, newline="", encoding="utf-8-sig") as f:
        rows = list(csv.reader(f))
    header, body = rows[0], rows[1:]
    # Drop the unnamed row-index column written by R's write.csv()
    if header[0].strip() == "" and all(r[0] == str(i + 1) for i, r in enumerate(body)):
        header, body = header[1:], [r[1:] for r in body]
    elif header[0].strip() == "":  # row names of a matrix (e.g. a correlation table)
        header = ["metric"] + header[1:]
    return header, body


def is_number(s):
    try:
        float(s)
        return True
    except ValueError:
        return False


def typed_columns(header, body):
    numeric = []
    for j, name in enumerate(header):
        vals = [r[j] for r in body if r[j] not in ("", "NA")]
        numeric.append(name.lower() not in TEXT_COLUMNS and name.lower().endswith("_time") is False
                       and bool(vals) and all(is_number(v) for v in vals))
    return numeric


def to_cell(value, numeric):
    if value in ("", "NA"):
        return None
    if numeric:
        x = float(value)
        return int(x) if x.is_integer() and "." not in value and "e" not in value.lower() else x
    return value


def build(src_dir, out_dir):
    out_dir.mkdir(parents=True, exist_ok=True)
    for n, (title, tabs) in SUPPLEMENTARY_DATA.items():
        wb = Workbook()
        readme = wb.active
        readme.title = "README"
        readme.append([f"Supplementary Data {n}"])
        readme["A1"].font = Font(bold=True, size=13)
        readme.append([title])
        readme.append([ARTICLE])
        readme.append([])
        readme.append(["Tab", "Description", "Rows", "Original file"])
        for c in readme[5]:
            c.font = Font(bold=True)

        for tab, fname, desc in tabs:
            header, body = read_table(src_dir / fname)
            numeric = typed_columns(header, body)
            ws = wb.create_sheet(tab)
            ws.append(header)
            for c in ws[1]:
                c.font = Font(bold=True)
            for r in body:
                ws.append([to_cell(v, numeric[j]) for j, v in enumerate(r)])
            ws.freeze_panes = "A2"
            readme.append([tab, desc, len(body), fname])

        readme.append([])
        readme.append(["Units: PM2.5 concentrations in micrograms per cubic metre (ug/m3). "
                       "Dates and times are Pacific local time. AQI categories use the 2024 U.S. EPA "
                       "PM2.5 breakpoints. IRR = incidence rate ratio; LCI/UCI = lower/upper 95% "
                       "confidence limits."])
        readme.column_dimensions["A"].width = 20
        readme.column_dimensions["B"].width = 100
        readme.column_dimensions["C"].width = 8
        readme.column_dimensions["D"].width = 32
        for row in readme.iter_rows(min_row=6):
            row[1].alignment = Alignment(wrap_text=True, vertical="top")

        out = out_dir / f"Supplementary_Data_{n}.xlsx"
        wb.save(out)
        print(f"wrote {out}")


if __name__ == "__main__":
    if len(sys.argv) != 3:
        sys.exit(__doc__)
    build(Path(sys.argv[1]), Path(sys.argv[2]))
