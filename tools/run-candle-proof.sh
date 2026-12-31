#!/bin/bash
if [ "$#" -ne 4 ]; then
  echo "../tools/run-candle-proof.sh <.ml file path> <Candle directory> <output path> <number of proofs>"
  echo "This script loads the HOL Light proof '<.ml file path>' in a new Candle session,"
  echo "writes the session's output to a .candle.log file, and inspects it to check"
  echo "whether all proofs are done successfully. If so, it renames the file to"
  echo "<output path>, and prints how many of the <number of proofs> are done."
  echo "CML_HEAP_SIZE sets the heap size of the session in MB (default: 16000)."
  exit 1
fi

# Return the exit code if any statement fails
set -e

# Candle continues with its remaining input after Ctrl-C
trap 'exit 130' INT

s2n_bignum_arch=$(basename "$(pwd)")
candle_sh=$(cd "$2" && pwd)/candle.sh
output_path=${s2n_bignum_arch}/$3
log_path=${output_path%.correct}.log

cd ..

specs=$(./tools/collect-specs.sh "$s2n_bignum_arch" "$1")

export CML_HEAP_SIZE=${CML_HEAP_SIZE:-16000}

# <output path> exists only if the last run succeeded
rm -f "$output_path"

{
  echo '#use "hol.ml";;'
  echo "Cakeml.loadPath := [\"$(pwd)\"; \".\"];;"
  echo "loadt \"${s2n_bignum_arch}/$1\";;"
  echo 'check_axioms ();;'
  for spec in $specs; do
    echo "print_string (\"\\nval ${spec} : thm = \" ^ string_of_thm ${spec} ^ \"\\n\");;"
  done
  echo 'print_string "\nEnd of Candle session\n";;'
} | "$candle_sh" > "$log_path" 2>&1 || true

# A session continues after an error, so its output decides.
if grep -i "error:\|exception:\|^Parsing failed\|LEXER ERROR" "$log_path" ||
   ! grep -q "^End of Candle session" "$log_path"; then
  echo "${s2n_bignum_arch}/$1 had error(s), see $log_path"
  exit 1
fi

mv "$log_path" "$output_path"
num_done=$(ls "$s2n_bignum_arch"/*/*.candle.correct | wc -l)
echo "[$num_done/$4] ${s2n_bignum_arch}/$1 OK ($SECONDS s)"
