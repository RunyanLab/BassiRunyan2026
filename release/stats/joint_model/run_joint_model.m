function results = run_joint_model(nsim_glme, nsim_lme)
%RUN_JOINT_MODEL  Joint cell type x functional group models (Fig. 3 text; ED Fig. 8f; Extended Table 3,
%   rows "Fig. 3 (text) / joint model").
%
%   results = run_joint_model()            % asymptotic tests only (a few minutes)
%   results = run_joint_model(200, 300)    % plus the parametric bootstrap reported in the table (hours)
%
%   Requires the Statistics and Machine Learning Toolbox (fitglme, fitlme); not supported in Octave.
%   Reads data/ed8/neurons_engagement.csv (one row per labelled neuron, 24 photostimulation sessions,
%   5 mice) and writes CSV files to output/joint_model/. The models are described in
%   joint_celltype_group_stats.m. The values in the Extended Data table were computed with R (lme4,
%   lmerTest, emmeans, parametric bootstrap). This MATLAB version reproduces the logistic-model tests
%   closely; for the linear models MATLAB's Satterthwaite df differ from lmerTest's, so p can differ.
if nargin < 1, nsim_glme = 0; end
if nargin < 2, nsim_lme = 0; end
r = fileparts(fileparts(fileparts(mfilename('fullpath'))));
T = readtable(fullfile(r, 'data', 'ed8', 'neurons_engagement.csv'), 'TextType', 'string', 'Delimiter', ',');
T.sig_engaged = lower(string(T.sig_engaged)) == "true";
T.positive = double(T.EI > 0);
T.absEI = abs(T.EI);
code = @(s) replace(replace(replace(s, "Sound Pos", "SoundPos"), "Sound Neg", "SoundNeg"), "S&P", "SoundAndPhotostim");
T.group4 = categorical(code(T.group4), {'Sound', 'Photostim', 'SoundAndPhotostim', 'Unmodulated'});
T.group5 = categorical(code(T.group5), {'SoundPos', 'SoundNeg', 'Photostim', 'SoundAndPhotostim', 'Unmodulated'});
T.celltype = categorical(T.celltype, {'Pyr', 'SOM', 'PV'});
T.session = categorical(T.dataset);
T.mouse = categorical(T.mouse);
fprintf('%d neurons, %d sessions, %d mice\n', height(T), numel(categories(T.session)), numel(categories(T.mouse)));
results = joint_celltype_group_stats(T, 'OutDir', fullfile(r, 'output', 'joint_model'), ...
    'NSimGLME', nsim_glme, 'NSimLME', nsim_lme);
end
