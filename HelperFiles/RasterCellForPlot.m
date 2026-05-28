function [xrast,yrast]=RasterCellForPlot(raster,ytick)
%
% This function takes a raster (first row spikes, second row trials) and
% outputs x and y vectors such that plot(x,y) produces the same raster
% withe vertical lines on the spikes. The size of the line is controlled
% with ytick.
%

for i=1:length(raster(1,:))
    xrast((i-1)*3+1)=raster(1,i);
    xrast((i-1)*3+2)=raster(1,i);
    xrast((i-1)*3+3)=NaN;
    yrast((i-1)*3+1)=raster(2,i)-ytick;
    yrast((i-1)*3+2)=raster(2,i)+ytick;
    yrast((i-1)*3+3)=NaN;
end