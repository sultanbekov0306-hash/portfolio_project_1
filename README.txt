SDS207 BAYESIAN STATISTICS | GROUP 05
Cookie Cats: Bayesian A/B Test of Player Retention

Group members:
Shamurat Danial; Sultanbekov Nurkeldi; Sultangaziyev Aissultan;
Yerzatkhan Tomiris; Zhalgaskali Elmira.

1. FILES

Group05_Analysis.R   Complete reproducible analysis in base R.
Group05_Data.csv    Cookie Cats A/B-test dataset (90,189 player records).
README.txt          Instructions and description of generated outputs.

Other submission documents (the individual report, presentation, and teamwork
comments) are separate from the R analysis and are not needed to run it.

2. REQUIREMENTS AND HOW TO RUN

Software: R (the analysis was prepared with R 4.6.1 on Windows 11).
Packages: base R only; no package installation is needed. The script uses
standard R functions from stats, graphics, grDevices, and utils.

1) Put Group05_Analysis.R and Group05_Data.csv in the same folder.
2) Open Group05_Analysis.R in RStudio and click Source.
   Alternatively, in a terminal run:
       Rscript Group05_Analysis.R
3) When finished, check the new output/ folder in the dataset's folder.
   The console should display: Cookie Cats analysis completed.

Keep the CSV filename unchanged. The script locates the CSV beside itself
when sourced in RStudio, with a working-directory fallback. It validates
required columns, missing values, duplicate user IDs, experiment groups,
retention indicators, and game-round counts before analyzing the data.

3. DATA AND RESEARCH QUESTION

Source: Cookie Cats Mobile Games A/B Testing dataset (Kaggle),
https://www.kaggle.com/datasets/yufengsui/mobile-games-ab-testing

Each row represents one player. Variables are userid, version,
sum_gamerounds, retention_1, and retention_7. The experiment compares
assignment to gate_30 with assignment to gate_40. The primary outcome is
Day 7 retention; Day 1 retention is secondary.

The target estimand is delta = theta30 - theta40. The analysis estimates
P(delta > 0 | data) and P(delta > 0.005 | data), where 0.005 means a
0.5-percentage-point improvement. The latter is an illustrative practical
threshold, not a stated company target.

4. STATISTICAL METHOD AND REPRODUCIBILITY

For each gate group, the retained-player count is modeled as Binomial(n, theta).
The main prior is Beta(1,1), yielding the exact conjugate Beta posterior.
The script generates 200,000 independent posterior draws (not MCMC), and
reports posterior means, equal-tailed 95% credible intervals, and posterior
probabilities for the difference in retention rates.

Prior sensitivity compares Beta(1,1), Beta(2,8), Beta(20,80), and
Beta(200,800). The three priors centered at 0.20 are illustrative
sensitivity choices, not externally elicited prior beliefs.

Sample-size sensitivity uses 100 random subsamples at each of four sizes
(250, 1,000, 5,000, and 15,000 players per group) with 3,000 posterior
draws per subsample. A posterior predictive check simulates Day 7 retained
counts at the original group sizes. Since it checks the same aggregate
counts used for fitting, this check has limited diagnostic power.

Random seed: set.seed(20261119). Session information, including the R
version and attached packages, is saved in output/RESULTS_README.txt.
Monte Carlo estimates may vary slightly across different R versions or
random-number-generator settings.

5. GENERATED OUTPUTS

The script creates output/ automatically. Its contents are:

Figures (PNG):
  01_retention.png          Observed Day 1 and Day 7 retention
  02_rounds.png             Log-transformed game rounds by assignment
  03_posterior_rates.png    Day 7 posterior retention distributions
  04_difference.png         Posterior difference in percentage points
  05_prior_sensitivity.png  Prior-sensitivity credible intervals
  06_sample_size.png        Interval-width sensitivity to sample size
  07_predictive_check.png   Posterior predictive retained counts

Tables (CSV):
  01_eda.csv                Group sizes, observed retention, game rounds
  02_posterior.csv          Posterior means and 95% credible intervals
  03_prior_sensitivity.csv  Prior comparison and posterior probabilities
  04_sample_size.csv        Repeated-subsample summaries
  05_predictive_check.csv   Observed vs simulated Day 7 counts
  06_day1.csv               Secondary Day 1 posterior analysis

Summary:
  RESULTS_README.txt        Numerical results, key probabilities, sessionInfo()

All probability-valued CSV columns are on the 0-1 scale unless a name or
plot label explicitly indicates percentage points.

6. COLLABORATION AND ACKNOWLEDGEMENTS

The dataset, analysis approach, and interpretation were discussed within
Group 05. ChatGPT was used to assist with R coding.
Statistical calculations and interpretation should be independently reviewed
by the submitting students. No external R packages are required.

Dataset credit: Cookie Cats Mobile Games A/B Testing, Kaggle (link above).
