% Analyse troubleshooting recordings for LED silencing in ACx
% 23.08.2021 Raphael Steinfeld

clear
close all
clc

%% Identify recording

SessionPath = '/Users/raphael/Desktop/RCD036/';
Rec_Name = 'RCD036';
Probe = 'NP2';
Folder = '/Users/raphael/Desktop/RCD036/Figs/';



AvTraces = 0;           %Load all raw data traces?
Movement = 0;
SplitSound = 0;
FR =0;
Rasters = 0;
OF = 1;

if exist(Folder,'dir')==0
    mkdir(Folder);
end


%% Get Light presentation times and respective intensities

load([SessionPath Rec_Name '.mat']);
LightTimes = RecordingInfo.Stimulation.LED_Time;
Intensity = RecordingInfo.Stimulation.Strength;
SoundTimes = RecordingInfo.Stimulation.Sound_Time;
Differences = LightTimes(RecordingInfo.Stimulation.Stimulation==1)-SoundTimes(RecordingInfo.Stimulation.Stimulation==1);
LightOff = RecordingInfo.Stimulation.LED_Offtime;
Duration =  LightOff(RecordingInfo.Stimulation.Stimulation==1)-LightTimes(RecordingInfo.Stimulation.Stimulation==1);
Duration = median(Duration);


Intensity = Intensity(Intensity>0);
LightTimes = LightTimes(LightTimes>0);
LightOff = LightOff(LightOff>0);
SoundTimes = SoundTimes(RecordingInfo.Stimulation.Stimulation==0) + median(Differences);
SortLED = unique(Intensity);


%% For each shank, get the average overall trace when LED switched on as well as average per strength
if AvTraces == 1
    if strcmp(Probe, 'Cam77F')
        ChannelNo = 64;
        DistChannels = [10 11 11 11 11 10];
    else
        ChannelNo = 60;
        DistChannels = [10 10 10 10 10 10];
    end
    AverageTraces = zeros(ChannelNo,numel(SortLED)+2,Duration+30000);
    
    for Channel = 1:ChannelNo
        Data = load_open_ephys_data([SessionPath ChannelName num2str(Channel) '.continuous']);
        for Stim = 1: numel(Intensity)
            Trace = Data(LightTimes(Stim)-500*30+1 : LightTimes(Stim)+Duration+500*30);
            AverageTraces(Channel,4,:)                          = squeeze(AverageTraces(Channel,4,:)) + Trace;
            AverageTraces(Channel,SortLED==Intensity(Stim),:)   = squeeze(AverageTraces(Channel,SortLED==Intensity(Stim),:)) + Trace;
        end
        clear Trace
        
        for Stim = 1: numel(SoundTimes)
            Trace = Data(SoundTimes(Stim)-500*30+1 : SoundTimes(Stim)+(500)*30+Duration);
            AverageTraces(Channel,5,:)                          = squeeze(AverageTraces(Channel,5,:)) + Trace;
        end
        AverageTraces(Channel,4,:) = AverageTraces(Channel,4,:) / numel(Intensity);
        AverageTraces(Channel,5,:) = AverageTraces(Channel,5,:) / numel(SoundTimes);
        for Strength = 1:numel(SortLED)
            AverageTraces(Channel,Strength,:)   = AverageTraces(Channel,Strength,:) / sum(Intensity==SortLED(Strength));
        end
        clear Stim Strength Data
    end
    clear Channel
    
    
    ShankTraces = zeros(6,numel(SortLED)+2,Duration+30000);
    
    for Shank = 1:6
        if Shank == 1
            ShankTraces(Shank,:,:) = mean(AverageTraces((1:DistChannels(Shank)),:,:),1);
        else
            ShankTraces(Shank,:,:) = mean(AverageTraces((1:DistChannels(Shank))+sum(DistChannels(1:Shank-1)),:,:),1);
        end
    end
    clear AverageTraces
    
    Colors = inferno(3);
    Time = -.500:1/30000:(-.5+1/30000*length(ShankTraces(1,1,:)));
    Time = Time(2:end);
    
    figure('Color', 'w', 'Position', [1 38 1440 796])
    for Shank = 1:6
        subplot(2,3,Shank)
        hold on
        plot(Time,squeeze(ShankTraces(Shank,1,:))* .195,'Color', Colors(1,:), 'LineWidth',2)
        plot(Time,squeeze(ShankTraces(Shank,2,:))* .195,'Color', Colors(2,:), 'LineWidth',2)
        plot(Time,squeeze(ShankTraces(Shank,3,:))* .195,'Color', Colors(3,:), 'LineWidth',2)
        plot(Time,squeeze(ShankTraces(Shank,4,:))* .195,'k', 'LineWidth',4)
        plot(Time,squeeze(ShankTraces(Shank,5,:))* .195,'c', 'LineWidth',4)
        axis tight
        xlim([-.2 .6])
        %xlim([-.02 .25])
        ax = get(gca,'ylim');
        area([0 Duration/30000],[ax(1) ax(1)],'FaceColor', [.82, .87, .92], 'FaceAlpha', .9, 'LineStyle', 'none')
        area([0 Duration/30000],[ax(2) ax(2)],'FaceColor', [.82, .87, .92], 'FaceAlpha', .9, 'LineStyle', 'none')
        area([abs(median(Differences))/30000 abs(median(Differences))/30000+.2],[ax(1) ax(1)],'FaceColor', [.82, .87, .92]-.1, 'FaceAlpha', .9, 'LineStyle', 'none')
        area([abs(median(Differences))/30000 abs(median(Differences))/30000+.2],[ax(2) ax(2)],'FaceColor', [.82, .87, .92]-.1, 'FaceAlpha', .9, 'LineStyle', 'none')
        %plot([.25 .25],ax,':w', 'LineWidth',2)
        plot([.35 .35],ax,':w', 'LineWidth',2)
        plot(Time,squeeze(ShankTraces(Shank,1,:))* .195,'Color', Colors(1,:), 'LineWidth',2)
        plot(Time,squeeze(ShankTraces(Shank,2,:))* .195,'Color', Colors(2,:), 'LineWidth',2)
        plot(Time,squeeze(ShankTraces(Shank,3,:))* .195,'Color', Colors(3,:), 'LineWidth',2)
        plot(Time,squeeze(ShankTraces(Shank,4,:))* .195,'k', 'LineWidth',4)
        plot(Time,squeeze(ShankTraces(Shank,5,:))* .195,'c', 'LineWidth',4)
        
        title(['Shank ' num2str(Shank)])
        if Shank > 3
            xlabel('Time from Stimulation [s]')
        end
        if or(Shank==1, Shank==4)
            ylabel('Mean voltage trace [?V]')
        end
        set(gca,'FontSize',16)
    end
    
    figure('Color', 'w', 'Position', [1 38 1226 759])
    hold on
    plot(Time,squeeze(mean(ShankTraces(2:6,1,:),1))* .195,'Color', Colors(1,:), 'LineWidth',2)
    plot(Time,squeeze(mean(ShankTraces(2:6,2,:),1))* .195,'Color', Colors(2,:), 'LineWidth',2)
    plot(Time,squeeze(mean(ShankTraces(2:6,3,:),1))* .195,'Color', Colors(3,:), 'LineWidth',2)
    plot(Time,squeeze(mean(ShankTraces(2:6,4,:),1))* .195,'k', 'LineWidth',4)
    plot(Time,squeeze(mean(ShankTraces(2:6,5,:),1))* .195,'c', 'LineWidth',4)
    axis tight
    xlabel('Time from Stimulation [s]')
    ax = get(gca,'ylim');
    area([0 Duration/30000],[ax(1) ax(1)],'FaceColor', [.82, .87, .92], 'FaceAlpha', .9, 'LineStyle', 'none')
    area([0 Duration/30000],[ax(2) ax(2)],'FaceColor', [.82, .87, .92], 'FaceAlpha', .9, 'LineStyle', 'none')
    area([abs(median(Differences))/30000 abs(median(Differences))/30000+.2],[ax(1) ax(1)],'FaceColor', [.82, .87, .92]-.1, 'FaceAlpha', .9, 'LineStyle', 'none')
    area([abs(median(Differences))/30000 abs(median(Differences))/30000+.2],[ax(2) ax(2)],'FaceColor', [.82, .87, .92]-.1, 'FaceAlpha', .9, 'LineStyle', 'none')
    %plot([.25 .25],ax,':w', 'LineWidth',2)       plot([.35 .35],ax,':w', 'LineWidth',2)
    plot(Time,squeeze(mean(ShankTraces(2:6,1,:),1))* .195,'Color', Colors(1,:), 'LineWidth',2)
    plot(Time,squeeze(mean(ShankTraces(2:6,2,:),1))* .195,'Color', Colors(2,:), 'LineWidth',2)
    plot(Time,squeeze(mean(ShankTraces(2:6,3,:),1))* .195,'Color', Colors(3,:), 'LineWidth',2)
    plot(Time,squeeze(mean(ShankTraces(2:6,4,:),1))* .195,'k', 'LineWidth',4)
    plot(Time,squeeze(mean(ShankTraces(2:6,5,:),1))* .195,'c', 'LineWidth',4)
    ylabel('Mean voltage trace [?V]')
    set(gca,'FontSize',18)
    xlim([-.2 .6])
    % xlim([-.02 .25])
    legend({'2.5mW/mm', '5mW/mm',  '10mW/mm', 'Mean', 'No LED'}, 'Location', 'best', 'FontSize', 18)
    legend boxoff
end

% % % if SplitSound == 1
% % %
% % %     load([SessionPath Rec_Name '.mat']);
% % %     LightTimes = RecordingInfo.Stimulation.LED_Time;
% % %     Intensity = RecordingInfo.Stimulation.Strength;
% % %     SoundTimes = RecordingInfo.Stimulation.Sound_Time;
% % %     Differences = LightTimes(RecordingInfo.Stimulation.Stimulation==1)-SoundTimes(RecordingInfo.Stimulation.Stimulation==1);
% % %
% % %     ABL = RecordingInfo.Stimulation.ABL;
% % %     ILD = RecordingInfo.Stimulation.ILD;
% % %     SoundTimes = SoundTimes(RecordingInfo.Stimulation.Stimulation==0) + median(Differences);
% % %     SortLED = unique(Intensity);
% % %     SortABL = unique(ABL);
% % %     SortILD = unique(ILD);
% % %
% % %
% % %     AverageTraces = zeros(60,,1.250*30000);
% % %
% % %     for Channel = 1:60
% % %         Data = load_open_ephys_data([SessionPath ChannelName num2str(Channel) '.continuous']);
% % %         for Stim = 1: numel(Intensity)

%% Get the average movement to LED
if Movement == 1
    
    
    
    LightTimes = RecordingInfo.Stimulation.LED_Time;
    LightOff = RecordingInfo.Stimulation.LED_Offtime;
    Intensity = RecordingInfo.Stimulation.Strength;
    SoundTimes = RecordingInfo.Stimulation.Sound_Time;
    
    
    Differences = LightTimes(RecordingInfo.Stimulation.Stimulation==1)-SoundTimes(RecordingInfo.Stimulation.Stimulation==1);
    Duration =  LightOff(RecordingInfo.Stimulation.Stimulation==1)-LightTimes(RecordingInfo.Stimulation.Stimulation==1);
    Duration = median(Duration);
    
    A = diff(RecordingInfo.Stimulation.Sound_Time);
    SessionEnd = find(A == max(A));
    LightTimes = LightTimes(SessionEnd+1:end);
    LightOff =  LightOff(SessionEnd+1:end);
    Intensity = Intensity(SessionEnd+1:end);
    SoundTimes =SoundTimes(SessionEnd+1:end);
    
    Intensity = Intensity(Intensity>0);
    LightTimes = LightTimes(LightTimes>0);
    LightOff = LightOff(LightOff>0);
    SoundTimes = SoundTimes(RecordingInfo.Stimulation.Stimulation(SessionEnd+1:end)==0) + median(Differences);
    SortLED = unique(Intensity);
    
    
    
    
    Data = abs(diff(RecordingInfo.Wheel));
    Data(Data>4)=1.525879999997315e-04;
    Data(Data<-4) =-1.525879999997315e-04;
    Data = smooth(Data,300);
    
    AverageTraces = zeros(numel(SortLED)+2,Duration + 30000);
    
    for Stim = 1: numel(Intensity)
        Trace = Data(LightTimes(Stim)-500*30+1 : LightTimes(Stim)+500*30+Duration)';
        AverageTraces(end-1,:)                          = squeeze(AverageTraces(end-1,:)) + Trace;
        AverageTraces(SortLED==Intensity(Stim),:)   = squeeze(AverageTraces(SortLED==Intensity(Stim),:)) + Trace;
    end
    clear Trace
   
    
    for Stim = 1: numel(SoundTimes)
        Trace = Data(SoundTimes(Stim)-500*30+1 : SoundTimes(Stim)+500*30+Duration)';
        AverageTraces(end,:)                          = squeeze(AverageTraces(end,:)) + Trace;
    end
    AverageTraces(end-1,:) = AverageTraces(end-1,:) / numel(Intensity);
    AverageTraces(end,:) = AverageTraces(end,:) / numel(SoundTimes);
    for Strength = 1:numel(SortLED)
        AverageTraces(Strength,:)   = AverageTraces(Strength,:) / sum(Intensity==SortLED(Strength));
    end
    clear Stim Strength Data
    
    SortedLED = [50 100 200];
    AverageTraces = AverageTraces(4:end,:);
    
    Colors = inferno(numel(SortLED));
    Time = -.500:1/30000:(-.5+1/30000*length(AverageTraces(1,:)));
    Time = Time(2:end);
    
    fh = figure('Color', 'w', 'Position', [1 38 1226 759]);
    hold on
    for i = 1:numel(SortLED)
        plot(Time,AverageTraces(i,:),'Color', Colors(i,:), 'LineWidth',2)
    end
    plot(Time,AverageTraces(end-1,:),'k', 'LineWidth',4)
    plot(Time,AverageTraces(end,:),'c', 'LineWidth',4)
    axis tight
    xlabel('Time from Stimulation [s]')
    
    
    Cols2 = linspecer(25);
    C = linspecer(2);
    TimeWindows = [0 Duration/30000; abs(median(Differences))/30000 abs(median(Differences))/30000+.2];
    Col2Use = [C(1,:);Cols2(15,:)];
    Alpha = [.5 .9];
    ax = AddShades2Plot(TimeWindows,Col2Use,Alpha);
    
    
    %      plot([.25 .25],ax,':w', 'LineWidth',2)
    plot([.35 .35],ax,':w', 'LineWidth',2)
    for i = 1:numel(SortLED)
        plot(Time,AverageTraces(i,:),'Color', Colors(i,:), 'LineWidth',2)
    end
    plot(Time,AverageTraces(end-1,:),'k', 'LineWidth',4)
    plot(Time,AverageTraces(end,:),'c', 'LineWidth',4)
    ylabel('Absolute wheel displacement')
    set(gca,'FontSize',18)
    xlim([-.2 .6])
    %     xlim([-.02 .25])
    %     xlim([-.02 .35])
    ylim(ax)
    
    PrintFig_2_PDF(fh, [Folder 'Movement'])
   
    
    
end

%% Get the mean firing rates the same way

if FR ==1
    clearvars -except SessionPath Rec_Name ChannelName RecordingInfo Rasters Folder OF Rasters
    load([SessionPath Rec_Name '_SpikeMatrix_Convolved5ms.mat']);
    mkdir(Folder,'FR Plots')
    
    A = diff(RecordingInfo.Stimulation.Sound_Time);
    SessionEnd =find(A == max(A));
    % Get Light presentation times and respective intensities
    LightTimes = RecordingInfo.Stimulation.LED_Time;
    Intensity = RecordingInfo.Stimulation.Strength;
    ABL = RecordingInfo.Stimulation.ABL;
    SoundTimes = RecordingInfo.Stimulation.Sound_Time;
    Differences = LightTimes(RecordingInfo.Stimulation.Stimulation==1)-SoundTimes(RecordingInfo.Stimulation.Stimulation==1);
    Differences = median(Differences)/30000;
    LightOff = RecordingInfo.Stimulation.LED_Offtime;
    Duration =  LightOff(RecordingInfo.Stimulation.Stimulation==1)-LightTimes(RecordingInfo.Stimulation.Stimulation==1);
    Duration = median(Duration);
    
    Stimulated = RecordingInfo.Stimulation.Stimulation(SessionEnd+1:end);
    SortLED = unique(Intensity);
    SortLED = [0 2 25 50 100 200];
    
    Location = RecordingInfo.Neurons.ShankNumber;
    SpikeWidth = RecordingInfo.Neurons.SpikeWidth;
    Contamination = RecordingInfo.Neurons.Contamination;
    WaveForm = RecordingInfo.Neurons.MeanAutoCorr;
    Threshold = .3;
    Stability = .85;
    Width = 0;%
    
    
    
    Colors = inferno(numel(SortLED));
    Time = -.500:.001:1;
    Time = Time(1:length(SpikeMatrix(1,1,:)));
    
    fh2=figure('Color', 'w', 'Position', [1 38 1440 796]);
    for Shank = 1:6
        if sum(Location==Shank)>0
            subplot(2,3,Shank)
            hold on
            for Condition = 1:numel(SortLED)
                plot(Time, mean(squeeze(mean(SpikeMatrix(Location==Shank & WaveForm > Stability & Contamination<= Threshold &SpikeWidth > Width ,Intensity==SortLED(Condition),:),2)),1), 'Color', Colors(Condition,:), 'LineWidth',2)
            end
            axis tight
            xlim([-.2 .95])
            Cols2 = linspecer(25);
            C = linspecer(2);
            TimeWindows = [Differences Differences+Duration/30000; 0 .2];
            Col2Use = [C(1,:);Cols2(15,:)];
            Alpha = [.5 .9];
            ax = AddShades2Plot(TimeWindows,Col2Use,Alpha);
            plot([Differences+.35 Differences+.35],ax,':w','LineWidth',2)
            %             plot([Differences+.25 Differences+.25],ax,':w','LineWidth',2)
            
            for Condition = 1:numel(SortLED)
                plot(Time, mean(squeeze(mean(SpikeMatrix(Location==Shank & WaveForm > Stability & Contamination<= Threshold &SpikeWidth > Width ,Intensity==SortLED(Condition),:),2)),1), 'Color', Colors(Condition,:), 'LineWidth',2)
            end
            
            title(['Shank ' num2str(Shank)])
            ylabel('Mean FR [Hz]')
            xlabel('Time [s]')
            set(gca,'FontSize',16)
            if Shank == 4
                legend({'Light off','.5mW','1.3mW', '2.5mW/mm', '5mW/mm',  '10mW/mm'},'Location', 'best', 'FontSize',18)
                legend boxoff
                legend({'Light off','.5mW','1.3mW', '5mW/mm',  '10mW/mm'},'Location', 'best', 'FontSize',18)
                legend boxoff
            end
        end
    end

    PrintFig_2_PDF(fh2, [Folder '/FR Plots/FR by Shank'])
    close
    
    
    fh3=figure('Color', 'w', 'Position', [1 38 1226 759]);
    hold on
    hold on
    for Condition = 1:numel(SortLED)
        plot(Time, mean(squeeze(mean(SpikeMatrix(Contamination<= Threshold & WaveForm > Stability & SpikeWidth > Width,Intensity==SortLED(Condition),:),2)),1), 'Color', Colors(Condition,:), 'LineWidth',2)
    end
    axis tight
    xlim([-.2 .5])
    ylim([0 24])
    Cols2 = linspecer(25);
    C = linspecer(2);
    TimeWindows = [Differences Differences+Duration/30000; 0 .2];
    Col2Use = [C(1,:);Cols2(15,:)];
    Alpha = [.5 .9];
    ax = AddShades2Plot(TimeWindows,Col2Use,Alpha);
    plot([Differences+.35 Differences+.35],ax,':w','LineWidth',2)
    % plot([Differences+.25 Differences+.25],ax,':w','LineWidth',2)
    
    for Condition = 1:numel(SortLED)
        plot(Time, mean(squeeze(mean(SpikeMatrix(Contamination<= Threshold & WaveForm > Stability & SpikeWidth > Width,Intensity==SortLED(Condition),:),2)),1), 'Color', Colors(Condition,:), 'LineWidth',4)
    end
    xlabel('Time from sound presentation [s]')
    ylabel('Mean FR [Hz]')
    set(gca,'FontSize',18)
    legend({'Light off', '2.5mW/mm', '5mW/mm',  '10mW/mm'},'Location', 'best', 'FontSize',18)
    legend boxoff
    legend({'Light off','.5mW','1.3mW',  '5mW/mm',  '10mW/mm'},'Location', 'best', 'FontSize',18)
      legend boxoff
    PrintFig_2_PDF(fh3, [Folder 'FR Plots/All Units'])
    close
    
    
    % Sort by spike width
    Width = prctile(RecordingInfo.Neurons.SpikeWidth,75);
    fh4=figure('Color', 'w', 'Position', [1 38 1226 759]);
    hold on
    hold on
    for Condition = 1:numel(SortLED)
        plot(Time, mean(squeeze(mean(SpikeMatrix(Contamination<= Threshold & WaveForm > Stability & SpikeWidth > Width,Intensity==SortLED(Condition),:),2)),1), 'Color', Colors(Condition,:), 'LineWidth',2)
    end
    axis tight
    xlim([-.2 .5])
    Cols2 = linspecer(25);
    C = linspecer(2);
    TimeWindows = [Differences Differences+Duration/30000; 0 .2];
    Col2Use = [C(1,:);Cols2(15,:)];
    Alpha = [.5 .9];
    ax = AddShades2Plot(TimeWindows,Col2Use,Alpha);
    plot([Differences+.35 Differences+.35],ax,':w','LineWidth',2)
    % plot([Differences+.25 Differences+.25],ax,':w','LineWidth',2)
    
    for Condition = 1:numel(SortLED)
        plot(Time, mean(squeeze(mean(SpikeMatrix(Contamination<= Threshold & WaveForm > Stability & SpikeWidth > Width,Intensity==SortLED(Condition),:),2)),1), 'Color', Colors(Condition,:), 'LineWidth',4)
    end
    xlabel('Time from sound presentation [s]')
    ylabel('Mean FR [Hz]')
    set(gca,'FontSize',18)
    legend({'Light off', '2.5mW/mm', '5mW/mm',  '10mW/mm'},'Location', 'best', 'FontSize',18)
    legend boxoff
    legend({'Light off','.5mW','1.3mW',  '5mW/mm',  '10mW/mm'},'Location', 'best', 'FontSize',18)
      legend boxoff
    title('Quartile with largest spike width')
    
    
    PrintFig_2_PDF(fh4, [Folder 'FR Plots/Large Width'])
    close
    
    
    Width = prctile(RecordingInfo.Neurons.SpikeWidth,25);
    fh5=figure('Color', 'w', 'Position', [1 38 1226 759]);
    hold on
    hold on
    for Condition = 1:numel(SortLED)
        plot(Time, mean(squeeze(mean(SpikeMatrix(Contamination<= Threshold & WaveForm > Stability & SpikeWidth < Width,Intensity==SortLED(Condition),:),2)),1), 'Color', Colors(Condition,:), 'LineWidth',2)
    end
    axis tight
    xlim([-.2 .5])
    
    Cols2 = linspecer(25);
    C = linspecer(2);
    TimeWindows = [Differences Differences+Duration/30000; 0 .2];
    Col2Use = [C(1,:);Cols2(15,:)];
    Alpha = [.5 .9];
    ax = AddShades2Plot(TimeWindows,Col2Use,Alpha);
    plot([Differences+.35 Differences+.35],ax,':w','LineWidth',2)
    % plot([Differences+.25 Differences+.25],ax,':w','LineWidth',2)
    
    for Condition = 1:numel(SortLED)
        plot(Time, mean(squeeze(mean(SpikeMatrix(Contamination<= Threshold & WaveForm > Stability & SpikeWidth < Width,Intensity==SortLED(Condition),:),2)),1), 'Color', Colors(Condition,:), 'LineWidth',4)
    end
    xlabel('Time from sound presentation [s]')
    ylabel('Mean FR [Hz]')
    set(gca,'FontSize',18)
    legend({'Light off', '.5mW/mm', '5mW/mm',  '10mW/mm'},'Location', 'best', 'FontSize',18)
    legend boxoff
     legend({'Light off','.5mW','1.3mW', '5mW/mm',  '10mW/mm'},'Location', 'best', 'FontSize',18)
      legend boxoff
    title('Quartile with shortest spike width')
    
    PrintFig_2_PDF(fh5, [Folder 'FR Plots/Small Width'])
    close
    
    
end

%% Raster plots

if Rasters ==1
    clearvars -except SessionPath Rec_Name ChannelName RecordingInfo Folder OF
    load([SessionPath Rec_Name '_SpikeMatrix.mat']);
    mkdir(Folder,'Raster Plots')
    
    % Get Light presentation times and respective intensities
    LightTimes = RecordingInfo.Stimulation.LED_Time;
    Intensity = RecordingInfo.Stimulation.Strength;
    SoundTimes = RecordingInfo.Stimulation.Sound_Time;
    Differences = LightTimes(RecordingInfo.Stimulation.Stimulation==1)-SoundTimes(RecordingInfo.Stimulation.Stimulation==1);
    Differences = median(Differences)/30000;
    LightOff = RecordingInfo.Stimulation.LED_Offtime;
    Duration =  LightOff(RecordingInfo.Stimulation.Stimulation==1)-LightTimes(RecordingInfo.Stimulation.Stimulation==1);
    Duration = median(Duration);
    
    
    Stimulated = RecordingInfo.Stimulation.Stimulation;
    SortLED = unique(Intensity);
    
    Location = RecordingInfo.Neurons.ShankNumber;
    Contamination = RecordingInfo.Neurons.Contamination;
    Threshold = 1;
    
    
    
    StimTrials = Intensity==max(Intensity);
    SoundTrials = find(Stimulated==0);
    
    if numel(SoundTrials)> 2* sum(StimTrials)
        SoundTrials = SoundTrials(randperm(numel(SoundTrials)));
        SoundTrials = SoundTrials(1:2*sum(StimTrials));
    end
    
    
    C2Use = linspecer(2);
    Time = [-.5 1];
    TimeScale = Time(1) : .001 : Time(2);
    TimeScale = round(TimeScale*1000);
    
    ValidTime = find(TimeScale==-300):find(TimeScale == 500);
    TimeScale = TimeScale(ValidTime);
    SpikeMatrix = SpikeMatrix(Contamination<= Threshold,:,ValidTime);
    
    [Cells, ~, ~] = size(SpikeMatrix);
    %     PlottedCells = [17 18 6 7 12 22 13 21 16];
    PlottedCells = 1:Cells;%[27 28 24 4 16 19 22 7 11 23];
    for Cell = PlottedCells%1:Cells
        Spikes =squeeze(SpikeMatrix(Cell,:,:));
        PlotSpikes = [Spikes(StimTrials,:);Spikes(SoundTrials,:)];
        [Trials,~] = size(PlotSpikes);
        
        %         figure('Color','w','Position',[ 561   576   347   156])
        fhcell = figure('Color','w','Position',[561   411   590   321]);
        hold on
        Cols2 = linspecer(25);
        C = linspecer(2);
        area([Differences Differences+Duration/30000],[sum(StimTrials)+.5 sum(StimTrials)+.5],'FaceColor', Cols2(15,:), 'FaceAlpha', .9, 'LineStyle', 'none')
        area([0 .2],[sum(Trials)+.5 sum(Trials)+.5],'FaceColor',C(1,:), 'FaceAlpha', .5, 'LineStyle', 'none')
        
        plot([Differences+.35 Differences+.35],[0 sum(Trials)+.5],':w','LineWidth',2)
        %             plot([Differences+.25 Differences+.25],[0 sum(Trials)+.5],':w','LineWidth',2)
        
        
        for Trial = 1:Trials
            S = TimeScale(PlotSpikes(Trial,:)==1)/1000;
            for Sp = 1:numel(S)
                plot([S(Sp) S(Sp)],[Trial-2.8 Trial+2.8],'k','LineWidth',1.8)
            end
        end
        axis tight
        xlim([TimeScale(1)/1000 TimeScale(end)/1000])
        set(gca,'xtick',[-.6:.2:.4],'ytick',[],'FontSize',16)
        xlabel('Time [s]')
        
        PrintFig_2_PDF(fhcell, [Folder 'Raster Plots/Unit_' num2str(Cell)])
        close
        
    end
end

%% Optic flow
if OF ==1
    clearvars -except SessionPath Rec_Name ChannelName RecordingInfo Rasters Folder
    
    A = diff(RecordingInfo.Stimulation.Sound_Time);
    SessionEnd =find(A == max(A));
    LightTimes = RecordingInfo.Stimulation.LED_Time;
    Intensity = RecordingInfo.Stimulation.Strength;
    ABL = RecordingInfo.Stimulation.ABL;
    SoundTimes = RecordingInfo.Stimulation.Sound_Time;
    Differences = LightTimes(RecordingInfo.Stimulation.Stimulation==1)-SoundTimes(RecordingInfo.Stimulation.Stimulation==1);
    Differences = median(Differences)/30000;
    LightOff = RecordingInfo.Stimulation.LED_Offtime;
    Duration =  LightOff(RecordingInfo.Stimulation.Stimulation==1)-LightTimes(RecordingInfo.Stimulation.Stimulation==1);
    Duration = median(Duration);
    
    Loudness = unique(ABL);
    Stim_Strength = unique(Intensity);
   
    
    Time = -.5:1/120:1;
    Time = Time(1:end-1);
    
    
    %TimeNoStim = SoundTimes(Intensity == 0) + Differences - 30000*.5;
    Cols = inferno(numel(Stim_Strength));
    
    fh6=figure('Color', 'w', 'Position', [1 38 1440 796]);
    hold on
    for Stim = 1: numel(Stim_Strength)
        Time_Stim = SoundTimes(Intensity==Stim_Strength(Stim)) + Differences - 30000*.5;
        Stim_Traces = zeros(numel(Time_Stim),180);
        OF_Time = RecordingInfo.OF.data.TimeScale;
        for trial = 1:numel(Time_Stim)
            StartTrial = find((OF_Time-Time_Stim(trial)).^2 == min((OF_Time-Time_Stim(trial)).^2));
            Stim_Traces(trial,:) = RecordingInfo.OF.data.of_roi_save(StartTrial:StartTrial+179);
            Stim_Traces(trial,:) = Stim_Traces(trial,:) - mean(Stim_Traces(trial,1:40));
            clear Startrial
        end
        
        plot(Time, mean(Stim_Traces), 'Color', Cols(Stim,:), 'LineWidth',4)
        clear Time_Stim Stim_Traces OF_Time
    end
    axis tight
    
    axis tight
    
    xlabel('Time [s]')
    ylabel('Optic flow')
    set(gca,'FontSize',18)
    
    Cols2 = linspecer(25);
    C = linspecer(2);
    TimeWindows = [Differences Differences+Duration/30000; 0 .2];
    Col2Use = [C(1,:);Cols2(15,:)];
    Alpha = [.5 .9];
    ax = AddShades2Plot(TimeWindows,Col2Use,Alpha);
    plot([Differences+.35 Differences+.35],ax,':w','LineWidth',2)
    
    for Stim = 1: numel(Stim_Strength)
        Time_Stim = SoundTimes(Intensity==Stim_Strength(Stim)) + Differences - 30000*.5;
        Stim_Traces = zeros(numel(Time_Stim),180);
        OF_Time = RecordingInfo.OF.data.TimeScale;
        for trial = 1:numel(Time_Stim)
            StartTrial = find((OF_Time-Time_Stim(trial)).^2 == min((OF_Time-Time_Stim(trial)).^2));
            Stim_Traces(trial,:) = RecordingInfo.OF.data.of_roi_save(StartTrial:StartTrial+179);
            Stim_Traces(trial,:) = Stim_Traces(trial,:) - mean(Stim_Traces(trial,1:40));
            clear Startrial
        end
        
        plot(Time, mean(Stim_Traces), 'Color', Cols(Stim,:), 'LineWidth',4)
        clear Time_Stim Stim_Traces OF_Time
    end
    legend({'No LED','2.5mW/mm^2','5mW/mm^2','10mW/mm^2', 'LED ON', 'Sound'}, 'Location', 'best', 'box', 'off', 'FontSize',16)
    legend({'Light off','.5mW','1.3mW', '5mW/mm',  '10mW/mm'},'Location', 'best', 'FontSize',18)
      legend boxoff
    PrintFig_2_PDF(fh6, [Folder 'OpticFlow'])
    
    
end







