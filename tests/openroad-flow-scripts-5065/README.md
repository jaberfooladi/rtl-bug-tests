# OpenROAD-flow-scripts: the AutoTuner never tries the upper end of a range

Report: https://github.com/The-OpenROAD-Project/OpenROAD-flow-scripts/issues/5065

The AutoTuner looks for good settings of the flow from RTL to layout. It reads the ranges of its settings from a JSON file. With most of its algorithms the upper
end is left out, so a switch from 0 to 1 is always 0. The search of `hyperopt` then stops at trial 21, and `ax` stops on a range with a step.

- `ranges.py` builds the search space of three ranges for all five algorithms and looks which values can come out. No flow runs, so it takes seconds. It is
  the program of the report with a count at the end.
- `change.diff` gives every algorithm both ends of the range. The open end may be meant that way; the report asks about it.
