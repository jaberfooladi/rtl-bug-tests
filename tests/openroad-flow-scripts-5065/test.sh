report=https://github.com/The-OpenROAD-Project/OpenROAD-flow-scripts/issues/5065
project=The-OpenROAD-Project/OpenROAD-flow-scripts
commit=a6e29d41db7c61e295ed7c231c337d1c5fb38035
paths="/tools/AutoTuner/"
tools="python3"
modules="ray.tune hyperopt yaml"      # a part of the project's tools/AutoTuner/requirements.txt, see requirements.txt

result='ranges wrong, '
before='12 of 15 ranges wrong, hyperopt stops at trial 21'
after='0 of 15 ranges wrong, hyperopt finishes 40 trials'

run_test() {
  cp "$dir/ranges.py" .
  PYTHONPATH=tools/AutoTuner/src python3 ranges.py
}
