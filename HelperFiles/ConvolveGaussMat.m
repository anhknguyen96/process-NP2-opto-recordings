function [SmoothMat,time]=ConvolveGaussMat(filename,stdv,dt,tlim,MakePlot)

% This function convolves (smooths) a cell array Mat containing a point 
% process on each elemment with a (normalized) Gaussian kernel of width 
% stdv. The output is sampled resolution dt. The smoothed output is 
% evaluated from tlim(1) until tlim(2). To avoid edge effects, the smoothed 
% point processess are transiently extended beyond tlim (by an amount equal 
% to 8*stdv).
%
% Inputs
%
% filename. Either the input cell array Mat (one spike train per element)
% or a .mat file containing Mat.
%
% Optional arguments
%
% stdv. scalar. Standard deviation of the gaussian kernel in s. Default = 0.01 s.
% dt. scalar. Sampling of the output. Default = stdv/5.
% tlim. 1D two element array with the initial and final times to be
% considered (for all spike trains). Default = min(t) max(t) in Mat.
% MakePlot. Specify if figure plotting output is produced. Default is No.
%
% Outputs
%
% SmoothMat. 2D array. Each column is the smoothed spike train of one cell.
% The units of SmoothMat are Hz.
% time. 1D array containing the times at which the smoothed signal is
% smapled.

% Get necessary input (spike data)
if iscell(filename)
   Mat=filename; % Input spike data as a cell array with one element per neuron
else
   load(filename) % load .mat file with the spike data (cell array called Mat) and shank/neuron index (2D array called Ind)
end

nCells=length(Mat);

% Define optional inputs
if nargin<2 || isempty(stdv)
    stdv=0.01;
end

if nargin<3 || isempty(dt)
    dt=stdv/5;
end

if nargin<4 || isempty(tlim)
    tmin=10000000;
    tmax=0;
    for i=1:nCells
        tmin=min([tmin min(Mat{i})]);
        tmax=max([tmax max(Mat{i})]);
    end
    tlim=[tmin tmax];
end

if nargin<5 || isempty(MakePlot)
    MakePlot=0;
end
    
% Define method for doing the smoothing. Approach=1 does it spike by spike
% for each cell, Approach=2 does it in one step for all spikes in a period
% of length nSec for each cell. For the data sets we tried, Approach=2 with
% nSec = 2-4 sec is fastest.
Approach=2; 
nSec=4;

% times where the output will be sampled, extended to avoid edge effects
tvec=tlim(1)-8*stdv:dt:tlim(2)+8*stdv; %times where time series will be evaluated
rangeInd=ceil(6*stdv/dt); %number of dt's that fit into 6 stdv (rounded upwards)

csign=zeros(nCells,length(tvec)); %initialize output
for i=1:nCells
    spkt=Mat{i}(Mat{i}>tlim(1) & Mat{i}<=tlim(end)); %select spikes within specified time limits
    s=size(spkt);
    if s(1)==1 && s(2)>1 %make sure spkt is a 1d column array
        spkt=spkt';
    end    
    if length(spkt)>1 % smooth only if there are any spikes in the relevant period
        if Approach==1 % Approach 1: Smooth 1 spike at a time.
            for iSpk=1:length(spkt) % go over spikes in the spike train of cell i
                tSpk=spkt(iSpk);
                currInd=find(((tvec-tSpk).^2)==min(((tvec-tSpk).^2))); %find closest value in tvec to the current spike time
                csign(i,currInd-rangeInd:currInd+rangeInd)=csign(i,currInd-rangeInd:currInd+rangeInd)+normpdf(tvec(currInd-rangeInd:currInd+rangeInd),tSpk,stdv);           
            end
        else           % Approach 2: Smooth simultaneously all spikes in windows of length nSec
            tBeg=tlim(1);
            tEnd=tBeg+nSec;
            if tEnd> tlim(2)
                tEnd = tlim(2);
            end
            while tEnd<=tlim(2)
                currSpks=find(spkt>tBeg & spkt<=tEnd);
                if ~isempty(currSpks)
                    currTind=find(tvec>tBeg & tvec<=tEnd);
                    currTind=[currTind(1)-rangeInd:1:currTind(end)+rangeInd];
                    tMat=repmat(tvec(currTind),length(currSpks),1);
                    mu=repmat(spkt(currSpks),1,length(currTind));
                    sig=repmat(stdv*ones(length(currSpks),1),1,length(currTind));
                    if length(currSpks)>1
                        csign(i,currTind)=csign(i,currTind)+sum(normpdf(tMat,mu,sig));
                    elseif length(spkt)==1
                        csign(i,currTind)=csign(i,currTind)+normpdf(tMat,mu,sig);
                    end   
                end
                tBeg=tEnd;
                tEnd=tEnd+nSec;
            end   
            tEnd=tlim(2);
            currSpks=find(spkt>tBeg & spkt<=tEnd);
            if ~isempty(currSpks) % perform one last iteration to get spikes near the end of tlim
                currTind=find(tvec>tBeg & tvec<=tEnd);
                currTind=[currTind(1)-rangeInd:1:currTind(end)+rangeInd];
                tMat=repmat(tvec(currTind),length(currSpks),1);
                mu=repmat(spkt(currSpks),1,length(currTind));
                sig=repmat(stdv*ones(length(currSpks),1),1,length(currTind));
                if length(currSpks)>1
                    csign(i,currTind)=csign(i,currTind)+sum(normpdf(tMat,mu,sig));
                elseif length(spkt)==1
                    csign(i,currTind)=csign(i,currTind)+normpdf(tMat,mu,sig);
                end
            end                
        end
        
    elseif length(spkt)==1
        currInd=find(((tvec-spkt).^2)==min(((tvec-spkt).^2))); %find closest value in tvec to the single spike time
        csign(i,currInd-rangeInd:currInd+rangeInd)=csign(i,currInd-rangeInd:currInd+rangeInd)+normpdf(tvec(currInd-rangeInd:currInd+rangeInd),spkt,stdv);           
    end
    %disp(['Cell ' num2str(i) ' done!!'])
end
% eliminate results from times outside tlim
SmoothMat=csign(:,tvec>tlim(1) & tvec<=tlim(2))'; 
time=tvec(tvec>tlim(1) & tvec<=tlim(2));

% Plot results if appropriate
if MakePlot==1
    
    if iscell(filename)
        figure('position',[14   66  1367  739])
    else
        figure('position',[14   66  1367  739],'name','filename')
    end
    
    subplot(4,1,1),imagesc(time,1:nCells,SmoothMat')
    xlim(tlim)
    xlabel('Time (s)')
    ylabel('Cell')
    h=colorbar;
    h.Label.String = 'Firing Rate (Hz)';
    pos1=get(gca,'position');
    title('Full Recording')
    
    subplot(4,1,2),plot(time,mean(SmoothMat')+std(SmoothMat'),'r'),hold on
    plot(time,mean(SmoothMat'),'k')
    xlim(tlim)
    xlabel('Time (s)')
    ylabel('Firing Rate (Hz)')
    legend('Mean PR','Mean+STD PR');
    pos2=get(gca,'position');
    title('Full Recording')
    
    subplot(4,1,3),imagesc(time,1:nCells,SmoothMat')
    tDetail=mean(tlim);
    xlim([tDetail tDetail+10])
    xlabel('Time (s)')
    ylabel('Cell')
    h=colorbar;
    h.Label.String = 'Firing Rate (Hz)';
    pos3=get(gca,'position');
    title('Sample 10 sec in middle of Recording')
    
    subplot(4,1,4),plot(time,mean(SmoothMat'),'k'),hold on
    plot(time,mean(SmoothMat')+std(SmoothMat'),'r')
    xlim([tDetail tDetail+10])
    xlabel('Time (s)')
    ylabel('Firing Rate (Hz)')
    legend('Mean PR','Mean+STD PR')
    pos4=get(gca,'position');
    title('Sample 10 sec in middle of Recording')
    
    subplot(4,1,1),set(gca,'position',[pos1(1) pos1(2) pos2(3) pos1(4)])
    subplot(4,1,3),set(gca,'position',[pos3(1) pos3(2) pos4(3) pos3(4)])
    
end
clearvars -except SmoothMat time


