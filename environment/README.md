# Software environment

| Part | Software | Versions |
|---|---|---|
| Exposure processing and metrics (`code/01_*`, `code/02_*`) | Python 3.12 (Savio cluster, UC Berkeley) | `requirements-python.txt` |
| Exposure statistics and figures (`code/03_*`) | R 4.5.2 | `R_sessionInfo_exposure.txt` |
| Health analysis (`code/05_*` to `code/07_*`) | R 4.4.3 | Packages loaded at the top of each script (`pacman::p_load`): tidyverse, magrittr, sf, tigris, zctaCrosswalk, lme4, gnm |

To recreate the Python environment:

```bash
pip install -r environment/requirements-python.txt
```
