function setup()
%SETUP  Add the repository folders to the MATLAB path.
r = fileparts(mfilename('fullpath'));
addpath(r, fullfile(r, 'figures'), fullfile(r, 'stats'));
end
