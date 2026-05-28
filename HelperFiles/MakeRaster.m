function [raster,rasterForPlot,singleSpkTr]=MakeRaster(spkTrain,refTimes,twin,spikeWidth)

% This function takes a 1D array of spike times (spkTrain) and a 1D array
% of event times (refTimes) and makes a raster (2D array with 2 rows: first
% row times and second row trial/event number). It also outputs a 2D array
% for plotting the raster with spikes showing as vertical ticks, and a 1D
% array with all the spikes in time relative to the event onset. The input
% twin specifies the time around event onset that will be used for the
% raster. Optional argument spikeWidth (default=0.4) specifies the height
% of the tick representing each spike.
%
% Example Usage
% [r,rp,spk]=MakeRaster(spkT,rT,[-0.5 2]); 

if nargin<4 || isempty(spikeWidth)
    spikeWidth=0.4; % 
end

% Eliminate stimuli outside of the spike train of the neuron
refTimes((refTimes - (min(spkTrain)-0.5))<0)=[];
refTimes((refTimes - max(spkTrain))>0)=[];

nStim=length(refTimes);

if size(spkTrain,1)>1  % make spkTrain a row vector
    spkTrain=spkTrain';
end

% make raster
rast1=[];
rast2=[];
for itrl=1:nStim %ordinal numbering of trials
    aux=spkTrain(spkTrain>(refTimes(itrl)+twin(1)) & spkTrain<=(refTimes(itrl)+twin(2)))-refTimes(itrl);
    rast1=[rast1 aux];
    rast2=[rast2 itrl*ones(1,length(aux))];
end

if ~isempty(rast1)
    raster=[rast1;rast2];
    [x,y]=RasterCellForPlot(raster,spikeWidth);
    rasterForPlot=[x;y];
    singleSpkTr=sort(rast1);
else
    raster=[rast1;rast2];
    rasterForPlot=[rast1;rast2];
    singleSpkTr=sort(rast1);
end


