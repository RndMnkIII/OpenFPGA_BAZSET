#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# Run one Quartus stage (or the version check) for a core inside the Quartus container.
#
#   run_quartus.sh version
#   run_quartus.sh synth      # quartus_map + quartus_fit + quartus_sta (the author's BUILD.md order)
#   run_quartus.sh assemble   # quartus_asm + quartus_cpf (compressed RBF)
#   run_quartus.sh diag       # optional timing path dump (DIAG_TCL), never fails the job
#   run_quartus.sh io         # raw delays of the SRAM/SDRAM/audio pins (diagnostic, never fails the job)
#
# Environment: IMAGE, PROJECT_DIR, REVISION (+ EXPECTED_QUARTUS for 'version', DIAG_TCL for 'diag',
# FIT_SEED for a fitter seed in 'synth').
# Everything runs from the repository root so the relative QIP paths of the cores
# (../../../../common/analogizer/analogizer.qip) resolve exactly as on a developer's PC.
set -euo pipefail

: "${IMAGE:?IMAGE is required}"
mode="${1:?usage: run_quartus.sh version|synth|assemble|diag|io}"
ws="$(pwd)"

q() {
  docker run --rm -e HOME=/tmp -v "${ws}:/build" -w "/build/${PROJECT_DIR:-.}" "${IMAGE}" "$@"
}

case "${mode}" in
  version)
    q quartus_sh --version | tee "${ws}/quartus_version.txt"
    if [ -n "${EXPECTED_QUARTUS:-}" ] && ! grep -Eq "${EXPECTED_QUARTUS}" "${ws}/quartus_version.txt"; then
      echo "::error::Quartus in ${IMAGE} does not match /${EXPECTED_QUARTUS}/ (see quartus_version.txt)."
      exit 1
    fi
    ;;
  synth)
    : "${PROJECT_DIR:?}" "${REVISION:?}"
    for stage in map fit sta; do
      echo "::group::quartus_${stage} ${REVISION}"
      if [ "${stage}" = fit ] && [ -n "${FIT_SEED:-}" ]; then
        q quartus_fit "${REVISION}" -c "${REVISION}" "--seed=${FIT_SEED}"
      else
        q "quartus_${stage}" "${REVISION}" -c "${REVISION}"
      fi
      echo "::endgroup::"
    done
    ;;
  assemble)
    : "${PROJECT_DIR:?}" "${REVISION:?}"
    echo "::group::quartus_asm ${REVISION}"
    q quartus_asm "${REVISION}" -c "${REVISION}"
    echo "::endgroup::"
    q quartus_cpf -c -o bitstream_compression=on \
      "output_files/${REVISION}.sof" "output_files/${REVISION}_compressed.rbf"
    ls -l "${ws}/${PROJECT_DIR}/output_files/${REVISION}_compressed.rbf"
    ;;
  diag)
    : "${PROJECT_DIR:?}" "${REVISION:?}"
    # Generic dump (no clock names needed), then the core's own script if it has one.
    q quartus_sta -t /build/tools/analogizer_ci/report_failing_paths.tcl "${REVISION}" || echo "::warning::generic timing path dump failed"
    if [ -n "${DIAG_TCL:-}" ] && [ -f "${ws}/${DIAG_TCL}" ]; then
      q quartus_sta -t "/build/${DIAG_TCL}" "${REVISION}" || echo "::warning::timing path dump failed"
    fi
    # Print the worst paths in the job log so they can be read without downloading the artifact.
    d="${ws}/${PROJECT_DIR}/timing_dump"
    for f in slow85_setup_summary slow85_setup_full slow85_recovery_full fast0_hold_summary; do
      if [ -f "${d}/${f}.txt" ]; then
        echo "::group::${f}"
        head -n 260 "${d}/${f}.txt"
        echo "::endgroup::"
      fi
    done
    ;;
  io)
    : "${PROJECT_DIR:?}" "${REVISION:?}"
    q quartus_sta -t /build/tools/analogizer_ci/report_io_paths.tcl "${REVISION}" 2>&1 | grep -E "IO_DIAG|^Done" || echo "::warning::I/O path report failed"
    d="${ws}/${PROJECT_DIR}/io_dump"
    if [ -d "${d}" ]; then
      for f in "${d}"/*.txt; do
        echo "::group::io $(basename "$f" .txt)"
        # worst path of the group: endpoints, clocks, arrival time, then the cell-by-cell data path for the slow corner
        grep -E "^; (From Node|To Node|Launch Clock|Latch Clock|Data Arrival Time|Data Required Time|Slack) " "$f" | head -n 14 || true
        case "$(basename "$f")" in slow85_*) grep -E "^; +[0-9.]+ +; +[0-9.]+ +; +[RF]{2} " "$f" | head -n 24 || true ;; esac
        echo "::endgroup::"
      done
    fi
    ;;
  *)
    echo "unknown mode: ${mode}" >&2
    exit 2
    ;;
esac
