function f = datafile(varargin)
%DATAFILE  Full path of a file in data/, e.g. bassi.datafile('fig1','f_peak_fractions_by_session.csv').
f = fullfile(bassi.root(), 'data', varargin{:});
if ~exist(f, 'file')
    error('bassi:datafile', 'Data file not found: %s', f);
end
end
