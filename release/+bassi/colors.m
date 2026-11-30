function c = colors()
%COLORS  Colour scheme used in all figures (from the paper's plot_info.mat).
c.Pyr = [0.37 0.75 0.49];  c.SOM = [0.17 0.35 0.80];  c.PV = [0.82 0.04 0.04];
% darker = Active, lighter = Passive (plot_info.colors_celltypes_2contexts)
c.Pyr_ctx = [0.16 0.40 0.24; 0.30 0.58 0.40];
c.SOM_ctx = [0.13 0.24 0.51; 0.17 0.35 0.80];
c.PV_ctx  = [0.50 0.06 0.10; 0.82 0.04 0.04];
c.light = @(rgb) 1 - 0.45 * (1 - rgb);           % lighter shade of a colour
c.Sound = [0.30 0.20 0.60];  c.SoundNeg = [0.20 0.00 0.50];  c.Photostim = [1.00 0.70 0.00];
c.SP = [0.30 0.80 1.00];     c.Unmod = [0.50 0.50 0.50];
c.Active = [0 0 0];  c.Passive = [0.5 0.5 0.5];
c.stim = [0.9 0.6 0.0];  c.ctrl = [0.5 0.5 0.5];
c.celltype = @(name) c.(name);
end
