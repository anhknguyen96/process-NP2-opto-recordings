%% Adds the optic flow extracted from session viedeos to the RecordingInfo structure
%  16/03.2023 Raphael Steinfeld

clear
close all
clc

% -------------------------------------------------------------------------
% PARAMETERS
% -------------------------------------------------------------------------

% % Name and location of RecordingInfo Table
MouseName               = 'opto_OM48_140525_g0opto_OM48_recording_info_140525';
Path2RecordingData      = 'H:\Recordings Anh\opto_OM48_140525_g0\';
%Path2RecordingData =   ['H:\Recordings Anh\335 DAY1\' MouseName filesep];

% Path to the bonsai scv file and the extracted Optic flow
filename_OF             = [Path2RecordingData '/results_of_video_140525_opto_OM48_session83_x.mat'];
filename_bonsai         = [Path2RecordingData  '/arduino_140525_opto_OM48_session83_x.csv'];


% % Name and location of RecordingInfo Table
% MouseName               = 'RCD100_DAY3';
% %Path2RecordingData      = '/Users/raphael/Desktop/RCD095_Vowels_With_LED2_DAY4_g0_imec0/';
% Path2RecordingData =   ['/Volumes/ILD_Raphael/' MouseName filesep];
% 
% % Path to the bonsai scv file and the extracted Optic flow
% filename_OF             = [Path2RecordingData '/results_of_video_LED_Silencing_Trials_RCD100_14-Dec-2023_0.mat'];
% filename_bonsai         = [Path2RecordingData  '/Bonsai/licks_LED_Silencing_Trials_RCD100_14-Dec-2023_0_0.csv'];


load([Path2RecordingData MouseName '.mat'])
addpath 'HelperFiles'
% -------------------------------------------------------------------------
% OPTIC FLOW
% -------------------------------------------------------------------------
fprintf('Now adding optic flow information ...........................................................')

% Initialize the bonsai variables.
delimiter = ' ';
formatSpec = '%f%f%f%f%s%f%f%[^\n\r]';

% Open the text file.
fileID = fopen(filename_bonsai,'r');
dataArray = textscan(fileID, formatSpec, 'Delimiter', delimiter, 'MultipleDelimsAsOne', true, 'EmptyValue' ,NaN, 'ReturnOnError', false, 'HeaderLines',2);
fclose(fileID);     %% Close the text file.

% Allocate imported array to column variable names
Pulse_PG = dataArray{:, 2};
Time_PG = dataArray{:, 1};

% Pulse_PG = dataArray{:, 1};
% Time_PG = dataArray{:, 7};

% Find Pulses PG
det_points = find(Pulse_PG>0);
tstamps_stim_good = [det_points(1); det_points(find(diff(det_points)>10)+1)];
RecordingInfo.SynchronisationPulses.PG = Time_PG(tstamps_stim_good)';


%Check if the synch pulses match
IMEC = RecordingInfo.SynchronisationPulses.IMEC;
PG = RecordingInfo.SynchronisationPulses.PG;

if numel(RecordingInfo.SynchronisationPulses.IMEC)~= numel(RecordingInfo.SynchronisationPulses.PG)

    fprintf('\n ISSUE WITH NUMBER OF SYNCH PULSES         WILL TRY TO FIX.................................')
    IMEC = RecordingInfo.SynchronisationPulses.IMEC/RecordingInfo.SynchronisationPulses.IMEC_Fs;
    PG = RecordingInfo.SynchronisationPulses.PG/1000;
    InitialPG = PG(1);
    InitialIMEC = IMEC(1);
    PG = PG - PG(1)+IMEC(1);
    distance = numel(IMEC)-numel(PG);
    while distance ~= 0
        if distance>0
            Diff = (IMEC(1:end-distance)-PG);
            change_diff = abs(diff(Diff));
            culprit = find(change_diff>.1,1);
            
            IMEC(culprit) = [];
            distance = numel(IMEC)-numel(PG);
        else
            Diff = (IMEC-PG(1:end-distance));
            change_diff = abs(diff(Diff));
            culprit = find(change_diff>.1,1);
            PG(culprit) = [];
            distance = numel(IMEC)-numel(PG);
        end
    end
    Diff = (IMEC-PG);
    figure('Color','w')
    plot(Diff)
    xlabel('Time [s]')
    ylabel('Difference in synch pulses [s]')
    set(gca,'FontSize',16)
    savefig([Path2RecordingData, 'PG_PulseCorrection'])
    PG = PG -InitialIMEC +InitialPG;
    IMEC = round(IMEC*RecordingInfo.SynchronisationPulses.IMEC_Fs);  
    PG = round(PG*1000);
end


% Predict the recording sample of each camera frame and store that
PG_Time = AlignSynchPulses_OptoRecordings(IMEC, RecordingInfo.SynchronisationPulses.IMEC_Fs,...
    PG,1000, Time_PG);
savefig(gcf,[Path2RecordingData, 'AlignmentCamera'])
clearvars -except RecordingInfo PG_Time filename_OF Path2RecordingData MouseName VideoAvalable

% Load OF data
load(filename_OF)
RecordingInfo.OF.params = outputs.params;
RecordingInfo.OF.data = outputs.data;
RecordingInfo.OF.data.TimeScale = PG_Time;
if numel(RecordingInfo.OF.data.of_roi_save(:,1)) == numel(PG_Time)+1
    RecordingInfo.OF.data.of_roi_save = RecordingInfo.OF.data.of_roi_save(2:end,:);
    RecordingInfo.OF.data.of_save = RecordingInfo.OF.data.of_save(2:end);
end
save([Path2RecordingData MouseName],'RecordingInfo')

clearvars -except RecordingInfo
fprintf('[DONE]\n')
