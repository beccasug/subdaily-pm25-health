#!/usr/bin/env bash
# Run from the repository root before every push:  bash tools/prepublish_check.sh
# Flags things that should not be published: data files, local or secure-server paths,
# notebook outputs, credentials, and possible patient-level identifiers.

set -u
fail=0
flag() { echo "  !! $1"; fail=1; }

echo "1. Data files present in the repo tree"
find . -path ./.git -prune -o -type f \( -iname '*.csv' -o -iname '*.xlsx' -o -iname '*.rds' -o -iname '*.rdata' \
  -o -iname '*.parquet' -o -iname '*.feather' -o -iname '*.nc' -o -iname '*.h5' -o -iname '*.pkl' -o -iname '*.sas7bdat' \) -print > /tmp/_pp.txt
while read -r f; do flag "data file: $f"; done < /tmp/_pp.txt

echo "2. Files larger than 5 MB"
find . -path ./.git -prune -o -type f -size +5M -print > /tmp/_pp.txt
while read -r f; do flag "large file: $f"; done < /tmp/_pp.txt

echo "3. Hard-coded absolute paths"
grep -rnI --exclude-dir=.git --exclude=prepublish_check.sh -E '(/Users/|/home/|/global/|/scratch/|[A-Z]:\\|OneDrive|CloudStorage|Box Sync)' . \
  | grep -v -E 'https?://' \
  && flag "absolute paths found above; move them to config/paths.yml"

echo "4. Credentials or tokens"
grep -rnIi --exclude-dir=.git --exclude=prepublish_check.sh -E '(password|passwd|api[_-]?key|secret|token)\s*[=:]' . \
  && flag "possible credentials found above"

echo "5. Possible patient-level identifiers in code or comments"
grep -rnIi --exclude-dir=.git --exclude=prepublish_check.sh -E '\b(mrn|rln|dob|birthdate|date_of_birth|patient_?id|ssn|record_?linkage)\b' . \
  && flag "review identifier references above (variable names are fine; values or printed records are not)"

echo "6. Jupyter notebooks with saved outputs"
for nb in $(find . -path ./.git -prune -o -name '*.ipynb' -print); do
  if grep -q '"output_type"' "$nb"; then
    flag "notebook has outputs: $nb  (clear with: jupyter nbconvert --clear-output --inplace \"$nb\")"
  fi
done

echo "7. R Markdown / Quarto rendered outputs"
find . -path ./.git -prune -o -type f \( -iname '*.html' -o -iname '*.nb.html' \) -print > /tmp/_pp.txt
while read -r f; do flag "rendered output: $f"; done < /tmp/_pp.txt

echo
if [ "$fail" -eq 0 ]; then echo "No issues found."; else echo "Review the flagged items before pushing."; fi
