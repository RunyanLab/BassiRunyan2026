function make_all_figures()
%MAKE_ALL_FIGURES  Regenerate Figures 1-3 and the data panels of Extended Data Figs 2-9.
%   Writes output/figures/*.pdf and *.png (MATLAB) or *.png (GNU Octave), and the statistics
%   tables to output/tables/. Statistics are cached in output/stats/; delete that folder to
%   recompute them from data/.
%
%   GNU Octave: run each figure in its own Octave session (e.g. octave --eval "setup; fig2"),
%   because Octave's Qt renderer can misplace panels when several figures are printed in one session.
setup();
make_statistics_tables();
fig1(); fig2(); fig3();
extended_data();
fprintf('Done. Figures are in %s\n', fullfile(bassi.root(), 'output', 'figures'));
end
