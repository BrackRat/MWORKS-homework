# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Overview

Group course project (数字信号处理课程设计) for MWORKS / Syslab, written in its **M language** (MATLAB-compatible `.m` scripts). It generates a noisy 50 Hz sine, analyses it with an FFT, applies a Butterworth low-pass filter and scores the result with SNR / MSE. Comments, console output, figure text and docs are in Chinese; keep them so.

An earlier Julia version was deliberately removed. Don't reintroduce Julia code.

## Running

Run in Syslab's M environment with the **project root as the working directory** (scripts use relative `data/` and `figures/` paths):

```matlab
addpath('code');
% signal_generation  % do not rerun: data/signal_data.mat is shared
fft_analysis
filter_processing
result_evaluation
supplementary_experiments
research_experiments
validation_experiments
concept_figures
report_figures
```

Headless: put `cd('<project root>');`, `addpath('code');` and the stage names in an entry `.m` file outside the repo, then run `"<Syslab>/Tools/TyMLangDist/mlang.bat" "run('<entry.m>')"` with the TongYuan Julia `bin` folder (`JULIA_HOME` in `~/.syslab/syslab-env.ini`) first on `PATH`. The argument must not contain spaces. Startup takes about a minute.

To run one stage, call only that script; its upstream `.mat` files must exist. There is no build, linter or test suite: check a change by running the affected stage and everything downstream, then comparing the console output with the result tables in `README.md` section 4.

## Architecture

Nine scripts form a pipeline that communicates only through `.mat` files in `data/`:

| Stage | Reads | Writes |
|---|---|---|
| `signal_generation` | `config` | `signal_data.mat` |
| `fft_analysis` | `signal_data.mat` | `fft_results.mat` |
| `filter_processing` | `config`, `signal_data.mat`, `fft_results.mat` (selected variables) | `filter_results.mat` |
| `result_evaluation` | `signal_data.mat`, `filter_results.mat` | `evaluation_results.mat` |
| `supplementary_experiments` | `config`, `signal_data.mat`, `filter_results.mat` (selected variables) | `supplement_results.mat` |
| `research_experiments` | `config`, `signal_data.mat`, `filter_results.mat` (selected variables) | `research_results.mat` |
| `validation_experiments` | `config`, `signal_data.mat`, `fft_results.mat`, `filter_results.mat`, `research_results.mat` (selected variables) | `validation_results.mat` |
| `concept_figures` | `config`, upstream `.mat` files incl. `research_results.mat` (selected variables) | figures only |
| `report_figures` | upstream `.mat` files (selected variables) | figures only |

Each stage also exports its PNGs to its own folder under `figures/`. The variables in each `.mat` are listed in `README.md` section 6.

Everything is a script, not a function, so `config`, `plot_style` and `load` all put variables straight into the shared workspace. Consequences:

- `filter_processing` runs `config` and then loads `signal_data.mat`, which overwrites `Fs`, `f0`, `A`, etc. Changing `filterOrder` / `cutoffFreq` only needs a rerun from `filter_processing`; changing any signal parameter has no effect until `signal_generation` is rerun.
- `result_evaluation` takes `filterOrder` / `cutoffFreq` from `filter_results.mat`, not from `config`.
- `fft_analysis` hardcodes 80 Hz in its energy statistics and conclusions rather than using `cutoffFreq`.
- `plot_style.m` defines colours, sizes and the `styleAxes` / `styleLegend` handles used by every plotting section.

`filteredSignal` is the zero-phase (`filtfilt`) output and the main result. `filteredCausal` (`filter`) is the comparison; its negative SNR comes from phase delay and is expected, not a bug.

## Project rules

- **Don't regenerate the noise.** Everyone shares the committed `data/signal_data.mat`. To redraw later figures, start from `fft_analysis`.
- `config.m` and `plot_style.m` affect the whole group: check with the user before changing them. Each other script has an owner, listed in `README.md` section 1.
- **Figures:** call `plot_style;` before plotting. Colours are fixed per signal: clean = dark grey, noisy = light grey, zero-phase = blue, causal = orange, windowed = aqua. Use Chinese text, label subplots (a)(b)(c), and export with `exportgraphics` at `exportDPI` (300).
- Script names must start with a letter and use only ASCII letters, digits and underscores.
- Results are quoted by hand in `README.md`, `report/figure_guide.md` and the final report (`report/综合工程设计-3-总结报告-初稿.docx`). If numbers or figures change, update all three.
- The final report must stay truthful: cite only references that have been checked to exist, and don't describe team events or experiments that didn't happen.
- `.mat` files are MATLAB 7.3 (HDF5), and rerunning a script changes their bytes even when every variable is identical. A modified `.mat` in `git status` doesn't by itself mean the data changed; compare the variables (e.g. with `h5py`).
