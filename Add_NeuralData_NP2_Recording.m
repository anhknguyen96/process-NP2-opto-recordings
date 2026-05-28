% Update the 'RecordingInfo' file created when removing teh artefact of LED
% silencing in in a NP2 recording to include all neural information
% 20.08.2021 Raphael Steinfeld

clc
clear all
close all

%% Some info about the recording:

MouseName               = 'opto_OM45_010525';
Path2RecordingData      = 'H:\Recordings Anh\opto_OM45_010525_g0\opto_OM45_010525_g0_imec0\';
FilenameRecording       = 'temp_wh.dat';
ChannelNo               = 384;


addpath 'HelperFiles'
load([Path2RecordingData MouseName '.mat'])

%% Get the Spikes

fprintf('Getting the Spiketimes.......................................................................')
ACx_Spikes = {};


cd(Path2RecordingData);
[Spike, Shank] = GetSpikeTimes_NP2;
[Shank,sorti] = sort(Shank);
Spike = Spike(sorti);
if length(Spike)
    
    for i = 1:length(Spike)
        Spike(2,i) = {Shank(i)};
    end
    
    ACx_Spikes = [ACx_Spikes,Spike];
end
cd ..

ACx_Spikes = cell2table(ACx_Spikes','VariableName',{'SpikeTimes','ShankNumber'});
RecordingInfo.Neurons = ACx_Spikes;
clear  i ACxShanks ACx_Spikes Spike sorti

fprintf('[DONE]\n')

%% CalculateAverage Waveform for each Unit

fprintf('Now calculating the average waveform of each unit across time ...............................')
Parts = 20;
mkdir(Path2RecordingData,'Average Waveforms')


% Now run through the loop for each neuron
TotalMainWaves = [];
for Cell = 1:length(RecordingInfo.Neurons.SpikeTimes)
    Neuron = RecordingInfo.Neurons.SpikeTimes{Cell,1};
    
    fp = fopen([Path2RecordingData ,filesep, FilenameRecording], 'r');
    
    fseek(fp,0,'eof');
    Samples = ftell(fp)/2;
    fseek(fp,0,'bof');
    
    
    
    
    Chunk = floor(Samples/ChannelNo/Parts);
    
    Bins = zeros(1,Parts);
    for i = 1:Parts
        Bins(i) = i*Chunk - Chunk/2;
    end
    Distribution = hist(Neuron,Bins);
    meanWaves = zeros(Parts,ChannelNo,90);
    for r = 1: Parts
        
        Waves = zeros(ChannelNo,90);
        
        for i = 1:Distribution(r)
            if r == 1
                fseek(fp, (Neuron(i)-25)*2*ChannelNo, 'bof');
            else
                fseek(fp, (Neuron(i+sum(Distribution(r-1)))-25)*2*ChannelNo, 'bof') ;
            end
            Waves = Waves + fread(fp, [ChannelNo 90], 'int16');
        end
        meanWaves(r,:,:) = Waves/Distribution(r);
        for q = 1:ChannelNo
            meanWaves(r,q,:) = squeeze(meanWaves(r,q,:)) - squeeze(nanmean(meanWaves(r,q,1:10)));
        end
        clear Waves
    end
    fclose(fp);
    
    for Channel = 1: ChannelNo
        Waves = squeeze(meanWaves(:,Channel,:));
        CorrCoeffs = corrcoef(Waves');
        Corr = zeros(Parts,Parts);
        for i = 1:Parts
            x = Waves(i,:);
            for j = i:Parts
                y = Waves(j,:);
                [xcorr_vec,lag] = xcorr(x-mean(x),y-mean(y));
                Corr(i,j) = xcorr_vec(lag==0);
                Corr(j,i) = Corr(i,j);
            end
        end
        TotalCorr(Channel,:,:) = Corr;
        TotalCorrCoeffs(Channel,:,:) = CorrCoeffs;
    end
    
    save([Path2RecordingData,'Average Waveforms/StabilityData_ACxNeuron_',num2str(Cell)],'meanWaves','TotalCorr','TotalCorrCoeffs','Distribution');
    
    Channels = ChannelNo;
    NeuronCenter = zeros(Channels,1);
    for Channel = 1:Channels
        NeuronCenter(Channel,1) = max(max(squeeze(meanWaves(:,Channel,:))));
        NeuronCenter(Channel,2) = min(min(squeeze(meanWaves(:,Channel,:))));
        NeuronCenter(Channel,3) = NeuronCenter(Channel,1) - NeuronCenter(Channel,2);
    end
    [~, order] = sort(NeuronCenter(:,3),'descend');
    MainWaves = [squeeze(meanWaves(:,order(1),:)),squeeze(meanWaves(:,order(2),:)),squeeze(meanWaves(:,order(3),:))];
    TotalMainWaves = [TotalMainWaves;MainWaves];
    clear meanWaves Neuron fp
end




CellValues = zeros(length(RecordingInfo.Neurons.SpikeTimes),3);
for Cell = 1 : length(CellValues(:,1))
    Matrix =  corrcoef(TotalMainWaves((1:Parts)+Parts*(Cell-1),:)');
    Diagonal = tril(Matrix,-1);
    Values = Diagonal(:);
    Values = Values(Values~=0);
    Values(isnan(Values)) = 0;
    
    
    CellValues(Cell,1) = mean(Values);
    CellValues(Cell,2) = std(Values);
    
    % Average FR
    Spikes = RecordingInfo.Neurons.SpikeTimes{Cell,1};
    
    Spikes = unique(Spikes);
    
    Spikes = Spikes/30000;
    Spikes = Spikes - Spikes(1);
    
    Duration = Spikes(end);
    
    CellValues(Cell,3) = numel(Spikes)/Duration;
    
    clear Matric Diagobal Values Spikes Duration
    
end

CellValues = array2table(CellValues,'VariableNames', {'MeanAutoCorr', 'Correlation_std','MeanFR'});

clearvars -except CellValues RecordingInfo Path2RecordingData MouseName Probe filename_OF filename_bonsai VideoAvalable FilenameRecording ChannelNo
fprintf('[DONE]\n')

%% CalculateAverage SpikeWidth and spike duration (peak to valley)

fprintf('Now calculating the average spike width of each unit ........................................')

TotalMainWaves = [];
for Cell = 1:length(RecordingInfo.Neurons.SpikeTimes)
    Neuron = RecordingInfo.Neurons.SpikeTimes{Cell,1};
    Shank = RecordingInfo.Neurons.ShankNumber(Cell);
    
    fp = fopen([Path2RecordingData  filesep FilenameRecording], 'r');
    
    fseek(fp,0,'eof');
    Samples = ftell(fp)/2;
    fseek(fp,0,'bof');
    
    
    Chunk = floor(Samples/ChannelNo);
    
    meanWaves = zeros(ChannelNo,90);
    
    Waves = zeros(ChannelNo,90);
    
    for i = 1:numel(Neuron)
        
        fseek(fp, (Neuron(i)-25)*2*ChannelNo, 'bof');
        NewWave = fread(fp, [ChannelNo 90], 'short');
        if size(NewWave,2) == 90
            Waves = Waves + NewWave;
        end
        clear NewWave
        
    end
    meanWaves(:,:) = Waves/numel(Neuron);
    
    for q = 1:ChannelNo
        meanWaves(q,:) = squeeze(meanWaves(q,:)) - squeeze(nanmean(meanWaves(q,1:10)));
    end
    clear Waves
    
    fclose(fp);
    
    %Find the channel with the biggest amplitude
    Channels = ChannelNo;
    NeuronCenter = zeros(Channels,1);
    for Channel = 1:Channels
        NeuronCenter(Channel,1) = max(max(squeeze(meanWaves(Channel,:))));
        NeuronCenter(Channel,2) = min(min(squeeze(meanWaves(Channel,:))));
        NeuronCenter(Channel,3) = NeuronCenter(Channel,1) - NeuronCenter(Channel,2);
    end
    [~, order] = sort(NeuronCenter(:,3),'descend');
    MainWave = squeeze(meanWaves(order(1),:));
    
    % Find the last and first time point the voltage is smaller than half
    % the peak again
    MaxSpike = min(MainWave);
    Time_MaxSpike = find(MainWave==MaxSpike);
    Spike_Width = MainWave(Time_MaxSpike:end);
    
    TargetVoltages = (MainWave >= MaxSpike*.5);
    MainWave(TargetVoltages==0) = NaN;
    HalfSpike = find(isnan(MainWave));
    
    if unique(diff(HalfSpike)) == 1
        SpikeWidth(Cell,1) = (HalfSpike(end)-HalfSpike(1))/30;
    elseif numel(unique(diff(HalfSpike))) == 2 && isnan(MainWave(end))
        HalfSpike = HalfSpike(1:end-1);
        SpikeWidth(Cell,1) = (HalfSpike(end)-HalfSpike(1))/30;
        disp('Fixed an issue here')
    else
        disp('Complex Spike!')
        SpikeWidth(Cell,1) = NaN;
    end
    
    % find the valley after the spike peak:
    Time_MinSpike = find(Spike_Width == max(Spike_Width));
    if numel(Time_MinSpike)>1
        disp('Complex spike duration')
        SpikeDuration(Cell,1) = NaN;
    else
        SpikeDuration(Cell,1) = (Time_MinSpike)/30;
    end
    
    clear meanWaves Neuron fp HalfSpike MainWave NeuronCenter Time_MinSpike Time_MaxSpike Spike_Width MaxSpike
end

SpikeWidths = array2table(SpikeWidth,'VariableNames', {'SpikeWidth'});
Spike_Duration = array2table(SpikeDuration,'VariableNames', {'Peak2Valley'});
fprintf('[DONE]\n')

disp(['Width Range:    ' num2str([min(SpikeWidth) median(SpikeWidth) max(SpikeWidth)])])
disp(['Duration Range: ' num2str([min(SpikeDuration) median(SpikeDuration) max(SpikeDuration)])])
clearvars -except CellValues RecordingInfo Path2RecordingData MouseName SpikeWidths Spike_Duration filename_OF filename_bonsai VideoAvalable

%% Unit contamination levels

fprintf('Now calculating the normalised contamination level of each unit .............................')
if ispc
    cd('C:\Users\Lab Monster\Desktop\process_np2_opto_recordings\CCG functions NP2')
else
cd('/Users/raphael/Documents/MATLAB/Postdoc/Process_NP2_Opto_Recordings/CCG functions NP2')
end

NumNeurons = length(RecordingInfo.Neurons.SpikeTimes);
Values = ones(NumNeurons,1);
for Cell = 1:NumNeurons
    Spikes = unique(RecordingInfo.Neurons.SpikeTimes{Cell,1});
    RecordingInfo.Neurons.SpikeTimes(Cell,1) = {unique(RecordingInfo.Neurons.SpikeTimes{Cell,1})};
    for Shuff = 1:500
        for i = 1:numel(Spikes)
            NewSpikes(i) = Spikes(i) + round((rand-.5)*15000);
        end
        [ccgs,~]=CCGsFromMat({NewSpikes},1,60);
        close
        RandShuff(Shuff,:) = ccgs;
        clear NewSpikes ccgs
    end
    Shuffles = mean(RandShuff,1);
    clear RandShuff
    [ccgs,tccg]=CCGsFromMat(RecordingInfo.Neurons.SpikeTimes(Cell,1),1,60);
    close
    Values(Cell)= mean(ccgs(1:61))/mean(Shuffles(1:61));
    clear Shuffles
end

RecordingInfo.Neurons = [RecordingInfo.Neurons array2table(Values,'VariableNames', {'Contamination'}) CellValues SpikeWidths Spike_Duration];
fprintf('[DONE]\n')

disp(['Contamination range: ' num2str([min(Values) median(Values) max(Values)])])


save([Path2RecordingData MouseName],'RecordingInfo')
cd(Path2RecordingData)
clearvars -except RecordingInfo Path2RecordingData MouseName filename_OF  filename_bonsai VideoAvalable


%% Making SpikeMatrices

fprintf('Now making spike Matrices ...................................................................')
Time = [-.5 1];
TimeScale = Time(1) : .001 : Time(2);
TimeScale = round(TimeScale*1000);

Sounds = RecordingInfo.Stimulation.Sound_Time;
NumNeurons = length(RecordingInfo.Neurons.SpikeTimes);
NumTrials = numel(Sounds);


SpikeMatrix = zeros(NumNeurons, NumTrials, numel(TimeScale));

for Cell = 1 : NumNeurons
    Spikes = unique(RecordingInfo.Neurons.SpikeTimes{Cell,1});
    for Trial = 1: NumTrials
        LocalSpikes = round((Spikes - Sounds(Trial))/30000*1000);
        LocalSpikes = LocalSpikes(LocalSpikes >= TimeScale(1));
        LocalSpikes = LocalSpikes(LocalSpikes <= TimeScale(end));
        SpikeMatrix(Cell,Trial,ismember(TimeScale, LocalSpikes)) = 1;
    end
end

save([Path2RecordingData MouseName '_SpikeMatrix'],'SpikeMatrix','TimeScale','-v7.3')
clear SpikeMatrix

for Cell=1:NumNeurons
    
    for Trial = 1:NumTrials
        CellRast(Trial) = {unique(RecordingInfo.Neurons.SpikeTimes{Cell,1})./30000 - (RecordingInfo.Stimulation.Sound_Time(Trial)./30000)};
    end
    
    [SmoothMat,TimeScale]=ConvolveGaussMat(CellRast,.025,1/1000,[-.5 1],0);
    SpikeMatrix(Cell,:,:) = SmoothMat';
    TimeScale = round(TimeScale*1000);

    clear SmoothMat Trial  CellRast optw
end

save([Path2RecordingData MouseName '_SpikeMatrix_Convolved25ms'],'SpikeMatrix','TimeScale','-v7.3')

clear SpikeMatrix

for Cell=1:NumNeurons
    
    for Trial = 1:NumTrials
        CellRast(Trial) = {unique(RecordingInfo.Neurons.SpikeTimes{Cell,1})./30000 - (RecordingInfo.Stimulation.Sound_Time(Trial)./30000)};
    end
    
    [SmoothMat,TimeScale]=ConvolveGaussMat(CellRast,.01,1/1000,[-.5 1],0);
    SpikeMatrix(Cell,:,:) = SmoothMat';
    TimeScale = round(TimeScale*1000);
    
    clear SmoothMat Trial  CellRast optw
end
save([Path2RecordingData MouseName '_SpikeMatrix_Convolved10ms'],'SpikeMatrix','TimeScale','-v7.3')

clear SpikeMatrix

for Cell=1:NumNeurons
    
    for Trial = 1:NumTrials
        CellRast(Trial) = {unique(RecordingInfo.Neurons.SpikeTimes{Cell,1})./30000 - (RecordingInfo.Stimulation.Sound_Time(Trial)./30000)};
    end
    [SmoothMat,TimeScale]=ConvolveGaussMat(CellRast,.005,1/1000,[-.5 1],0);
    SpikeMatrix(Cell,:,:) = SmoothMat';
    TimeScale = round(TimeScale*1000);
    
    
    clear SmoothMat Trial  CellRast optw rast
end
save([Path2RecordingData MouseName '_SpikeMatrix_Convolved5ms'],'SpikeMatrix','TimeScale','-v7.3')

clearvars -except RecordingInfo filename_OF filename_bonsai Path2RecordingData MouseName VideoAvalable
scatter(RecordingInfo.Neurons.SpikeWidth,RecordingInfo.Neurons.Peak2Valley)
xlabel('Half time [ms]')
ylabel('Peak to valley [ms]')
box off
set(gca,'FontSize',18)
set(gcf,'Color','w')
savefig(gcf,[Path2RecordingData 'Interneurons'])
fprintf('[DONE]\n')
disp([])
disp([])
disp([])
disp([])
disp('All data extracted. Good luck with it :) ')