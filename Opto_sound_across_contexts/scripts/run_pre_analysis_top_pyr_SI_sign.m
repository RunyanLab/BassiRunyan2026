%% Pre vs post and pre vs (post - pre) scatters of sound-responsive neurons, colored by sound index (SI) sign
% Alternate version of Section (1) of run_pre_analysis_top_pyr.m (R4 Major 2, pre-stimulus activity).
% Added 2026-11-20: a second scatter per context, pre vs (post - pre), same coloring.
% Note: R(pre, post - pre) has a built-in negative bias, since pre (and its noise) is on both axes.
% Same neurons, same x/y values and same plotting function (scatter_index_sigcells_histogram_optional)
% as the original, but each neuron is colored by the sign of its SI (sound.mod):
%   SI > 0 (sound-enhanced)   -> COL_POS
%   SI < 0 (sound-suppressed) -> COL_NEG
% By default the SI comes from the same context as the plotted data (Active SI for the Active panel,
% Passive SI for the Passive panel). Set SI_CTX = 1 (or 2) to color both panels by the Active (or
% Passive) SI instead, so each neuron keeps the same color in both panels.
% No |SI| threshold is applied (SI_THR = 0). Neurons with SI exactly 0 or NaN are left out (none in
% sessions 1-24).
% The plotting function treats each group like a cell type, so the R value printed in each color and
% the saved stats/table are per SI-sign group. Outputs go to by_SI_sign/ subfolders; the original
% panels are not overwritten.
% Counts (sessions 1-24, checked from sound.mat 2026-11-20):
%   all sound-responsive: Active SI>0 888 / SI<0 1289;  Passive SI>0 1248 / SI<0 929
%   sound-responsive Pyr: Active SI>0 757 / SI<0 1135;  Passive SI>0 1060 / SI<0 832

%% Paths and options
% data_dir = 'W:\Connie\results\Bassi2025\data';
% out_root = 'W:\Connie\results\Bassi2025\fig3\reviews\pre_stim_pyr';
% On the Mac:
data_dir = '/Users/carolinerunyan/Documents/Bassi et al analysis from Connie/Bassi2025/data';
out_root = '/Users/carolinerunyan/Documents/Bassi et al analysis from Connie/Bassi2025/fig3/reviews/pre_stim_pyr_new';

COL_POS = [0.85 0.33 0.10];   % SI > 0
COL_NEG = [0.00 0.45 0.74];   % SI < 0
SI_CTX  = [];                 % [] = same context as the panel; 1 = Active SI; 2 = Passive SI
SI_THR  = 0;                  % SI > SI_THR vs SI < -SI_THR
n_sessions = 24;

cd(data_dir)
load('sound.mat'); load('avg_responses.mat'); load('all_celltypes.mat'); load('plot_info.mat')

%% Sound-responsive neurons (as in the original script)
sound_neurons = {};      % sound responsive (all cell types)
sound_neurons_pyr = {};  % sound responsive and Pyr
for d = 1:n_sessions
    sound_neurons{d}.pyr_cells = sound.sig_cells{1, d};
    sound_neurons_pyr{d}.pyr_cells = intersect(sound.sig_cells{1, d}, all_celltypes{d}.pyr_cells);
end

plot_info.colors_celltypes = [COL_POS; COL_NEG];
ctx_names = {'Active', 'Passive'};
populations = struct( ...
    'cells',   {sound_neurons, sound_neurons_pyr}, ...
    'savedir', {fullfile(out_root, 'by_SI_sign'), ...
                fullfile(out_root, 'sound_responsive_and_pyr', 'by_SI_sign')});

% post - pre on sound-only trials (same as diff_sounds from calculate_avg_differences)
post_minus_pre = cellfun(@(post, pre) post - pre, avg_responses.avg_ctrl_post(:, 1:2), ...
    avg_responses.avg_ctrl_pre(:, 1:2), 'UniformOutput', false);

%% Scatters colored by SI sign: (1) pre vs post, (2) pre vs post - pre
for p = 1:numel(populations)
    current_save_dir = populations(p).savedir;
    stats = cell(1, 2);
    stats_diff = cell(1, 2);
    for ctx = 1:2
        if isempty(SI_CTX), si_ctx = ctx; else, si_ctx = SI_CTX; end
        groups = split_by_si_sign(populations(p).cells, sound.mod(:, si_ctx), SI_THR);

        xlab = [ctx_names{ctx} ' Pre Mean (ΔF\F)'];
        ylab = [ctx_names{ctx} ' Post Mean (ΔF\F)'];
        [~, ~, ~, stats{ctx}] = scatter_index_sigcells_histogram_optional([], groups, ...
            [{avg_responses.avg_ctrl_pre{:, ctx}}', {avg_responses.avg_ctrl_post{:, ctx}}'], ...
            plot_info, current_save_dir, xlab, ylab, 0, 1, [-0.05, 1.8]);

        % same figure with a legend (saved with suffix _legend)
        n_pos = sum(cellfun(@(g) numel(g.SI_pos), groups));
        n_neg = sum(cellfun(@(g) numel(g.SI_neg), groups));
        add_si_legend_and_save(current_save_dir, xlab, ylab, COL_POS, COL_NEG, n_pos, n_neg, ...
            ctx_names{si_ctx}, SI_THR);

        % (2) pre vs post - pre. unity_line = -1 draws dashed lines at y = 0 and x = 0.
        % y limits cover every neuron (Active range -0.89 to 1.34).
        ylab_d = [ctx_names{ctx} ' Post - Pre Mean (ΔF\F)'];
        [~, ~, ~, stats_diff{ctx}] = scatter_index_sigcells_histogram_optional([], groups, ...
            [{avg_responses.avg_ctrl_pre{:, ctx}}', post_minus_pre(:, ctx)], ...
            plot_info, current_save_dir, xlab, ylab_d, 0, -1, [-0.05, 1.8; -1, 1.4]);
        add_si_legend_and_save(current_save_dir, xlab, ylab_d, COL_POS, COL_NEG, n_pos, n_neg, ...
            ctx_names{si_ctx}, SI_THR, 'best');
    end

    labels = {'active', 'passive'};
    tables = {stats, 'table_fig3_prepost_by_SI_sign'; ...
              stats_diff, 'table_fig3_pre_vs_postminuspre_by_SI_sign'};
    for t = 1:size(tables, 1)
        table_out = [];
        for i = 1:2
            S = unwrap_cells_in_struct(tables{t, 1}{i});
            table = struct2table_recursive(S, labels{i}, {'bootstat', 'ci'});
            table_out = [table_out; table];
        end
        save(fullfile(current_save_dir, [tables{t, 2} '.mat']), 'table_out');
        writetable(table_out, fullfile(current_save_dir, [tables{t, 2} '.csv']));
    end
end

%% Local functions
function groups = split_by_si_sign(cells, si, thr)
% cells{d}.pyr_cells = neuron indices; si{d} = SI vector for session d (same indexing)
groups = cell(1, numel(cells));
for d = 1:numel(cells)
    c = cells{d}.pyr_cells(:)';
    s = si{d}(c);
    groups{d}.SI_pos = c(s > thr);
    groups{d}.SI_neg = c(s < -thr);
end
end

function add_si_legend_and_save(save_path, string1, string2, col_pos, col_neg, n_pos, n_neg, si_ctx_name, thr, loc)
if nargin < 10, loc = 'southeast'; end
fig = figure(2324);   % figure used by scatter_index_sigcells_histogram_optional
ax = findobj(fig, 'Type', 'axes', 'Visible', 'on');
ax = ax(1);
hold(ax, 'on');
h1 = scatter(ax, NaN, NaN, 'MarkerEdgeColor', col_pos, 'LineWidth', 1, 'SizeData', 10);
h2 = scatter(ax, NaN, NaN, 'MarkerEdgeColor', col_neg, 'LineWidth', 1, 'SizeData', 10);
lg = legend([h1 h2], {sprintf('%s SI > %g (n = %d)', si_ctx_name, thr, n_pos), ...
                      sprintf('%s SI < %g (n = %d)', si_ctx_name, -thr, n_neg)}, ...
            'Location', loc, 'Box', 'off', 'FontSize', 6);
lg.ItemTokenSize = [6 6];
% file names as in scatter_index_sigcells_histogram_optional (sig_mod_boot empty -> 0)
string1 = strrep(strrep(string1, '\Delta', 'Δ'), '\', '');
string2 = strrep(strrep(string2, '\Delta', 'Δ'), '\', '');
base = fullfile(save_path, ['scatter_index_sigcells_histogram0_' string1 '_' string2 '_legend']);
saveas(fig, [base '.png']);
saveas(fig, [base '.svg']);
exportgraphics(fig, [base '.pdf'], 'ContentType', 'vector');
end
