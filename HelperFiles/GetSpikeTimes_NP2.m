function [Spikes, Shank] = GetSpikeTimes_NP2(MUA)

% Reads the spikeTimes and labels of phy clustered and sorted recordings
% and puts them in a Cell, with each entry containing all spike times of a
% given unit. If MUA is set to 1, spike times for single units as well as
% multiuni activity are outputted
% 13.6.2017 Raphael Steinfeld, adapted from Davide Reato
%% Run it

if nargin ~= 1
    MUA =0;
end

% ------------------------------------------------------------------------
% FILENAMES
% ------------------------------------------------------------------------
filename_cluster = 'spike_clusters.npy';
filename_timestamps = 'spike_times.npy';
filename_sorting = 'cluster_group.tsv';
filename_clusterinfo =  'cluster_info.tsv';
filename_location = 'channel_positions.npy';


% ------------------------------------------------------------------------
% PARAMETERS
% ------------------------------------------------------------------------
good_label = 1;     % label for good clusters
mua_label = 2;      % label for mua clusters
noise_label = 3;    % label for noise clusters
% ------------------------------------------------------------------------

% ------------------------------------------------------------------------
% JUST TO IMPORT THE CSV FILE
% ------------------------------------------------------------------------
delimiter = '\t';
startRow = 2;
formatSpec = '%f%s%[^\n\r]';
fileID = fopen(filename_sorting,'r');
dataArray = textscan(fileID, formatSpec, 'Delimiter', delimiter, 'HeaderLines' ,startRow-1, 'ReturnOnError', false);
fclose(fileID);
cluster_id = dataArray{:, 1};
group = dataArray{:, 2};
clearvars filename delimiter startRow formatSpec fileID dataArray ans;
% ------------------------------------------------------------------------

% ------------------------------------------------------------------------
% LABEL CLUSTERS. 1: GOOD, 2: MUA, 3: NOISE
% ------------------------------------------------------------------------
indexes_spikes = zeros(length(cluster_id),1);
for i = 1:length(cluster_id)
    if strcmp(group{i},'good')==1
        indexes_spikes(i) = good_label;
    elseif strcmp(group{i},'mua')==1
        indexes_spikes(i) = mua_label;
    elseif strcmp(group{i},'noise')==1
        indexes_spikes(i) = noise_label;
    end
end
% ------------------------------------------------------------------------

% ------------------------------------------------------------------------
% NOW WE NEED THE INDEXES FOR ALL THE GOOD SPIKES
% ------------------------------------------------------------------------
spikes_clusters = readNPY(filename_cluster);
spikes_times = readNPY(filename_timestamps);
spike_location = readNPY(filename_location);

if MUA == 0
    good_clusters = cluster_id(indexes_spikes==good_label);
else
    good_clusters = cluster_id(indexes_spikes==mua_label|indexes_spikes==noise_label);
end

Spikes = {};
for i = 1:length(good_clusters)

    Spikes{i} = double(spikes_times(spikes_clusters==good_clusters(i)));
    
end


% ------------------------------------------------------------------------
% NOW GET THE MAIN CHANNEL OF EACH CLUSTER
% ------------------------------------------------------------------------
delimiter = '\t';
%% Read columns of data as strings:
% For more information, see the TEXTSCAN documentation.
formatSpec = '%s%*s%*s%*s%*s%s%[^\n\r]';

%% Open the text file.
fileID = fopen(filename_clusterinfo,'r');

%% Read columns of data according to format string.
% This call is based on the structure of the file used to generate this
% code. If an error occurs for a different file, try regenerating the code
% from the Import Tool.
dataArray = textscan(fileID, formatSpec, 'Delimiter', delimiter,  'ReturnOnError', false);

%% Close the text file.
fclose(fileID);

%% Convert the contents of columns containing numeric strings to numbers.
% Replace non-numeric strings with NaN.
raw = repmat({''},length(dataArray{1}),length(dataArray)-1);
for col=1:length(dataArray)-1
    raw(1:length(dataArray{col}),col) = dataArray{col};
end
numericData = NaN(size(dataArray{1},1),size(dataArray,2));

for col=[1,2]
    % Converts strings in the input cell array to numbers. Replaced non-numeric
    % strings with NaN.
    rawData = dataArray{col};
    for row=1:size(rawData, 1);
        % Create a regular expression to detect and remove non-numeric prefixes and
        % suffixes.
        regexstr = '(?<prefix>.*?)(?<numbers>([-]*(\d+[\,]*)+[\.]{0,1}\d*[eEdD]{0,1}[-+]*\d*[i]{0,1})|([-]*(\d+[\,]*)*[\.]{1,1}\d+[eEdD]{0,1}[-+]*\d*[i]{0,1}))(?<suffix>.*)';
        try
            result = regexp(rawData{row}, regexstr, 'names');
            numbers = result.numbers;
            
            % Detected commas in non-thousand locations.
            invalidThousandsSeparator = false;
            if any(numbers==',');
                thousandsRegExp = '^\d+?(\,\d{3})*\.{0,1}\d*$';
                if isempty(regexp(thousandsRegExp, ',', 'once'));
                    numbers = NaN;
                    invalidThousandsSeparator = true;
                end
            end
            % Convert numeric strings to numbers.
            if ~invalidThousandsSeparator;
                numbers = textscan(strrep(numbers, ',', ''), '%f');
                numericData(row, col) = numbers{1};
                raw{row, col} = numbers{1};
            end
        catch me
        end
    end
end


%% Replace non-numeric cells with NaN
R = cellfun(@(x) ~isnumeric(x) && ~islogical(x),raw); % Find non-numeric cells
raw(R) = {NaN}; % Replace non-numeric cells

%% Allocate imported array to column variable names
id = cell2mat(raw(2:end, 1));
ch = cell2mat(raw(2:end, 2));

clear col dataArray delimiter fileID formatSpec invalidThousandsSeparator numbers numericData R raw rawData regexstr result row me

for i = 1:length(good_clusters)
    if ch(id==good_clusters(i)) <= length(spike_location)
        Shank(i) = floor(spike_location(ch(id==good_clusters(i))+1,1)/100)+1; %take the x position of the main channel to infer the shank
    else
        Shank(i) = NaN;
    end
end


clearvars -except Spikes Shank
% ------------------------------------------------------------------------