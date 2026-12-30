# The search space that the AutoTuner makes out of three ranges, for each of its algorithms. A range is right if both ends of
# "minmax" can be tried. Then a search of hyperopt with an on/off variable, 40 trials. No flow runs.
import contextlib, io, json, tempfile
from autotuner.utils import read_config
from ray.tune.search.hyperopt import HyperOptSearch

RANGES = {
    "int [0, 1] step 1": {"type": "int", "minmax": [0, 1], "step": 1},
    "int [40, 60] step 5": {"type": "int", "minmax": [40, 60], "step": 5},
    "float [0.0, 0.2] step 0.1": {"type": "float", "minmax": [0.0, 0.2], "step": 0.1},
}


def space(spec, algorithm):
    with tempfile.NamedTemporaryFile("w", suffix=".json") as f:
        json.dump({"KNOB": spec}, f)
        f.flush()
        with contextlib.redirect_stdout(io.StringIO()):  # it prints the name of the file
            return read_config(f.name, "tune", algorithm)[0]


def tried(spec, algorithm):
    """What the algorithm can try, as text, and the lowest and the highest value."""
    config = space(spec, algorithm)
    if algorithm == "ax":  # Ax gets a list of dictionaries: bounds, or a list of values
        values = config[0].get("bounds") or config[0]["values"]
        return config[0], min(values), max(values)
    values = sorted({round(float(config["KNOB"].sample()), 3) for _ in range(3000)})
    text = values if len(values) < 9 else f"{values[0]} to {values[-1]}, {len(values)} different values"
    return text, values[0], values[-1]


wrong = 0
for algorithm in ("hyperopt", "optuna", "random", "pbt", "ax"):
    for name, spec in RANGES.items():
        low, high = spec["minmax"]
        try:
            text, first, last = tried(spec, algorithm)
            right = first <= low + 0.001 and last >= high - 0.001
        except TypeError as error:
            text, right = f"TypeError: {error}", False
        wrong += not right
        print(f"{algorithm}, {name}: {text}{'' if right else '   <-- WRONG'}")

search = HyperOptSearch(space(RANGES["int [0, 1] step 1"], "hyperopt"), metric="m", mode="min")
end = "hyperopt finishes 40 trials"
for trial in range(1, 41):
    try:
        search.suggest(str(trial))
    except AssertionError:
        end = f"hyperopt stops at trial {trial}"
        break
    search.on_trial_complete(str(trial), {"m": trial % 7})
print(f"{wrong} of 15 ranges wrong, {end}")
