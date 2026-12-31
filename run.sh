#!/bin/bash
# Runs the tests in tests/: each one fetches its project from GitHub at the commit named in the report
# and runs twice, on the project as it is there and with the proposed change. A change can be made for a pull request of somebody else;
# then the test also runs with that one only.
#
# usage: ./run.sh [--latest] [name ...]     name: a folder in tests/, for example wb2axip-85; default: all
#   --latest   runs on the newest commit of the project and without the change: is the error still there?
#
# Nothing is installed, and all work files go to a temporary folder (KEEP=1 ./run.sh keeps it).
# Exit status: 0 all results as in the reports, 1 a result is different, 2 a test was left out because a tool is missing.
set -u
here=$(cd "$(dirname "$0")" && pwd)
latest=; [ "${1:-}" = --latest ] && { latest=yes; shift; }
[ $# -gt 0 ] || set -- $(ls "$here/tests")
work=$(mktemp -d) || exit 1
if [ -n "${KEEP:-}" ]; then echo "work files: $work"; else trap 'rm -rf "$work"' EXIT; trap 'exit 130' INT TERM; fi
export PYTHONDONTWRITEBYTECODE=1

# The network may fail for a moment, so every download gets three tries.
again() { "$@" || { sleep 5; "$@"; } || { sleep 20; "$@"; }; }

# One commit of a project on GitHub: fetch FOLDER OWNER/PROJECT COMMIT [PATH ...]; with paths, only these files.
fetch() {
  local folder=$1 url=https://github.com/$2 commit=$3 filter=; shift 3
  git init -q "$folder" && git -C "$folder" remote add origin "$url" || return 1
  [ $# = 0 ] || { git -C "$folder" sparse-checkout set --no-cone "$@" && filter=--filter=blob:none || return 1; }
  again git -C "$folder" fetch -q --depth 1 $filter origin "$commit" && again git -C "$folder" checkout -q FETCH_HEAD
}

# What the test needs and this computer does not have: programs ($tools), a certain version of Verilator ($verilator) and Python modules ($modules).
missing() {
  local t
  for t in git $tools; do command -v "$t" > /dev/null || printf ', %s' "$t"; done
  if [ -n "$verilator" ] && t=$(verilator --version 2> /dev/null | cut -d' ' -f2) && [ -n "$t" ]; then
    awk -v have="$t" -v need="$verilator" 'BEGIN {exit !(have + 0 >= need + 0)}' || printf ', Verilator %s or newer (here is %s)' "$verilator" "$t"
  fi
  for t in $modules; do python3 -c "import $t" 2> /dev/null || printf ', %s' "the Python package $t"; done
}

# One run in a folder with the sources; the result is the last line of the output that matches $result.
run_once() {      # folder, what this is, expected result
  local log=$work/$name/$1.log got
  ( cd "$work/$name/$1" && run_test ) > "$log" 2>&1
  got=$(grep -aE "$result" "$log" | tail -1 | tr -d '\r')
  if [ -z "$got" ]; then printf '  %-16s the test did not run to its end:\n' "$2"; tail -15 "$log" | cut -c1-200 | sed 's/^/    /'; return 1
  elif [ -n "$latest" ]; then printf '  %-16s %s\n' "$2" "$got"
  elif [ "$got" = "$3" ]; then printf '  %-16s %-54s as in the report\n' "$2" "$got"
  else printf '  %-16s %-54s NOT AS EXPECTED: %s\n' "$2" "$got" "$3"; return 1; fi
}

test_one() {      # name; 0 as expected, 1 not, 2 left out
  local name=$1 dir=$here/tests/$1 bad=0 m
  local project commit report tools verilator= modules= paths= pull= from=original result before after      # set by test.sh
  echo; [ -f "$dir/test.sh" ] || { echo "$name: there is no such folder in tests/"; return 1; }
  prepare() { :; }      # a test may replace this to fetch more sources
  . "$dir/test.sh"
  echo "$name: https://github.com/$project, $([ -n "$latest" ] && echo "newest commit" || echo "commit ${commit:0:7}")"
  m=$(missing); [ -z "$m" ] || { echo "  left out, missing here: ${m#, }"; return 2; }
  mkdir "$work/$name" && cd "$work/$name" || return 1
  fetch original "$project" "$([ -n "$latest" ] && echo HEAD || echo "$commit")" $paths && prepare || { echo "  the sources could not be fetched"; return 1; }
  if [ -n "$latest" ]; then run_once original "$(git -C original log -1 --format='%h, %cs')"; return; fi
  if [ -n "$pull" ]; then from=pull; echo "  the change is made for pull request ${pull% *} and goes on top of it"; fetch pull "$project" "${pull#* }" || { echo "  pull request ${pull% *} could not be fetched"; return 1; }; fi
  cp -R $from changed && git -C changed apply "$dir/change.diff" || { echo "  the change does not apply"; return 1; }
  run_once original "as it is" "$before" || bad=1
  [ -z "$pull" ] || run_once pull "with ${pull% *} only" "$before" || bad=1
  run_once changed "with the change" "$after" || bad=1
  return $bad
}

good=0; wrong=; left=
for t; do
  ( test_one "$t" ); case $? in 0) good=$((good + 1)) ;; 2) left="$left $t" ;; *) wrong="$wrong $t" ;; esac
done
echo
[ -n "$latest" ] && echo "$good of $# tests ran on the newest commit" || echo "$good of $# tests: results as in the report"
[ -z "$left" ]  || echo "left out because a tool is missing, see \"What you need\" in README.md:$left"
[ -z "$wrong" ] || { echo "not as expected:$wrong"; exit 1; }
[ -z "$left" ] || exit 2
