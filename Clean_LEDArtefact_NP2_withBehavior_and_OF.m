%   Pre-process opto NP recordings to remove LED artifacts and create
%   RecordingInfo file containing all sound and stimulation information
%   03.10.2022 Raphael Steinfeld

close all
clear
clc

addpath 'HelperFiles'

% -------------------------------------------------------------------------
% Variables and paths
% -------------------------------------------------------------------------


% To determine timepoints when LED was turned on
data_folder = 'H:\Recordings Anh';
mouse_number = input('Good morning. Please enter the mouse number:   ');    % ask for the mouse number
mouse_name = ['opto_OM', num2str(mouse_number)];

recording_date = input('enter recording date to process (ddmmyy): ','s')
recording_folder_name = [mouse_name, '_', recording_date, '_g0']
RawRecordingPath = fullfile(data_folder, recording_folder_name, [recording_folder_name, '_imec0'], [recording_folder_name, '_t0.imec0.ap.bin'])
Path2StimulationData = fullfile(data_folder, recording_folder_name, [mouse_name '.mat'])
FileName_Synchannels = fullfile(data_folder, recording_folder_name, [recording_folder_name, '_t0.nidq.bin'])
Path2StoreData = fullfile(data_folder, recording_folder_name)
save_name = [mouse_name, '_recording_info_', recording_date ];

%led_cleaning = input('does this recording needs LED cleaning? ')
led_cleaning = 0
%align_synch = input('align sync pulse or not ')
align_sync = 1
%OF_calc = input('calculate OF? ')
if align_synch == 1
    % params to run
    RecordingSampleRate     = 30000.056485;
    ChannelNo               = 385;
    SynchSamplerate         = 18382.394979;
    SoundSynchChannel       = 4;
    SoundSynch1             = 7;
    SoundSynch2             = 8;
    LEDSynchChannel         = 3;
    WheelPlugged = 0;
    Wheel                   = 5;
    SessionSync             = 2;

     % Full duration [ms] of cleaning around the artifact
    CleaningWindow          = 2.5;                                                                                   


    % -------------------------------------------------------------------------
    % Getting stimulation data
    % -------------------------------------------------------------------------
    fprintf('Getting the stimulation data.................................................................')

    load(Path2StimulationData)
    % transform datetime from matlab to actual datetime
    mouse_dates    = datetime(MouseMatrix(:,4),'ConvertFrom','datenum');
    % convert that to match recording date,
    session_date     = cellstr(datestr(mouse_dates, 'ddmmyy'));
    recording_session_index_tmp = cellfun(@(x)isequal(x,recording_date),session_date);
    [recording_session_index, nada ] = find(recording_session_index_tmp);
    % extract behavior data that corresponds to recording date
    StimulationData = array2table(MouseMatrix(recording_session_index, [14 4 11 19, 10]), 'VariableNames', {'session_no', 'session_datetime','ABL', 'Stimulation', 'sound_ts'});
    RecordingInfo.Stimulation = StimulationData;
    clear StimulationData

    % -------------------------------------------------------------------------
    % TTL PULSES SOUND
    % -------------------------------------------------------------------------

    Stim2Find = length(RecordingInfo.Stimulation.ABL);
    ttl_sig = Read_SingleChannel_BinFile(FileName_Synchannels,8,SoundSynchChannel);

    det_points = find(ttl_sig>3000);
    if median(ttl_sig(1:1000))>3000
        tstamps_stim_good = det_points(find(diff(det_points)>100)+1);
    else
        tstamps_stim_good = [det_points(1) det_points(find(diff(det_points)>100)+1)];
    end
    clear ttl_sig

    if numel(tstamps_stim_good) ~= Stim2Find
        if numel(tstamps_stim_good) == Stim2Find-1
            disp('1 Stimulus Missing')
            if det_points(1)==1
                disp('Should be the first stimulus. trying to fix...')
                tstamps_stim_good = [tstamps_stim_good(1)-round((RecordingInfo.Stimulation.sound_ts(2)-RecordingInfo.Stimulation.sound_ts(1))*24*3600*30000), tstamps_stim_good];
            end
        else
            error('Stimuli missing. Problem')
        end
    end

    % Now load sound channels to find the actual onset of the sound
    % presentation
    Sound_sig  = Read_SingleChannel_BinFile(FileName_Synchannels,8,SoundSynch1);
    Sound_sig2 = Read_SingleChannel_BinFile(FileName_Synchannels,8,SoundSynch2);


    for i = 1: length(tstamps_stim_good)
        if exist('RecordingInfo.Stimulation.ILD')
            if RecordingInfo.Stimulation.ILD(i) >= 0
                sig = Sound_sig(tstamps_stim_good(i)-30:tstamps_stim_good(i)+round(.1*SynchSamplerate));
            else
                sig = Sound_sig2(tstamps_stim_good(i)-30:tstamps_stim_good(i)+round(.1*SynchSamplerate));
            end
        else
            sig = Sound_sig(tstamps_stim_good(i)-30:tstamps_stim_good(i)+round(.1*SynchSamplerate));
        end
        sig = sig-median(sig);
        sig = sig(31:end);
        detpoints = find(sig>72);
        if detpoints
            Sound_Time(i,1)=detpoints(1)+tstamps_stim_good(i);
            Sound_Time(i,2)=1;
        else
            Sound_Time(i,1) = tstamps_stim_good(i)+round(SynchSamplerate*.0114);
            Sound_Time(i,2)=0;
        end
    end
    RecordingInfo.Stimulation = [RecordingInfo.Stimulation array2table(Sound_Time,'VariableNames',{'Sound_Time', 'Detected'})];

    clear detpoints Sound_Time i sig Sound_sig Sound_sig2 tstamps_stim_good Stim2Find SoundSynch1 SoundSynch2 SoundSynchChannel


    % -------------------------------------------------------------------------
    % TTL PULSES LED
    % -------------------------------------------------------------------------

    Stim2Find = sum(RecordingInfo.Stimulation.Stimulation);
    if Stim2Find
        ttl_sig = Read_SingleChannel_BinFile(FileName_Synchannels,8,LEDSynchChannel);

        det_points = find(ttl_sig>3000);
        if median(ttl_sig(1:1000))>3000
            tstamps_stim_good = det_points(find(diff(det_points)>100)+1);
            tstamps_stim_off = det_points(find(diff(det_points)>100));
        else
            tstamps_stim_good = [det_points(1) det_points(find(diff(det_points)>100)+1)];
            tstamps_stim_off = [det_points(1) det_points(find(diff(det_points)>100))];
        end
        % offsets:
        det_points2 = find(ttl_sig<1000);
        tstamps_stim_off = det_points2(find(diff(det_points2)>100)+1);

        clear ttl_sig

        if numel(tstamps_stim_good) ~= Stim2Find || numel(tstamps_stim_off) ~= Stim2Find
            disp('Stimuli missing. Problem')
        end

        LED = zeros(numel(RecordingInfo.Stimulation.Stimulation),1);
        LED(RecordingInfo.Stimulation.Stimulation==1)=tstamps_stim_good;
        LED_Off = zeros(numel(RecordingInfo.Stimulation.Stimulation),1);
        LED_Off(RecordingInfo.Stimulation.Stimulation==1)=tstamps_stim_off;
        RecordingInfo.Stimulation = [RecordingInfo.Stimulation array2table(LED,'VariableNames',{'LED_Time'})];
        RecordingInfo.Stimulation = [RecordingInfo.Stimulation array2table(LED_Off,'VariableNames',{'LED_Offtime'})];
    else
        LED = zeros(numel(RecordingInfo.Stimulation.Stimulation),1);
        LED_Off = zeros(numel(RecordingInfo.Stimulation.Stimulation),1);
        RecordingInfo.Stimulation = [RecordingInfo.Stimulation array2table(LED,'VariableNames',{'LED_Time'})];
        RecordingInfo.Stimulation = [RecordingInfo.Stimulation array2table(LED_Off,'VariableNames',{'LED_Offtime'})];
    end

    clear tstamps_stim_good Stim2Find det_points ttl_sig LED LEDSynchChannel
    fprintf('[DONE]\n')


    % -------------------------------------------------------------------------
    % SYNCH PULSES NI and IMEC
    % -------------------------------------------------------------------------

    fprintf('Adding synch pulses         .................................................................')

    % Get the sync pulses of the nidac board
    ttl_sig = Read_SingleChannel_BinFile(FileName_Synchannels,8,SessionSync);

    det_points = find(ttl_sig>3000);
    if median(ttl_sig(1:1000))>3000
        tstamps_stim_good = det_points(find(diff(det_points)>100)+1);
    else
        tstamps_stim_good = [det_points(1) det_points(find(diff(det_points)>100)+1)];
    end

    RecordingInfo.SynchronisationPulses.NI = tstamps_stim_good;
    RecordingInfo.SynchronisationPulses.NI_Fs = SynchSamplerate;
    clear tstamps_stim_good Stim2Find det_points ttl_sig LED SessionSync

    % Get the sync pulses of the recording file
    ttl_sig = Read_SingleChannel_BinFile(RawRecordingPath,ChannelNo,ChannelNo);
    ttl_sig = ttl_sig-median(ttl_sig);

    det_points = find(ttl_sig>20);
    if median(ttl_sig(1:1000))>2
        tstamps_stim_good = det_points(find(diff(det_points)>100)+1);
    else
        tstamps_stim_good = [det_points(1) det_points(find(diff(det_points)>100)+1)];
    end

    RecordingInfo.SynchronisationPulses.IMEC = tstamps_stim_good;
    RecordingInfo.SynchronisationPulses.IMEC_Fs = RecordingSampleRate;
    clear tstamps_stim_good Stim2Find det_points ttl_sig LED SessionSync

    % Now check if the number of pulses matches

%    if numel(RecordingInfo.SynchronisationPulses.IMEC) ~= numel(RecordingInfo.SynchronisationPulses.NI)
%        error('Sync pulse number in recording and NI file do not match')
%    end
    [IMEC_pulses_cleaned, report, NI_pulses_cleaned] = clean_imec_pulses(RecordingInfo.SynchronisationPulses.IMEC,...
                                                                         RecordingInfo.SynchronisationPulses.NI,...
                                                                         RecordingInfo.SynchronisationPulses.IMEC_Fs,...
                                                                         RecordingInfo.SynchronisationPulses.NI_Fs)

    Events2Align = [RecordingInfo.Stimulation.Sound_Time,RecordingInfo.Stimulation.LED_Time,RecordingInfo.Stimulation.LED_Offtime];
    Events2Align(Events2Align==0)=NaN;
    AlignedEvents = round(AlignSynchPulses_OptoRecordings(IMEC_pulses_cleaned, RecordingInfo.SynchronisationPulses.IMEC_Fs,...
                                                            NI_pulses_cleaned, RecordingInfo.SynchronisationPulses.NI_Fs, Events2Align));

    RecordingInfo.Stimulation.Sound_Time    = AlignedEvents(:,1);
    RecordingInfo.Stimulation.LED_Time      = AlignedEvents(:,2);
    RecordingInfo.Stimulation.LED_Offtime   = AlignedEvents(:,3);
    RecordingInfo.Stimulation = [RecordingInfo.Stimulation array2table(Events2Align,'VariableNames',{'Raw_Sound_Time','Raw_LED_Time', 'Raw_LED_Offtime'})];
    clear Events2Align AlignedEvents

    save([Path2StoreData '/' save_name],'RecordingInfo')
    fprintf('[DONE]\n')



    %% 
    % -------------------------------------------------------------------------
    % GET MEDIAN PULSE DURATION
    % -------------------------------------------------------------------------
    %in case there is led artefacts
    if led_cleaning == 1
        Pulse = ceil(RecordingInfo.SynchronisationPulses.IMEC_Fs * abs(nanmedian(RecordingInfo.Stimulation.LED_Time-RecordingInfo.Stimulation.LED_Offtime))/RecordingInfo.SynchronisationPulses.IMEC_Fs);
        Chunk = Pulse+600;
        CleaningChunk = round(30*CleaningWindow);

        Times2Load  = RecordingInfo.Stimulation.LED_Time;
        Strength     = RecordingInfo.Stimulation.Stimulation;


        Strength = Strength(~isnan(Times2Load));
        Times2Load(isnan(Times2Load)) = [];

        Conditions = unique(Strength);



        % -------------------------------------------------------------------------
        % IDENTIFY INDIVIDUAL ARTIFACTS AND REPLACE THEM WITH A FLAT LINE
        % -------------------------------------------------------------------------

        fprintf('Identifying and cleaning the artefacts in one go  ...........................................')


        fp = fopen(RawRecordingPath, 'r+');

        % Iterate through all Light presentations, look for an artifact on teh
        % mediana cross chnnels ind if you find one --> remove

        for C = 1:numel(Conditions)
            Stims = Times2Load(Strength==Conditions(C))-31;
            for i = 1:numel(Stims)
                fseek(fp, Stims(i)*2*ChannelNo, 'bof');
                AllTraces =  fread(fp, [ChannelNo Chunk], 'int16');
                Traces = AllTraces(1:ChannelNo-1,:);
                D = median(Traces);                                 % calculte teh median across channels to detect the artefact
                OnsetArtifacts = find((diff(D)<-200));
                if numel(OnsetArtifacts)
                    for pulse = 1:numel(OnsetArtifacts)
                        % this is in case that recording was stop short
                        CleaningChunk = round(30*CleaningWindow);
                        % replace CleaningChunk to be within length of Traces
                        if OnsetArtifacts(pulse)+CleaningChunk > length(Traces)
                            CleaningChunk = length(Traces) - OnsetArtifacts(pulse)
                        end
                        Traces2clean = Traces(:,OnsetArtifacts(pulse):OnsetArtifacts(pulse)+CleaningChunk);
                        for Channel= 1:ChannelNo-1
                            Trace =  Traces2clean(Channel,:);
                            Range = 0*mean(abs(prctile(diff(Trace),[2.5 97.5])));
                            Trace = linspace(Trace(1),Trace(end),CleaningChunk+1);
                            Traces2clean (Channel,:) = Trace + [0 (rand(1,CleaningChunk-1)-.5) 0]*Range;
                            clear Trace Range
                        end
                        Traces(:,OnsetArtifacts(pulse):OnsetArtifacts(pulse)+CleaningChunk) = Traces2clean;
                    end
                    clear Traces2clean Channel pulse
                end
                OffSet = find((diff(D)>200));
                if numel(OffSet)
                    for pulse = 1:numel(OffSet)
                        % this is in case that recording was stop short
                        CleaningChunk = round(30*CleaningWindow);
                        % replace CleaningChunk to be within length of Traces
                        if pulse == length(OffSet) && OffSet(pulse)+CleaningChunk > length(Traces)
                            CleaningChunk = length(Traces) - OffSet(pulse)
                        end
                        Traces2clean = Traces(:,OffSet(pulse):OffSet(pulse)+CleaningChunk);
                        for Channel= 1:ChannelNo-1
                            Trace =  Traces2clean(Channel,:);
                            Range = 0*mean(abs(prctile(diff(Trace),[2.5 97.5])));
                            Trace = linspace(Trace(1),Trace(end),CleaningChunk+1);
                            Traces2clean (Channel,:) = Trace + [0 (rand(1,CleaningChunk-1)-.5) 0]*Range;
                            clear Trace Range
                        end
                        Traces(:,OffSet(pulse):OffSet(pulse)+CleaningChunk) = Traces2clean;
                        clear Traces2clean Channel
                    end
                    clear pulse
                end
                AllTraces(1:ChannelNo-1,:) = Traces;
                fseek(fp, Stims(i)*2*ChannelNo, 'bof');
                fwrite(fp,AllTraces,'int16');
                clear Traces AllTraces
            end
            clear i
        end
        clear C
        fclose(fp);
    end

    writetable(RecordingInfo.Stimulation, [Path2StoreData '/' save_name, '.csv'])
    fprintf('[DONE]\n')
    disp('Hope it worked....')

end
%%% Estimate OF from NP2 recording
%
%
%% --------------------------------------------------------------------------------------------------------------------------------------
%% Input parameters
%% --------------------------------------------------------------------------------------------------------------------------------------
%video_Location = recording_folder_name;             % Folder containing the vide
%nrois = 3;                                                          % Number of ROIs to be calculated
%
%% --------------------------------------------------------------------------------------------------------------------------------------
%% Prepare OF estimation
%% --------------------------------------------------------------------------------------------------------------------------------------
%
%addpath('C:\Users\Lab Monster\Desktop\KiloSort2_Pipeline_Raphael')	% Make sure the right fucntuions are available
%cd(Path2StoreData)                                                  % Move to the correct fodler
%load(save_name)
%
%if OF_calc == 1
%    get_ROIs(nrois);                                                    % Mark ROIs in the video
%
%    disp('Now starting optic flow calculation..')
%
%
%    % -----------------------------------------------------
%    % PLOTTING TO SHOW THE ROIs
%    % -----------------------------------------------------
%    colors(1,:) = [1 0 0];
%    colors(2,:) = [0 1 0];
%    colors(3,:) = [0 0 1];
%
%    % re-load the info from the file
%    file_toload = dir('results_of_video*');
%    load(file_toload.name)
%
%    frame_average = outputs.params.frame_average;   % this is the average frame
%    rois_x = outputs.params.xtocons_roi;            % x coordinates rois
%    rois_y = outputs.params.ytocons_roi;            % y coordinates rois
%    imagesc(frame_average); hold on;                % plot the average
%    % this is to plot the ROIs
%    for i = 1:length(rois_x)
%        rectangle('Position',[rois_y{i}(1) rois_x{i}(1) rois_y{i}(end)-rois_y{i}(1) rois_x{i}(end)-rois_x{i}(1)],'EdgeColor',colors(i,:),'LineStyle','--','LineWidth',2);
%    end
%    axis off
%    set(gca,'YDir','normal')
%    colormap(gray)
%
%
%    % -----------------------------------------------------
%    % ESTIMATE THE OF
%    % -----------------------------------------------------
%    % This function estimate the OF for each ROI (in the same order they were selected)
%    % and save the results in the same .mat file
%
%    disp('Processing OF')
%    file_toload = dir('results_of_video*'); % get all the info from the file
%    analysis_video_of_funct(outputs)
%end
%% -------------------------------------------------------------------------
%% ALIGN POINTGREY PULSES WITH IMEC
%% -------------------------------------------------------------------------
%
%% Name and location of RecordingInfo Table
%Path2RecordingData =  recording_folder_name;
%
%% Path to the bonsai scv file and the extracted Optic flow
%file_toload = dir('results_of_video*'); % get all the info from the file
%filename_OF             = file_toload.name;
%filename_bonsai_struct         = dir('arduino*.csv')
%filename_bonsai         = filename_bonsai_struct.name
%
%
%
%% -------------------------------------------------------------------------
%% OPTIC FLOW
%% -------------------------------------------------------------------------
%fprintf('Now adding optic flow information ...........................................................')
%
%% Initialize the bonsai variables.
%delimiter = ' ';
%formatSpec = '%f%f%f%f%s%f%f%[^\n\r]';
%
%% Open the text file.
%fileID = fopen(filename_bonsai,'r');
%dataArray = textscan(fileID, formatSpec, 'Delimiter', delimiter, 'MultipleDelimsAsOne', true, 'EmptyValue' ,NaN, 'ReturnOnError', false);
%fclose(fileID);     %% Close the text file.
%
%% Allocate imported array to column variable names
%Pulse_PG = dataArray{:, 2};
%Time_PG = dataArray{:, 1};
%
%% Find Pulses PG
%det_points = find(Pulse_PG>0);
%tstamps_stim_good = [det_points(1); det_points(find(diff(det_points)>10)+1)];
%RecordingInfo.SynchronisationPulses.PG = Time_PG(tstamps_stim_good)';
%
%
%%Check if the synch pulses match
%IMEC = RecordingInfo.SynchronisationPulses.IMEC;
%PG = RecordingInfo.SynchronisationPulses.PG;
%
%if numel(RecordingInfo.SynchronisationPulses.IMEC)~= numel(RecordingInfo.SynchronisationPulses.PG)
%
%    fprintf('\n ISSUE WITH NUMBER OF SYNCH PULSES         WILL TRY TO FIX.................................')
%    IMEC = RecordingInfo.SynchronisationPulses.IMEC/RecordingInfo.SynchronisationPulses.IMEC_Fs;
%    PG = RecordingInfo.SynchronisationPulses.PG/1000;
%    InitialPG = PG(1);
%    InitialIMEC = IMEC(1);
%    PG = PG - PG(1)+IMEC(1);
%    distance = numel(IMEC)-numel(PG);
%    while distance ~= 0
%        if distance>0
%            Diff = (IMEC(1:end-distance)-PG);
%            change_diff = abs(diff(Diff));
%            culprit = find(change_diff>.1,1);
%            if isempty(culprit)
%                IMEC(end-distance+1:end) =[];
%            else
%                IMEC(culprit) = [];
%            end
%            distance = numel(IMEC)-numel(PG);
%        else
%            Diff = (IMEC-PG(1:end-distance));
%            change_diff = abs(diff(Diff));
%            culprit = find(change_diff>.1,1);
%            PG(culprit) = [];
%            distance = numel(IMEC)-numel(PG);
%        end
%    end
%    Diff = (IMEC-PG);
%    figure('Color','w')
%    plot(Diff)
%    xlabel('Time [s]')
%    ylabel('Difference in synch pulses [s]')
%    set(gca,'FontSize',16)
%    savefig([Path2RecordingData, 'PG_PulseCorrection'])
%    PG = PG -InitialIMEC +InitialPG;
%    IMEC = round(IMEC*RecordingInfo.SynchronisationPulses.IMEC_Fs);
%    PG = round(PG*1000);
%end
%
%
%% Predict the recording sample of each camera frame and store that
%PG_Time = AlignSynchPulses_OptoRecordings(IMEC, RecordingInfo.SynchronisationPulses.IMEC_Fs,...
%    PG,1000, Time_PG);
%savefig(gcf,[Path2RecordingData, 'AlignmentCamera'])
%clearvars -except RecordingInfo PG_Time filename_OF save_name VideoAvalable
%
%% Load OF data
%load(filename_OF)
%RecordingInfo.OF.params = outputs.params;
%RecordingInfo.OF.data = outputs.data;
%RecordingInfo.OF.data.TimeScale = PG_Time;
%if numel(RecordingInfo.OF.data.of_roi_save(:,1)) == numel(PG_Time)+1
%    RecordingInfo.OF.data.of_roi_save = RecordingInfo.OF.data.of_roi_save(2:end,:);
%    RecordingInfo.OF.data.of_save = RecordingInfo.OF.data.of_save(2:end);
%end
%save(save_name,'RecordingInfo')
%
%clearvars -except RecordingInfo
%fprintf('[DONE]\n')
%
