function r = root()
%ROOT  Top folder of the repository (the folder that contains +bassi).
r = fileparts(fileparts(mfilename('fullpath')));
end
